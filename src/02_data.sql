-- 1. Bảng Phòng Ban (Danh mục)
CREATE TABLE phong_ban (
    ma_pb VARCHAR(10) PRIMARY KEY,
    ten_pb VARCHAR(100) NOT NULL,
    mo_ta TEXT
);

-- 2. Bảng Chức Vụ (Danh mục)
CREATE TABLE chuc_vu (
    ma_cv VARCHAR(10) PRIMARY KEY,
    ten_cv VARCHAR(100) NOT NULL,
    he_so_luong NUMERIC(3,2) NOT NULL CHECK (he_so_luong > 0)
);

-- 3. Bảng Nhân Viên (Danh mục)
CREATE TABLE nhan_vien (
    ma_nv VARCHAR(10) PRIMARY KEY,
    ho_ten VARCHAR(100) NOT NULL,
    ngay_sinh DATE NOT NULL CHECK (ngay_sinh < CURRENT_DATE),
    gioi_tinh VARCHAR(10) CHECK (gioi_tinh IN ('Nam', 'Nữ', 'Khác')),
    ma_pb VARCHAR(10) REFERENCES phong_ban(ma_pb),
    ma_cv VARCHAR(10) REFERENCES chuc_vu(ma_cv),
    trang_thai VARCHAR(20) DEFAULT 'Đang làm việc' CHECK (trang_thai IN ('Đang làm việc', 'Đã nghỉ việc'))
);

-- 4. Bảng Ca Làm Việc (Danh mục)
CREATE TABLE ca_lam_viec (
    ma_ca VARCHAR(10) PRIMARY KEY,
    ten_ca VARCHAR(50) NOT NULL,
    gio_bat_dau TIME NOT NULL,
    gio_ket_thuc TIME NOT NULL,
    CHECK (gio_ket_thuc > gio_bat_dau) -- Đảm bảo giờ kết thúc sau giờ bắt đầu
);

-- 5. Bảng Chấm Công (Giao dịch)
CREATE TABLE cham_cong (
    ma_cc SERIAL PRIMARY KEY, -- Dùng SERIAL để tự động tăng
    ma_nv VARCHAR(10) NOT NULL REFERENCES nhan_vien(ma_nv),
    ma_ca VARCHAR(10) NOT NULL REFERENCES ca_lam_viec(ma_ca),
    ngay_lam DATE NOT NULL,
    gio_vao TIME,
    gio_ra TIME,
    so_gio_lam NUMERIC(4,2) CHECK (so_gio_lam >= 0),
    UNIQUE(ma_nv, ngay_lam, ma_ca) -- 1 nhân viên chỉ chấm 1 ca/ngày
);

-- 6. Bảng Tổng Hợp Chấm Công Tháng (Phục vụ Trigger)
CREATE TABLE tong_hop_cham_cong (
    thang INT NOT NULL CHECK (thang BETWEEN 1 AND 12),
    nam INT NOT NULL CHECK (nam > 2000),
    ma_nv VARCHAR(10) NOT NULL REFERENCES nhan_vien(ma_nv),
    tong_ngay_cong INT DEFAULT 0 CHECK (tong_ngay_cong >= 0),
    tong_gio_lam NUMERIC(10,2) DEFAULT 0 CHECK (tong_gio_lam >= 0),
    PRIMARY KEY (thang, nam, ma_nv)
);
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
-- Bổ sung cuối file dulieumau.sql (02_data.sql)
-- Tac gia: Thùy Trâm
INSERT INTO tong_hop_cham_cong (thang, nam, ma_nv, tong_ngay_cong, tong_gio_lam)
SELECT
    EXTRACT(MONTH FROM ngay_lam)::INT AS thang,
    EXTRACT(YEAR  FROM ngay_lam)::INT AS nam,
    ma_nv,
    COUNT(*) AS tong_ngay_cong,
    SUM(so_gio_lam) AS tong_gio_lam
FROM cham_cong
GROUP BY EXTRACT(MONTH FROM ngay_lam)::INT, EXTRACT(YEAR FROM ngay_lam)::INT, ma_nv;
