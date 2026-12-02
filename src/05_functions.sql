CREATE OR REPLACE FUNCTION fn_xep_loai_chuyen_can(
    p_so_ngay_cong NUMERIC,
    p_ngay_cong_chuan NUMERIC DEFAULT 26,
    p_so_lan_di_muon INT DEFAULT 0
)
RETURNS TEXT
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_ty_le NUMERIC;
BEGIN
    IF p_ngay_cong_chuan <= 0 OR p_so_ngay_cong < 0 THEN
        RETURN 'Không hợp lệ';
    END IF;

    v_ty_le := (p_so_ngay_cong / p_ngay_cong_chuan) * 100;

    IF v_ty_le >= 100 AND p_so_lan_di_muon = 0 THEN
        RETURN 'Xuất sắc';
    ELSIF v_ty_le >= 90 AND p_so_lan_di_muon <= 2 THEN
        RETURN 'Tốt';
    ELSIF v_ty_le >= 75 THEN
        RETURN 'Trung bình';
    ELSE
        RETURN 'Cần cải thiện';
    END IF;
END;
$$;
CREATE OR REPLACE FUNCTION fn_doi_soat_ket_qua_trigger(
    p_thang INT,
    p_nam   INT
)
RETURNS TABLE (
    ma_nv          INT,
    gia_tri_trigger NUMERIC,
    gia_tri_tinh_lai NUMERIC,
    ket_luan       TEXT
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN QUERY
    SELECT
        t.ma_nv,
        t.tong_cong_luu_san AS gia_tri_trigger,
        COALESCE(SUM(c.so_cong), 0) AS gia_tri_tinh_lai,
        CASE
            WHEN t.tong_cong_luu_san = COALESCE(SUM(c.so_cong), 0) THEN 'Khớp'
            ELSE 'Lệch'
        END AS ket_luan
    FROM bang_tong_hop_trigger t
    LEFT JOIN bang_cham_cong c
        ON c.ma_nv = t.ma_nv
       AND EXTRACT(MONTH FROM c.ngay) = p_thang
       AND EXTRACT(YEAR FROM c.ngay) = p_nam
    WHERE t.thang = p_thang AND t.nam = p_nam
    GROUP BY t.ma_nv, t.tong_cong_luu_san;
END;
$$;