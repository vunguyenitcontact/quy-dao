-- Bảng xếp hạng MÀN TRÙM TUẦN (trong dịp lễ game gọi là "Màn Tết", "Màn Halloween"...).
-- Mỗi tuần (thứ Hai tới Chủ nhật, giờ Việt Nam) có một bản đồ; mỗi người giữ điểm cao nhất của tuần.
-- Số tuần tính giống game: tuần 1 bắt đầu từ thứ Hai 29/12/2025, ngày 1/1/2026 thuộc tuần 1.
-- Giống bảng ngày: trình duyệt không đọc/ghi thẳng vào bảng, mọi thứ đi qua các hàm dưới đây.

create table if not exists public.boss_scores (
  week       integer     not null,
  player     uuid        not null,
  name       text        not null,
  score      integer     not null,
  planets    integer     not null,
  streak     integer     not null default 0,
  ip_hash    text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (week, player),
  constraint boss_name_len      check (char_length(name) between 2 and 16),
  constraint boss_score_range   check (score between 0 and 3000),
  constraint boss_planets_range check (planets between 0 and 500)
);
create index if not exists boss_week_score_idx on public.boss_scores (week, score desc, updated_at);
create index if not exists boss_week_ip_idx    on public.boss_scores (week, ip_hash);
alter table public.boss_scores enable row level security;
revoke all on public.boss_scores from anon, authenticated;

-- Tuần hiện tại theo giờ Việt Nam
create or replace function public.qd_week(ts timestamptz)
returns integer language sql stable
as $$ select floor((((ts at time zone 'Asia/Ho_Chi_Minh')::date - date '2026-01-01' + 1) + 2) / 7.0)::integer + 1 $$;

create or replace function public.boss_leaderboard(p_week integer, p_player uuid default null, p_limit integer default 20)
returns json
language sql stable security definer set search_path = public, pg_temp
as $$
  with ranked as (
    select b.name, b.score, b.planets, b.player,
           row_number() over (order by b.score desc, b.updated_at asc) as rank
    from public.boss_scores b
    where b.week = p_week
      and (b.player = p_player or not exists (select 1 from public.hidden_players h where h.player = b.player))
  )
  select json_build_object(
    'week', p_week,
    'total', (select count(*) from ranked),
    'top', coalesce((
      select json_agg(json_build_object(
               'rank', rank, 'name', name, 'score', score, 'planets', planets,
               'me', coalesce(player = p_player, false), 'key', public.qd_key(player)) order by rank)
      from ranked
      where rank <= least(greatest(coalesce(p_limit, 20), 1), 100)), '[]'::json),
    'me', (select json_build_object('rank', rank, 'name', name, 'score', score, 'planets', planets)
           from ranked where player = p_player)
  );
$$;

create or replace function public.submit_boss_score(
  p_week integer, p_player uuid, p_name text, p_score integer, p_planets integer, p_streak integer default 0)
returns json
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_name   text;
  v_ip     text := '';
  v_hash   text;
  v_others integer;
begin
  if p_week is null or p_player is null or p_score is null or p_planets is null then
    raise exception 'Thiếu dữ liệu' using errcode = '22023';
  end if;
  -- Chỉ nhận màn của tuần này (và tuần trước trong 1 giờ đầu tuần mới, cho ván vắt qua nửa đêm Chủ nhật)
  if p_week <> public.qd_week(now()) and p_week <> public.qd_week(now() - interval '1 hour') then
    raise exception 'Màn trùm tuần này đã đóng bảng xếp hạng' using errcode = '22023';
  end if;

  v_name := btrim(regexp_replace(regexp_replace(coalesce(p_name, ''), '[[:cntrl:]<>]', '', 'g'), '\s+', ' ', 'g'));
  if char_length(v_name) < 2 or char_length(v_name) > 16 then
    raise exception 'Tên phải dài từ 2 đến 16 ký tự' using errcode = '22023';
  end if;
  if not public.qd_name_ok(v_name) then
    raise exception 'Tên này không được phép. Hãy chọn tên khác' using errcode = 'QD001';
  end if;
  if p_planets < 0 or p_planets > 500 or p_score < 0 or p_score > p_planets * 6 + 5 then
    raise exception 'Điểm không hợp lệ' using errcode = '22023';
  end if;

  begin
    v_ip := split_part(coalesce(current_setting('request.headers', true)::json ->> 'x-forwarded-for', ''), ',', 1);
  exception when others then v_ip := '';
  end;
  if v_ip <> '' then
    v_hash := md5(v_ip || ':w' || p_week::text || ':quydao');
    select count(*) into v_others from public.boss_scores where week = p_week and ip_hash = v_hash and player <> p_player;
    if v_others >= 300 then
      raise exception 'Quá nhiều người chơi từ cùng một mạng tuần này' using errcode = '54000';
    end if;
  end if;

  insert into public.boss_scores as s (week, player, name, score, planets, streak, ip_hash)
  values (p_week, p_player, v_name, p_score, p_planets, greatest(coalesce(p_streak, 0), 0), v_hash)
  on conflict (week, player) do update set
    name       = excluded.name,
    planets    = case when excluded.score > s.score then excluded.planets else s.planets end,
    streak     = case when excluded.score > s.score then excluded.streak  else s.streak  end,
    updated_at = case when excluded.score > s.score then now()            else s.updated_at end,
    score      = greatest(s.score, excluded.score);

  return public.boss_leaderboard(p_week, p_player, 20);
end;
$$;

-- Báo cáo tên: tìm người chơi ở cả bảng ngày lẫn bảng màn trùm (có người chỉ chơi màn trùm)
create or replace function public.report_name(p_key text, p_reporter uuid)
returns json
language plpgsql security definer set search_path = public, pg_temp
as $$
declare
  v_player uuid;
  v_name   text;
  v_ip     text := '';
  v_hash   text;
  v_today  integer;
  v_count  integer;
  v_hidden boolean := false;
begin
  if p_key is null or p_reporter is null then raise exception 'Thiếu dữ liệu' using errcode = '22023'; end if;
  select x.player, x.name into v_player, v_name from (
    select s.player, s.name, s.updated_at from public.scores s where public.qd_key(s.player) = p_key
    union all
    select b.player, b.name, b.updated_at from public.boss_scores b where public.qd_key(b.player) = p_key
  ) x order by x.updated_at desc limit 1;
  if v_player is null then raise exception 'Không tìm thấy người chơi này' using errcode = '22023'; end if;
  if v_player = p_reporter then raise exception 'Không thể báo cáo chính mình' using errcode = '22023'; end if;

  select count(*) into v_today from public.name_reports where reporter = p_reporter and created_at > now() - interval '24 hours';
  if v_today >= 20 then raise exception 'Bạn đã báo cáo quá nhiều hôm nay' using errcode = '54000'; end if;

  begin
    v_ip := split_part(coalesce(current_setting('request.headers', true)::json ->> 'x-forwarded-for', ''), ',', 1);
  exception when others then v_ip := '';
  end;
  v_hash := case when v_ip = '' then null else md5(v_ip || ':quydao-report') end;

  insert into public.name_reports (player, reporter, name, reporter_ip)
  values (v_player, p_reporter, v_name, v_hash)
  on conflict (player, reporter) do nothing;

  select count(distinct coalesce(reporter_ip, reporter::text)) into v_count from public.name_reports where player = v_player;
  if v_count >= 3 then
    insert into public.hidden_players (player, reason) values (v_player, 'tự ẩn: ' || v_count || ' báo cáo') on conflict (player) do nothing;
    v_hidden := true;
  end if;
  return json_build_object('ok', true, 'hidden', v_hidden);
end;
$$;

revoke all on function public.qd_week(timestamptz)                                              from public;
revoke all on function public.submit_boss_score(integer, uuid, text, integer, integer, integer) from public;
revoke all on function public.boss_leaderboard(integer, uuid, integer)                         from public;
grant execute on function public.submit_boss_score(integer, uuid, text, integer, integer, integer) to anon, authenticated;
grant execute on function public.boss_leaderboard(integer, uuid, integer)                         to anon, authenticated;
