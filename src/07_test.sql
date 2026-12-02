-- Test 1: Ca hợp lệ (Phải chạy thành công)
INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
VALUES ('NV1', 'CA1', CURRENT_DATE, '08:00', '17:00', 8.0);

-- Test 2: Ca vi phạm (Phải báo lỗi Exception)
INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
VALUES ('NV2', 'CA1', CURRENT_DATE, '17:00', '08:00', 8.0); 
-- Kỳ vọng: Hệ thống báo lỗi "Lỗi: Giờ ra (08:00:00) phải sau giờ vào (17:00:00)"
-- Chạy sau taobang.sql, dulieumau.sql và Trigger.sql.
-- Toàn bộ dữ liệu kiểm thử được rollback khi tất cả assertion đều thành công.
BEGIN;

DO $$
DECLARE
    v_suffix TEXT := UPPER(SUBSTR(MD5(CLOCK_TIMESTAMP()::TEXT || RANDOM()::TEXT), 1, 8));
    v_ma_nv VARCHAR(10);
    v_ma_ca VARCHAR(10);
    v_ma_pb VARCHAR(10);
    v_ma_cv VARCHAR(10);
    v_ngay_1 DATE := (DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '1 month')::DATE + 1;
    v_ngay_2 DATE := (DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '2 months')::DATE + 1;
    v_ngay_3 DATE := (DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '3 months')::DATE + 1;
    v_ngay_4 DATE := (DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '4 months')::DATE + 1;
    v_ngay_5 DATE := (DATE_TRUNC('month', CURRENT_DATE) + INTERVAL '5 months')::DATE + 1;
    v_ngay_qua_khu DATE := CURRENT_DATE - 1;
    v_tong_ngay INT;
    v_tong_gio NUMERIC(10,2);
    v_bi_tu_choi BOOLEAN;
BEGIN
    v_ma_nv := 'T' || v_suffix;
    v_ma_ca := 'C' || v_suffix;

    SELECT pb.ma_pb, cv.ma_cv
    INTO v_ma_pb, v_ma_cv
    FROM (SELECT ma_pb FROM phong_ban ORDER BY ma_pb LIMIT 1) AS pb
    CROSS JOIN (SELECT ma_cv FROM chuc_vu ORDER BY ma_cv LIMIT 1) AS cv;

    IF v_ma_pb IS NULL OR v_ma_cv IS NULL THEN
        RAISE EXCEPTION 'Cần có ít nhất một phòng ban và một chức vụ để chạy kiểm thử';
    END IF;

    INSERT INTO nhan_vien (ma_nv, ho_ten, ngay_sinh, ma_pb, ma_cv)
    VALUES (v_ma_nv, 'Nhan vien kiem thu', DATE '1990-01-01', v_ma_pb, v_ma_cv);

    INSERT INTO ca_lam_viec (ma_ca, ten_ca, gio_bat_dau, gio_ket_thuc)
    VALUES (v_ma_ca, 'Ca kiem thu', TIME '08:00', TIME '17:00');

    -- Trigger kiểm tra hợp lệ: dữ liệu giờ vào/ra đúng phải được chấp nhận.
    INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
    VALUES (v_ma_nv, v_ma_ca, v_ngay_1, TIME '08:00', TIME '17:00', 8);

    -- Trigger tổng hợp ROW, ca kiểm thử 1: INSERT tạo tổng hợp đúng.
    SELECT tong_ngay_cong, tong_gio_lam
    INTO v_tong_ngay, v_tong_gio
    FROM tong_hop_cham_cong
    WHERE ma_nv = v_ma_nv
      AND thang = EXTRACT(MONTH FROM v_ngay_1)::INT
      AND nam = EXTRACT(YEAR FROM v_ngay_1)::INT;

    IF NOT FOUND OR v_tong_ngay <> 1 OR v_tong_gio <> 8 THEN
        RAISE EXCEPTION 'Kiểm thử tổng hợp INSERT thất bại';
    END IF;

    -- Trigger kiểm tra hợp lệ, ca kiểm thử 2: giờ ra trước giờ vào phải bị từ chối.
    v_bi_tu_choi := FALSE;
    BEGIN
        INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
        VALUES (v_ma_nv, v_ma_ca, v_ngay_3, TIME '17:00', TIME '08:00', 8);
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        v_bi_tu_choi := TRUE;
    END;

    IF NOT v_bi_tu_choi THEN
        RAISE EXCEPTION 'Kiểm thử từ chối giờ chấm công không hợp lệ thất bại';
    END IF;

    -- Trigger tổng hợp ROW, ca kiểm thử 2: UPDATE cập nhật giờ và chuyển tổng hợp tháng.
    UPDATE cham_cong
    SET so_gio_lam = 6, ngay_lam = v_ngay_2
    WHERE ma_nv = v_ma_nv AND ngay_lam = v_ngay_1;

    IF EXISTS (
        SELECT 1 FROM tong_hop_cham_cong
        WHERE ma_nv = v_ma_nv
          AND thang = EXTRACT(MONTH FROM v_ngay_1)::INT
          AND nam = EXTRACT(YEAR FROM v_ngay_1)::INT
    ) THEN
        RAISE EXCEPTION 'Tổng hợp tháng cũ chưa được cập nhật sau UPDATE';
    END IF;

    SELECT tong_ngay_cong, tong_gio_lam
    INTO v_tong_ngay, v_tong_gio
    FROM tong_hop_cham_cong
    WHERE ma_nv = v_ma_nv
      AND thang = EXTRACT(MONTH FROM v_ngay_2)::INT
      AND nam = EXTRACT(YEAR FROM v_ngay_2)::INT;

    IF NOT FOUND OR v_tong_ngay <> 1 OR v_tong_gio <> 6 THEN
        RAISE EXCEPTION 'Kiểm thử tổng hợp UPDATE thất bại';
    END IF;

    -- Xóa ngày chưa chốt được phép và xóa dòng tổng hợp không còn dữ liệu.
    DELETE FROM cham_cong
    WHERE ma_nv = v_ma_nv AND ngay_lam = v_ngay_2;

    IF EXISTS (
        SELECT 1 FROM tong_hop_cham_cong
        WHERE ma_nv = v_ma_nv
          AND thang = EXTRACT(MONTH FROM v_ngay_2)::INT
          AND nam = EXTRACT(YEAR FROM v_ngay_2)::INT
    ) THEN
        RAISE EXCEPTION 'Tổng hợp tháng rỗng chưa được xóa sau DELETE';
    END IF;

    -- Trigger chặn xóa, ca kiểm thử 1: tháng đã chốt phải từ chối DELETE.
    INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
    VALUES (v_ma_nv, v_ma_ca, v_ngay_4, TIME '08:00', TIME '17:00', 8);

    UPDATE tong_hop_cham_cong
    SET da_chot = TRUE
    WHERE ma_nv = v_ma_nv
      AND thang = EXTRACT(MONTH FROM v_ngay_4)::INT
      AND nam = EXTRACT(YEAR FROM v_ngay_4)::INT;

    v_bi_tu_choi := FALSE;
    BEGIN
        DELETE FROM cham_cong
        WHERE ma_nv = v_ma_nv AND ngay_lam = v_ngay_4;
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        v_bi_tu_choi := TRUE;
    END;

    IF NOT v_bi_tu_choi OR NOT EXISTS (
        SELECT 1 FROM cham_cong
        WHERE ma_nv = v_ma_nv AND ngay_lam = v_ngay_4
    ) THEN
        RAISE EXCEPTION 'Kiểm thử chặn xóa chấm công đã chốt thất bại';
    END IF;

    -- Trigger chặn xóa, ca kiểm thử 2: tháng chưa chốt phải cho phép DELETE.
    INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
    VALUES (v_ma_nv, v_ma_ca, v_ngay_5, TIME '08:00', TIME '17:00', 8);

    DELETE FROM cham_cong
    WHERE ma_nv = v_ma_nv AND ngay_lam = v_ngay_5;

    IF EXISTS (
        SELECT 1 FROM cham_cong
        WHERE ma_nv = v_ma_nv AND ngay_lam = v_ngay_5
    ) THEN
        RAISE EXCEPTION 'Kiểm thử cho phép xóa chấm công chưa chốt thất bại';
    END IF;

    -- Trigger kiểm tra hợp lệ, ca kiểm thử 3: không cho sửa chấm công quá khứ.
    INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
    VALUES (v_ma_nv, v_ma_ca, v_ngay_qua_khu, TIME '08:00', TIME '17:00', 8);

    v_bi_tu_choi := FALSE;
    BEGIN
        UPDATE cham_cong
        SET so_gio_lam = 7
        WHERE ma_nv = v_ma_nv AND ngay_lam = v_ngay_qua_khu;
    EXCEPTION WHEN SQLSTATE 'P0001' THEN
        v_bi_tu_choi := TRUE;
    END;

    IF NOT v_bi_tu_choi THEN
        RAISE EXCEPTION 'Kiểm thử từ chối sửa chấm công quá khứ thất bại';
    END IF;

    RAISE NOTICE 'Tất cả kiểm thử trigger đều thành công';
END;
$$;

ROLLBACK;
-- Tác giả: Võ Trọng Thủy
-- A. 2 CA KIỂM THỬ CHO trg_cap_nhat_tong_hop_stmt
ALTER TABLE cham_cong DISABLE TRIGGER trg_cap_nhat_tong_hop_row;
ALTER TABLE cham_cong ENABLE TRIGGER trg_cap_nhat_tong_hop_stmt;

DELETE FROM cham_cong WHERE ma_nv IN ('NV1', 'NV2') AND ngay_lam BETWEEN '2026-11-01' AND '2026-11-30';
DELETE FROM tong_hop_cham_cong WHERE ma_nv IN ('NV1', 'NV2') AND thang = 11 AND nam = 2026;

-- Ca test 1
INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam) VALUES
('NV1', 'CA1', '2026-11-01', '08:00', '12:00', 4.00),
('NV1', 'CA2', '2026-11-01', '13:00', '17:00', 4.00),
('NV2', 'CA1', '2026-11-01', '08:00', '17:00', 8.00);

SELECT * FROM tong_hop_cham_cong
WHERE ma_nv IN ('NV1', 'NV2') AND thang = 11 AND nam = 2026
ORDER BY ma_nv;

-- Ca test 2
INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam) VALUES
('NV1', 'CA1', '2026-11-02', '08:00', '17:00', 8.00),
('NV2', 'CA1', '2026-11-02', '08:00', '17:00', 8.00),
('NV2', 'CA1', '2026-11-03', '08:00', '16:00', 7.00);

SELECT * FROM tong_hop_cham_cong
WHERE ma_nv IN ('NV1', 'NV2') AND thang = 11 AND nam = 2026
ORDER BY ma_nv;

-- B. THỰC NGHIỆM 50.000 DÒNG - CÁCH 1 (FOR EACH ROW)
TRUNCATE TABLE cham_cong, tong_hop_cham_cong RESTART IDENTITY;
ALTER TABLE cham_cong ENABLE TRIGGER trg_cap_nhat_tong_hop_row;
ALTER TABLE cham_cong DISABLE TRIGGER trg_cap_nhat_tong_hop_stmt;

EXPLAIN ANALYZE
INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
SELECT
    'NV' || (((g - 1) % 200) + 1),
    'CA' || (((g - 1) % 20) + 1),
    DATE '2025-01-01' + ((g - 1) / 200)::INT,
    '08:00'::TIME,
    '17:00'::TIME,
    8.00
FROM generate_series(1, 50000) AS g;

DROP TABLE IF EXISTS kq_row;
CREATE TEMP TABLE kq_row AS SELECT * FROM tong_hop_cham_cong;

-- C. THỰC NGHIỆM 50.000 DÒNG - CÁCH 2 (FOR EACH STATEMENT)
TRUNCATE TABLE cham_cong, tong_hop_cham_cong RESTART IDENTITY;
ALTER TABLE cham_cong DISABLE TRIGGER trg_cap_nhat_tong_hop_row;
ALTER TABLE cham_cong ENABLE TRIGGER trg_cap_nhat_tong_hop_stmt;

EXPLAIN ANALYZE
INSERT INTO cham_cong (ma_nv, ma_ca, ngay_lam, gio_vao, gio_ra, so_gio_lam)
SELECT
    'NV' || (((g - 1) % 200) + 1),
    'CA' || (((g - 1) % 20) + 1),
    DATE '2025-01-01' + ((g - 1) / 200)::INT,
    '08:00'::TIME,
    '17:00'::TIME,
    8.00
FROM generate_series(1, 50000) AS g;

DROP TABLE IF EXISTS kq_stmt;
CREATE TEMP TABLE kq_stmt AS SELECT * FROM tong_hop_cham_cong;

-- D. ĐỐI CHIẾU KẾT QUẢ 2 CÁCH
SELECT
    (SELECT COUNT(*) FROM kq_row) AS so_dong_row,
    (SELECT COUNT(*) FROM kq_stmt) AS so_dong_stmt;

(SELECT * FROM kq_row EXCEPT SELECT * FROM kq_stmt)
UNION ALL
(SELECT * FROM kq_stmt EXCEPT SELECT * FROM kq_row);

ALTER TABLE cham_cong DISABLE TRIGGER trg_cap_nhat_tong_hop_stmt;
ALTER TABLE cham_cong ENABLE TRIGGER trg_cap_nhat_tong_hop_row;

-- =========================================
-- KIEM THU 1: NAP CHAM CONG HANG LOAT
-- =========================================

-- Test 1: Nap cham cong 3 ngay cho NV01
CALL sp_nap_cham_cong_hang_loat(
    'NV01', 'CA01', DATE '2026-12-01', 3, 0
);

-- Kiem tra ket qua
SELECT *
FROM cham_cong
WHERE ma_nv = 'NV01'
ORDER BY ngay_lam;


-- Test 2: So ngay khong hop le (phai bao loi)
CALL sp_nap_cham_cong_hang_loat(
    'NV01', 'CA01', DATE '2026-12-01', 0, 0
);


-- =========================================
-- KIEM THU 2: DIEU CHINH CHAM CONG
-- =========================================

-- Test 1: Dieu chinh gio vao, gio ra
CALL sp_dieu_chinh_cham_cong(
    1, TIME '07:15', TIME '11:00'
);

-- Kiem tra ket qua
SELECT *
FROM cham_cong
WHERE ma_cc = 1;


-- Test 2: Gio ra truoc gio vao (phai bao loi)
CALL sp_dieu_chinh_cham_cong(
    1, TIME '11:00', TIME '07:00'
);

