# Hướng dẫn tiếp nhận Phần 3 – Data Processing

## 1. Chuẩn bị repository

Lấy phiên bản mới nhất từ nhánh `main`:

```powershell
git switch main
git pull origin main
```

## 2. Chuẩn bị môi trường và dữ liệu

Trước khi thực hiện Phần 3, cần hoàn thành:

- `Phan1.md`: Chuẩn bị và lưu trữ dữ liệu nguồn trên HDFS.
- `Phan2.md`: Thực hiện thu thập dữ liệu bằng Sqoop và Flume.

Kiểm tra các bước trên đã chạy thành công và dữ liệu đầu vào đã sẵn sàng trên HDFS.

## 3. Thực hiện Phần 3 – Data Processing

Theo yêu cầu của đề bài:

- Sử dụng HiveQL để truy vấn phân tích hoặc làm sạch dữ liệu.
- Sử dụng Pig Script để minh họa xử lý dữ liệu theo hướng tương tự.
- Kiểm tra và lưu lại kết quả thực thi.

## 4. Sản phẩm bàn giao

Tạo file `Phan3.md` trong thư mục tài liệu Phần 3, bao gồm:

- Các bước thực hiện và câu lệnh.
- HiveQL và Pig Script.
- Kết quả chạy thực tế.
- Ảnh chụp màn hình minh chứng.

Sau khi hoàn thành, tạo nhánh làm việc riêng, commit và tạo Pull Request vào `main` để nhóm review.
