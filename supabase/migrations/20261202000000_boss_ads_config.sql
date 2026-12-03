-- Công tắc từ xa: quảng cáo toàn màn hình giữa các ván màn trùm tuần (kể cả màn lễ hội).
-- Cùng nhịp và đếm chung với chơi tự do (interstitial_every, interstitial_min_seconds, interstitial_grace_runs).
-- App cũ (1.1) không đọc khoá này nên không bị ảnh hưởng.
insert into public.app_config (key, value, note) values
  ('boss_interstitial_enabled', 'true', 'Màn trùm tuần / màn lễ hội: hiện quảng cáo toàn màn hình giữa các ván (cùng nhịp với chơi tự do)')
on conflict (key) do nothing;
