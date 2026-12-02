-- Test 1: Ca hợp lệ (Phải chạy thành công)
INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
VALUES ('NV1', 'CA1', CURRENT_DATE, '08:00', '17:00', 8.0);

-- Test 2: Ca vi phạm (Phải báo lỗi Exception)
INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
VALUES ('NV2', 'CA1', CURRENT_DATE, '17:00', '08:00', 8.0); 
-- Kỳ vọng: Hệ thống báo lỗi "Lỗi: Giờ ra (08:00:00) phải sau giờ vào (17:00:00)"