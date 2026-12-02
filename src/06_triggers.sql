-- 1. Tạo Function cho Trigger
CREATE OR REPLACE FUNCTION fn_chan_cham_cong_khong_hop_le()
RETURNS TRIGGER AS $$
BEGIN
    -- Quy tắc 1: Giờ ra phải sau giờ vào (dùng NEW)
    IF NEW.gio_vao IS NOT NULL AND NEW.gio_ra IS NOT NULL THEN
        IF NEW.gio_ra <= NEW.gio_vao THEN
            RAISE EXCEPTION 'Lỗi: Giờ ra (%) phải sau giờ vào (%)', NEW.gio_ra, NEW.gio_vao;
        END IF;
    END IF;

    -- Quy tắc 2: Không cho phép sửa (UPDATE) chấm công của ngày hôm qua (dùng OLD và NEW)
    IF TG_OP = 'UPDATE' THEN
        IF OLD.ngay_lam < CURRENT_DATE THEN
            RAISE EXCEPTION 'Lỗi: Không thể sửa dữ liệu chấm công của ngày trong quá khứ!';
        END IF;
    END IF;

    RETURN NEW; -- Trả về NEW để cho phép Insert/Update tiếp tục
END;
$$ LANGUAGE plpgsql;

-- 2. Tạo Trigger gắn vào bảng
DROP TRIGGER IF EXISTS trg_chan_cham_cong_khong_hop_le ON cham_cong;
CREATE TRIGGER trg_chan_cham_cong_khong_hop_le
BEFORE INSERT OR UPDATE ON cham_cong
FOR EACH ROW
EXECUTE FUNCTION fn_chan_cham_cong_khong_hop_le();

-- 3. Tạo trigger trg_chan_xoa_cham_cong_da_chot
ALTER TABLE tong_hop_cham_cong
ADD COLUMN IF NOT EXISTS da_chot BOOLEAN NOT NULL DEFAULT FALSE;

INSERT INTO tong_hop_cham_cong (
    thang, nam, ma_nv, tong_ngay_cong, tong_gio_lam
)
SELECT EXTRACT(MONTH FROM ngay_lam)::INT,
       EXTRACT(YEAR FROM ngay_lam)::INT,
       ma_nv,
       COUNT(DISTINCT ngay_lam)::INT,
       COALESCE(SUM(so_gio_lam), 0)::NUMERIC(10,2)
FROM cham_cong
GROUP BY ma_nv, EXTRACT(YEAR FROM ngay_lam), EXTRACT(MONTH FROM ngay_lam)
ON CONFLICT (thang, nam, ma_nv)
DO UPDATE SET
    tong_ngay_cong = EXCLUDED.tong_ngay_cong,
    tong_gio_lam = EXCLUDED.tong_gio_lam;

CREATE OR REPLACE FUNCTION fn_chan_xoa_cham_cong_da_chot()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM tong_hop_cham_cong
        WHERE ma_nv = OLD.ma_nv
          AND thang = EXTRACT(MONTH FROM OLD.ngay_lam)::INT
          AND nam = EXTRACT(YEAR FROM OLD.ngay_lam)::INT
          AND da_chot = TRUE
    ) THEN
        RAISE EXCEPTION 'Lỗi: Không thể xóa chấm công đã chốt (mã chấm công: %, ngày làm: %)',
            OLD.ma_cc, OLD.ngay_lam;
    END IF;

    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_chan_xoa_cham_cong_da_chot ON cham_cong;
CREATE TRIGGER trg_chan_xoa_cham_cong_da_chot
BEFORE DELETE ON cham_cong
FOR EACH ROW
EXECUTE FUNCTION fn_chan_xoa_cham_cong_da_chot();

-- Hàm hỗ trợ cập nhật tổng hợp chấm công (đã sửa lỗi cộng dồn khi nạp hàng loạt)
CREATE OR REPLACE FUNCTION fn_cap_nhat_tong_hop_cham_cong(
    p_ma_nv VARCHAR(10),
    p_ngay_lam DATE,
    p_delta_ngay INT,
    p_delta_gio NUMERIC(10,2)
)
RETURNS VOID AS $$
DECLARE
    v_thang INT := EXTRACT(MONTH FROM p_ngay_lam)::INT;
    v_nam INT := EXTRACT(YEAR FROM p_ngay_lam)::INT;
BEGIN
    UPDATE tong_hop_cham_cong
    SET tong_ngay_cong = tong_ngay_cong + p_delta_ngay,
        tong_gio_lam = tong_gio_lam + p_delta_gio
    WHERE ma_nv = p_ma_nv
      AND thang = v_thang
      AND nam = v_nam;

    IF NOT FOUND THEN
        IF p_delta_ngay > 0 OR p_delta_gio > 0 THEN
            INSERT INTO tong_hop_cham_cong (
                thang, nam, ma_nv, tong_ngay_cong, tong_gio_lam
            )
            VALUES (v_thang, v_nam, p_ma_nv, p_delta_ngay, p_delta_gio);
        END IF;
    END IF;

    DELETE FROM tong_hop_cham_cong
    WHERE ma_nv = p_ma_nv
      AND thang = v_thang
      AND nam = v_nam
      AND tong_ngay_cong = 0
      AND da_chot = FALSE;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION fn_trg_cap_nhat_tong_hop_row()
RETURNS TRIGGER AS $$
DECLARE
    v_delta_ngay INT;
    v_delta_gio NUMERIC(10,2);
BEGIN
    IF TG_OP = 'INSERT' THEN
        SELECT CASE WHEN COUNT(*) = 1 THEN 1 ELSE 0 END
        INTO v_delta_ngay
        FROM cham_cong
        WHERE ma_nv = NEW.ma_nv AND ngay_lam = NEW.ngay_lam;

        PERFORM fn_cap_nhat_tong_hop_cham_cong(
            NEW.ma_nv, NEW.ngay_lam, v_delta_ngay, COALESCE(NEW.so_gio_lam, 0)
        );
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        SELECT CASE WHEN COUNT(*) = 0 THEN -1 ELSE 0 END
        INTO v_delta_ngay
        FROM cham_cong
        WHERE ma_nv = OLD.ma_nv AND ngay_lam = OLD.ngay_lam;

        PERFORM fn_cap_nhat_tong_hop_cham_cong(
            OLD.ma_nv, OLD.ngay_lam, v_delta_ngay, -COALESCE(OLD.so_gio_lam, 0)
        );
        RETURN OLD;
    ELSE
        v_delta_gio := COALESCE(NEW.so_gio_lam, 0) - COALESCE(OLD.so_gio_lam, 0);

        IF OLD.ma_nv IS NOT DISTINCT FROM NEW.ma_nv
           AND OLD.ngay_lam IS NOT DISTINCT FROM NEW.ngay_lam THEN
            PERFORM fn_cap_nhat_tong_hop_cham_cong(
                NEW.ma_nv, NEW.ngay_lam, 0, v_delta_gio
            );
        ELSE
            SELECT CASE WHEN COUNT(*) = 0 THEN -1 ELSE 0 END
            INTO v_delta_ngay
            FROM cham_cong
            WHERE ma_nv = OLD.ma_nv AND ngay_lam = OLD.ngay_lam;

            PERFORM fn_cap_nhat_tong_hop_cham_cong(
                OLD.ma_nv, OLD.ngay_lam, v_delta_ngay, -COALESCE(OLD.so_gio_lam, 0)
            );

            SELECT CASE WHEN COUNT(*) = 1 THEN 1 ELSE 0 END
            INTO v_delta_ngay
            FROM cham_cong
            WHERE ma_nv = NEW.ma_nv AND ngay_lam = NEW.ngay_lam;

            PERFORM fn_cap_nhat_tong_hop_cham_cong(
                NEW.ma_nv, NEW.ngay_lam, v_delta_ngay, COALESCE(NEW.so_gio_lam, 0)
            );
        END IF;

        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_cap_nhat_tong_hop_row ON cham_cong;
CREATE TRIGGER trg_cap_nhat_tong_hop_row
AFTER INSERT OR UPDATE OR DELETE ON cham_cong
FOR EACH ROW
EXECUTE FUNCTION fn_trg_cap_nhat_tong_hop_row();

-- 4. Trigger trọng tâm 2: Cập nhật tổng hợp công mức câu lệnh (DT23)
-- Tác giả: Võ Trọng Thủy
CREATE OR REPLACE FUNCTION fn_trg_cap_nhat_tong_hop_stmt()
RETURNS TRIGGER AS $$
BEGIN
    WITH nhom_anh_huong AS (
        SELECT DISTINCT
            EXTRACT(MONTH FROM ngay_lam)::INT AS thang,
            EXTRACT(YEAR FROM ngay_lam)::INT AS nam,
            ma_nv
        FROM new_rows
    )
    INSERT INTO tong_hop_cham_cong (thang, nam, ma_nv, tong_ngay_cong, tong_gio_lam)
    SELECT
        n.thang,
        n.nam,
        n.ma_nv,
        COUNT(DISTINCT cc.ngay_lam)::INT AS tong_ngay_cong,
        COALESCE(SUM(cc.so_gio_lam), 0)::NUMERIC(10,2) AS tong_gio_lam
    FROM nhom_anh_huong n
    JOIN cham_cong cc
      ON cc.ma_nv = n.ma_nv
     AND EXTRACT(MONTH FROM cc.ngay_lam)::INT = n.thang
     AND EXTRACT(YEAR FROM cc.ngay_lam)::INT = n.nam
    GROUP BY n.thang, n.nam, n.ma_nv
    ON CONFLICT (thang, nam, ma_nv)
    DO UPDATE SET
        tong_ngay_cong = EXCLUDED.tong_ngay_cong,
        tong_gio_lam = EXCLUDED.tong_gio_lam;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Tác giả: Võ Trọng Thủy
DROP TRIGGER IF EXISTS trg_cap_nhat_tong_hop_stmt ON cham_cong;
CREATE TRIGGER trg_cap_nhat_tong_hop_stmt
AFTER INSERT ON cham_cong
REFERENCING NEW TABLE AS new_rows
FOR EACH STATEMENT
EXECUTE FUNCTION fn_trg_cap_nhat_tong_hop_stmt();