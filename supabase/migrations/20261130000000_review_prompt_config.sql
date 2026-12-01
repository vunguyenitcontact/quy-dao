-- Công tắc từ xa cho hộp xin đánh giá App Store trong app.
insert into public.app_config (key, value, note) values
  ('review_prompt_enabled', 'true', 'Xin đánh giá App Store khi người chơi vừa lập kỷ lục mới'),
  ('review_min_runs',       '5',    'Chỉ xin đánh giá sau ít nhất N ván đã chơi')
on conflict (key) do nothing;
