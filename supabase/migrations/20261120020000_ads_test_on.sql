-- TẠM THỜI ĐỂ KIỂM THỬ trên simulator (file kế tiếp trả lại giá trị gốc): quảng cáo toàn màn hình sau mỗi ván, bật hồi sinh.
-- Không ảnh hưởng người chơi: bản 1.0 trên App Store không đọc bảng này, bản web không có quảng cáo.
update public.app_config set value = '0', updated_at = now() where key in ('interstitial_grace_runs', 'interstitial_min_seconds');
update public.app_config set value = '1', updated_at = now() where key = 'interstitial_every';
update public.app_config set value = 'true', updated_at = now() where key = 'revive_enabled';
