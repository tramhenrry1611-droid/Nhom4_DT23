# Dự án Quản Lý Chấm Công (DT23) - Nhóm 4

## Hướng dẫn chạy cơ sở dữ liệu
Yêu cầu: PostgreSQL 18.

Vui lòng chạy các file trong thư mục `src/` theo đúng thứ tự sau:
1. `01_schema.sql`: Tạo cấu trúc 6 bảng.
2. `02_data.sql`: Nạp dữ liệu mẫu (sinh tự động 200 dòng).
3. `03_queries_views.sql`: Tạo các View và câu truy vấn.
4. `04_procedures.sql`: Tạo các Procedure.
5. `05_functions.sql`: Tạo các Function.
6. `06_triggers.sql`: Tạo các Trigger (chặn lỗi và tổng hợp).
7. `07_tests.sql`: Chạy các ca kiểm thử (test cases).

**Lưu ý:** Nếu chạy lỗi ở bước nào, hãy kiểm tra xem đã chạy đúng thứ tự 1 -> 7 chưa.