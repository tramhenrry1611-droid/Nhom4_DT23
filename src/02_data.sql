-- Sinh 20 dòng cho phòng ban
INSERT INTO phong_ban (ma_pb, ten_pb)
SELECT 'PB' || i, 'Phòng ban số ' || i
FROM generate_series(1, 20) AS i;

-- Sinh 20 dòng cho chức vụ
INSERT INTO chuc_vu (ma_cv, ten_cv, he_so_luong)
SELECT 'CV' || i, 'Chức vụ ' || i, (1.0 + i * 0.1)
FROM generate_series(1, 20) AS i;

-- Sinh 20 dòng cho ca làm việc
INSERT INTO ca_lam_viec (ma_ca, ten_ca, gio_bat_dau, gio_ket_thuc)
SELECT 'CA' || i, 'Ca ' || i, '08:00'::TIME, '17:00'::TIME
FROM generate_series(1, 20) AS i;

-- Sinh 200 dòng cho nhân viên
INSERT INTO nhan_vien (ma_nv, ho_ten, ngay_sinh, gioi_tinh, ma_pb, ma_cv)
SELECT 
    'NV' || i, 
    'Nguyễn Văn ' || i, 
    DATE '1990-01-01' + (i || ' days')::INTERVAL,
    CASE WHEN i % 2 = 0 THEN 'Nam' ELSE 'Nữ' END,
    'PB' || (1 + (i % 20)),
    'CV' || (1 + (i % 20))
FROM generate_series(1, 200) AS i;

-- Sinh 200 dòng cho bảng chấm công (để test)
INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
SELECT 
    'NV' || (1 + (i % 200)),
    'CA' || (1 + (i % 20)),
    DATE '2023-10-01' + (i || ' hours')::INTERVAL,
    '08:00'::TIME,
    '17:00'::TIME,
    8.0
FROM generate_series(1, 200) AS i;