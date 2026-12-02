CREATE OR REPLACE PROCEDURE sp_chot_cong_thang(
    IN  p_thang         INT DEFAULT EXTRACT(MONTH FROM CURRENT_DATE)::INT,
    IN  p_nam           INT DEFAULT EXTRACT(YEAR FROM CURRENT_DATE)::INT,
    OUT p_so_nv_da_chot INT,
    OUT p_thong_bao     TEXT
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