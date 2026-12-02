CREATE OR REPLACE PROCEDURE sp_chot_cong_thang(
    OUT p_so_nv_da_chot INT,
    OUT p_thong_bao     TEXT,
    IN  p_thang         INT DEFAULT EXTRACT(MONTH FROM CURRENT_DATE)::INT,
    IN  p_nam           INT DEFAULT EXTRACT(YEAR FROM CURRENT_DATE)::INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    p_so_nv_da_chot := 0;

    -- 1. Kiểm tra tham số đầu vào
    IF p_thang < 1 OR p_thang > 12 OR p_nam < 2000 THEN
        RAISE EXCEPTION 'Tháng/năm không hợp lệ: %/%', p_thang, p_nam
            USING ERRCODE = '22023';
    END IF;

    -- 2. Nghiệp vụ chốt công tháng (tổng hợp từ bảng chấm công vào bảng công tháng)
    -- INSERT INTO ... / UPDATE ...
    -- GET DIAGNOSTICS p_so_nv_da_chot = ROW_COUNT;

    p_thong_bao := format('Chốt công tháng %s/%s thành công (%s nhân viên).', p_thang, p_nam, p_so_nv_da_chot);

EXCEPTION
    WHEN OTHERS THEN
        p_so_nv_da_chot := 0;
        p_thong_bao := 'Lỗi khi chốt công: ' || SQLERRM;
        RAISE NOTICE '%', p_thong_bao;
END;
$$;
-- sp_nap_cham_cong_hang_loat
CREATE OR REPLACE PROCEDURE sp_nap_cham_cong_hang_loat(
    IN p_ma_nv VARCHAR(10),
    IN p_ma_ca VARCHAR(10),
    IN p_ngay_bat_dau DATE,
    IN p_so_ngay INT DEFAULT 1,
    INOUT p_so_ban_ghi INT DEFAULT 0
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_ngay DATE;
    v_gio_vao TIME;
    v_gio_ra TIME;
    v_dem INT;
    i INT := 0;
BEGIN
    IF p_so_ngay <= 0 THEN
        RAISE EXCEPTION 'So ngay phai lon hon 0';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM nhan_vien
        WHERE ma_nv = p_ma_nv
        AND trang_thai = 'Đang làm việc'
    ) THEN
        RAISE EXCEPTION 'Nhan vien khong ton tai hoac da nghi viec';
    END IF;

    SELECT gio_bat_dau, gio_ket_thuc
    INTO v_gio_vao, v_gio_ra
    FROM ca_lam_viec
    WHERE ma_ca = p_ma_ca;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ma ca khong ton tai';
    END IF;

    v_ngay := p_ngay_bat_dau;

    LOOP
        EXIT WHEN i >= p_so_ngay;

        INSERT INTO cham_cong (
            ma_nv, ma_ca, ngay_lam,
            gio_vao, gio_ra, so_gio_lam
        )
        VALUES (
            p_ma_nv, p_ma_ca, v_ngay,
            v_gio_vao, v_gio_ra,
            EXTRACT(EPOCH FROM (v_gio_ra - v_gio_vao)) / 3600.0
        )
        ON CONFLICT (ma_nv, ngay_lam, ma_ca) DO NOTHING;

        GET DIAGNOSTICS v_dem = ROW_COUNT;
        p_so_ban_ghi := p_so_ban_ghi + v_dem;

        v_ngay := v_ngay + 1;
        i := i + 1;
    END LOOP;

    RAISE NOTICE 'Da nap % ban ghi', p_so_ban_ghi;

EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Loi nap cham cong: %', SQLERRM;
END;
$$;
--sp_dieu_chinh_cham_cong
CREATE OR REPLACE PROCEDURE sp_dieu_chinh_cham_cong(
    IN p_ma_cc INT,
    IN p_gio_vao TIME,
    IN p_gio_ra TIME
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_so_gio NUMERIC(4,2);
BEGIN
    -- Kiem tra ma cham cong
    IF NOT EXISTS (
        SELECT 1 FROM cham_cong
        WHERE ma_cc = p_ma_cc
    ) THEN
        RAISE EXCEPTION 'Ma cham cong khong ton tai';
    END IF;

    -- Kiem tra gio vao va gio ra
    IF p_gio_vao IS NULL OR p_gio_ra IS NULL THEN
        RAISE EXCEPTION 'Gio vao va gio ra khong duoc de trong';
    END IF;

    IF p_gio_ra <= p_gio_vao THEN
        RAISE EXCEPTION 'Gio ra phai sau gio vao';
    END IF;

    -- Tinh so gio lam
    v_so_gio := EXTRACT(
        EPOCH FROM (p_gio_ra - p_gio_vao)
    ) / 3600.0;

    -- Cap nhat cham cong
    UPDATE cham_cong
    SET gio_vao = p_gio_vao,
        gio_ra = p_gio_ra,
        so_gio_lam = v_so_gio
    WHERE ma_cc = p_ma_cc;

    RAISE NOTICE 'Da dieu chinh cham cong thanh cong';

EXCEPTION
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Loi dieu chinh cham cong: %', SQLERRM;
END;
$$;

