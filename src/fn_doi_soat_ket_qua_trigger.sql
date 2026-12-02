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