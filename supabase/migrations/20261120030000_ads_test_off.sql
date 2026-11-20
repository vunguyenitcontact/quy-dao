-- Trả công tắc quảng cáo về giá trị gốc sau khi thử trên simulator.
update public.app_config set value = '5',     updated_at = now() where key = 'interstitial_grace_runs';
update public.app_config set value = '180',   updated_at = now() where key = 'interstitial_min_seconds';
update public.app_config set value = '3',     updated_at = now() where key = 'interstitial_every';
update public.app_config set value = 'false', updated_at = now() where key = 'revive_enabled';
