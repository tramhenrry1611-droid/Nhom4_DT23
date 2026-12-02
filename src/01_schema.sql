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
    da_chot BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (thang, nam, ma_nv)
);