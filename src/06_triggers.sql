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
CREATE TRIGGER trg_chan_cham_cong_khong_hop_le
BEFORE INSERT OR UPDATE ON cham_cong
FOR EACH ROW
EXECUTE FUNCTION fn_chan_cham_cong_khong_hop_le();