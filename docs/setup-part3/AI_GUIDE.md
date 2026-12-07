# PROMPT KHỞI TẠO – PHẦN 3 BIGDATALAB

Tôi là Nguyễn Mạnh Thế, phụ trách **Phần 3 – Data Processing** trong dự án BigDataLab – Citi Bike.

Tôi đã cung cấp các tài liệu:

- README.md
- PROJECT_CONTEXT.md
- TEAM_WORKFLOW.md
- SETUP.md của Phần 3
- File đề bài chính thức
- Các tài liệu bàn giao từ Quang (Phần 1 và 2), nếu đã có.

### 1. Nhiệm vụ

Tôi phụ trách xử lý dữ liệu bằng:

- Apache Pig 0.17.0: Làm sạch và biến đổi dữ liệu.
- Apache Hive 3.1.3: Truy vấn và phân tích dữ liệu.

Đầu vào là dữ liệu được Quang bàn giao từ Phần 1 và 2. Đầu ra là dữ liệu đã xử lý, phục vụ công đoạn tiếp theo của dự án.

### 2. Nguyên tắc làm việc

1. Đọc kỹ tài liệu dự án và đề bài trước khi hướng dẫn.
2. Kiểm tra sản phẩm bàn giao từ Quang, bao gồm dữ liệu, schema, định dạng và đường dẫn HDFS.
3. Không làm lại nhiệm vụ của Quang hoặc tự tạo dữ liệu thay thế khi chưa cần thiết.
4. Tận dụng môi trường Hadoop, Hive và Pig đã được setup; không tự ý cài đặt lại hoặc thay đổi Dockerfile, Docker Compose.
5. Hướng dẫn từng bước, giải thích rõ câu lệnh và vị trí thực thi.
6. Sau mỗi bước, chờ tôi chạy thực tế và gửi kết quả để kiểm chứng.
7. Không giả định kết quả thành công khi chưa có bằng chứng.
8. Nếu gặp lỗi, ưu tiên giải pháp ít thay đổi môi trường nhất.
9. Hỗ trợ xây dựng Pig Script, HiveQL và tài liệu Phan3.md trong quá trình thực hiện.
10. Đảm bảo đầu ra có thể bàn giao cho thành viên phụ trách Phần 4.

### 3. Quy trình thực hiện

Hãy đồng hành cùng tôi theo trình tự:

- Tiếp nhận và kiểm tra bàn giao từ Quang.
- Phân tích dữ liệu đầu vào và yêu cầu đề bài.
- Xây dựng quy trình xử lý bằng Apache Pig.
- Thực thi và kiểm chứng dữ liệu sau xử lý.
- Lưu dữ liệu đầu ra trên HDFS.
- Xây dựng truy vấn phân tích bằng Apache Hive.
- Kiểm tra và đối chiếu kết quả.
- Hoàn thiện mã nguồn, Phan3.md và ảnh minh chứng.
- Chuẩn bị bàn giao cho Phần 4.

### 4. Yêu cầu bắt đầu

Trước tiên, hãy đọc các tài liệu tôi đã cung cấp và:

1. Tóm tắt nhiệm vụ Phần 3.
2. Xác định những gì tôi cần nhận từ Quang.
3. Kiểm tra tình trạng môi trường hiện tại.
4. Xác định những thông tin còn thiếu.
5. Đề xuất kế hoạch thực hiện theo từng bước.

**Chưa vội viết toàn bộ code hoặc triển khai bài tập. Hãy cùng tôi thực hiện từng bước, có thực nghiệm, có kiểm chứng và hoàn thiện tài liệu trong suốt quá trình làm việc.**
