-- Công tắc từ xa cho quảng cáo: đổi các giá trị trong bảng app_config (Supabase → Table Editor) là app áp dụng
-- ở lần mở tiếp theo, không cần cập nhật app hay chờ Apple duyệt.
create table if not exists public.app_config (
  key        text primary key,
  value      jsonb not null,
  note       text,
  updated_at timestamptz not null default now()
);
alter table public.app_config enable row level security;
revoke all on public.app_config from anon, authenticated;

insert into public.app_config (key, value, note) values
  ('ads_enabled',               'true',  'Tắt (false) là ngừng toàn bộ quảng cáo ngay'),
  ('interstitial_every',        '3',     'Chơi tự do: hiện quảng cáo toàn màn hình sau mỗi N ván'),
  ('interstitial_min_seconds',  '180',   'Khoảng cách tối thiểu (giây) giữa hai lần quảng cáo toàn màn hình'),
  ('interstitial_grace_runs',   '5',     'Không hiện quảng cáo toàn màn hình trong N ván tự do đầu tiên của người mới'),
  ('bonus_tries_enabled',       'true',  'Hết 3 lượt Thử thách hôm nay: cho xem quảng cáo có thưởng để thêm lượt'),
  ('bonus_tries_max',           '2',     'Số lượt thêm tối đa mỗi người mỗi ngày'),
  ('bonus_tries_ranked',        'true',  'Điểm của lượt thêm có được tính lên bảng xếp hạng không'),
  ('revive_enabled',            'false', 'Chơi tự do: nút xem quảng cáo có thưởng để hồi sinh (đang để sau)')
on conflict (key) do nothing;

create or replace function public.get_config()
returns json language sql stable security definer set search_path = public, pg_temp
as $$ select coalesce(json_object_agg(key, value), '{}'::json) from public.app_config $$;
revoke all on function public.get_config() from public;
grant execute on function public.get_config() to anon, authenticated;
