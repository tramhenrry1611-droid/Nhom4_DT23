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