# HƯỚNG DẪN SỬ DỤNG AI – PHẦN 1 & 2

**Dự án:** BigDataLab – Citi Bike  
**Người phụ trách:** Đào Duy Quang  
**Phạm vi:** Data Storage & Data Ingestion

---

## 1. Mục đích

Tài liệu hướng dẫn thành viên sử dụng AI để hỗ trợ
thực hiện nhiệm vụ được phân công, đảm bảo kết quả
phù hợp với kiến trúc, môi trường và quy trình
làm việc chung của dự án.

Có thể sử dụng ChatGPT, Claude, Gemini hoặc
các công cụ AI hỗ trợ lập trình khác.

AI đóng vai trò hỗ trợ kỹ thuật, giải thích,
phân tích lỗi và xây dựng tài liệu.

Thành viên chịu trách nhiệm kiểm chứng,
hiểu và giải thích được sản phẩm của mình.

## 2. Điều kiện trước khi sử dụng AI

Hoàn thành các tài liệu sau:

- [README.md](../../README.md)
- [SETUP.md](SETUP.md)

Đảm bảo các thành phần sau hoạt động:

- Hadoop, HDFS và YARN.
- PostgreSQL nguồn.
- Apache Sqoop.
- Apache Flume.
- PostgreSQL JDBC Driver.
- Docker Network bigdata-net.

Các bài kiểm thử trong SETUP.md sử dụng dữ liệu
mẫu, không phải bài làm chính thức.

Nếu chưa hoàn thành setup, cần xử lý lỗi môi trường
trước khi triển khai nghiệp vụ.

## 3. Cung cấp bối cảnh dự án cho AI

Tạo một cuộc hội thoại hoặc Project riêng
trên công cụ AI đang sử dụng.

Cung cấp các tài liệu phiên bản mới nhất:

| Tài liệu           | Mục đích                           |
| ------------------ | ---------------------------------- |
| README.md          | Môi trường chung                   |
| PROJECT_CONTEXT.md | Bối cảnh và kiến trúc dự án        |
| TEAM_WORKFLOW.md   | Quy trình làm việc nhóm            |
| SETUP.md           | Môi trường kỹ thuật đã chuẩn bị    |
| AI_GUIDE.md        | Nguyên tắc sử dụng AI              |
| File đề bài        | Yêu cầu chính thức của bài tập lớn |

Có thể cung cấp thêm:

- Link GitHub repository.
- Dockerfile và Docker Compose.
- Cấu hình liên quan đến nhiệm vụ.
- Kết quả Terminal thực tế.
- Thông tin bộ dữ liệu Citi Bike.

Nếu AI không truy cập được repository,
hãy tải các file cần thiết lên trực tiếp.

Không cung cấp mật khẩu cá nhân, token,
SSH private key hoặc thông tin nhạy cảm.

## 4. Prompt khởi tạo

Sao chép nội dung sau và gửi cho AI sau khi
đã cung cấp đầy đủ tài liệu.

---

Tôi là Đào Duy Quang, thành viên phụ trách
Phần 1 và Phần 2 trong dự án BigDataLab Citi Bike.

Tôi đã cung cấp các tài liệu về bối cảnh,
kiến trúc, môi trường, quy trình làm việc
và yêu cầu bài tập lớn.

Tôi đã hoàn thành setup môi trường theo
README.md và SETUP.md của dự án.

Hãy đọc kỹ các tài liệu trước khi hướng dẫn.

Nhiệm vụ của tôi:

- Phần 1: Data Storage.
- Phần 2: Data Ingestion.

Hãy hỗ trợ tôi thực hiện nhiệm vụ theo
đúng yêu cầu trong file đề bài.

Các nguyên tắc bắt buộc:

1. Tận dụng môi trường hiện tại của dự án.
2. Không tự ý cài đặt lại Hadoop, Sqoop,
   Flume hoặc PostgreSQL.
3. Không tự ý thay đổi Dockerfile,
   Docker Compose hoặc kiến trúc chung.
4. Sử dụng đúng phiên bản công nghệ,
   tên container và Docker Network hiện tại.
5. Không giả định dữ liệu hoặc file đã tồn tại
   nếu chưa được kiểm tra.
6. Hướng dẫn từng bước và giải thích câu lệnh.
7. Phân biệt rõ câu lệnh chạy tại PowerShell,
   Linux Container, PostgreSQL và HDFS.
8. Sau mỗi bước, yêu cầu tôi cung cấp
   kết quả thực tế để kiểm chứng.
9. Không tự tạo kết quả thực nghiệm
   hoặc ảnh minh chứng giả.
10. Đồng thời hỗ trợ xây dựng nội dung
    Phan1.md và Phan2.md.
11. Đảm bảo dữ liệu đầu ra có thể bàn giao
    cho thành viên phụ trách Phần 3.
12. Nếu cần thay đổi cấu hình chung,
    phải thông báo trước để người quản lý
    dự án xem xét.
13. Không hướng dẫn xóa container, volume
    hoặc format HDFS khi chưa xác định
    nguyên nhân và ảnh hưởng.

Trước tiên, hãy thực hiện:

- Tóm tắt bối cảnh dự án.
- Xác định môi trường kỹ thuật hiện tại.
- Phân tích yêu cầu Phần 1 và Phần 2.
- Xác định dữ liệu đầu vào và đầu ra.
- Lập kế hoạch thực hiện từng bước.
- Chỉ ra những thông tin còn thiếu.

Chưa triển khai toàn bộ bài tập ngay.
Hãy cùng tôi thực hiện lần lượt từng bước,
kiểm chứng kết quả và xây dựng tài liệu
trong quá trình thực hiện.

---

## 5. Quy trình làm việc với AI

Áp dụng quy trình sau trong suốt quá trình làm bài:

```text
Đọc yêu cầu
    |
    v
AI đề xuất câu lệnh và giải thích
    |
    v
Thành viên thực hiện trên máy cá nhân
    |
    v
Gửi kết quả thực tế cho AI
    |
    v
Kiểm tra và xử lý lỗi
    |
    v
Lưu ảnh minh chứng
    |
    v
Bổ sung nội dung vào file Markdown
    |
    v
Chuyển sang bước tiếp theo
```

Không yêu cầu AI viết toàn bộ báo cáo thực nghiệm
khi chưa thực hiện các bước trên máy cá nhân.

## 6. Prompt sử dụng trong quá trình thực hiện

### 6.1. Khi bắt đầu một bước mới

Hãy hướng dẫn tôi thực hiện bước tiếp theo
dựa trên môi trường hiện tại của dự án.

Giải thích mục đích, câu lệnh, vị trí thực thi,
kết quả mong đợi và điều kiện hoàn thành.

### 6.2. Khi gặp lỗi

Đây là câu lệnh tôi vừa thực hiện và
kết quả Terminal thực tế.

Hãy phân tích nguyên nhân lỗi dựa trên
cấu hình hiện tại của dự án.

Ưu tiên giải pháp ít thay đổi hệ thống nhất.
Không tự ý yêu cầu cài đặt lại môi trường
hoặc xóa dữ liệu.

### 6.3. Khi thực hiện thành công

Đây là kết quả thực nghiệm của tôi.

Hãy kiểm tra kết quả đã đáp ứng yêu cầu chưa.

Nếu đã thành công, hãy soạn nội dung Markdown
để tôi bổ sung vào Phan1.md hoặc Phan2.md,
bao gồm:

- Mục đích.
- Câu lệnh thực hiện.
- Giải thích.
- Kết quả thực tế.
- Đường dẫn ảnh minh chứng.
- Đánh giá kết quả.

Không bổ sung những kết quả chưa được kiểm chứng.

### 6.4. Khi hoàn thành nhiệm vụ

Hãy rà soát bài làm của tôi dựa trên
file đề bài và tài liệu dự án.

Kiểm tra:

- Mức độ đáp ứng yêu cầu.
- Tính chính xác của câu lệnh.
- Khả năng tái tạo kết quả.
- Tính nhất quán của cấu hình.
- Chất lượng tài liệu và ảnh minh chứng.
- Khả năng bàn giao dữ liệu cho Phần 3.

Chỉ ra các nội dung còn thiếu hoặc
chưa được kiểm chứng.

## 7. Những việc không được tự ý thực hiện

- Thay đổi kiến trúc pipeline.
- Thay đổi phiên bản công nghệ.
- Thay đổi cấu hình chung của repository.
- Xóa container hoặc Docker Volume.
- Format lại HDFS.
- Thay đổi đường dẫn dữ liệu đã thống nhất.
- Commit dữ liệu thô dung lượng lớn.
- Commit thông tin xác thực cá nhân.
- Sử dụng kết quả thực nghiệm do AI tự tạo.
- Push trực tiếp lên branch main.

Nếu AI đề xuất những thay đổi trên,
cần trao đổi với người quản lý dự án trước.

## 8. Checklist trước khi tạo Pull Request

- [ ] Hoàn thành yêu cầu Phần 1.
- [ ] Hoàn thành yêu cầu Phần 2.
- [ ] Sử dụng bộ dữ liệu theo đúng đề bài.
- [ ] Kiểm chứng các câu lệnh thực tế.
- [ ] Hoàn thiện Phan1.md.
- [ ] Hoàn thiện Phan2.md.
- [ ] Bổ sung code và file cấu hình.
- [ ] Bổ sung ảnh minh chứng thực tế.
- [ ] Giải thích được các công nghệ sử dụng.
- [ ] Thống nhất dữ liệu đầu ra cho Phần 3.
- [ ] Không chứa thông tin nhạy cảm.
- [ ] Tuân thủ TEAM_WORKFLOW.md.

## 9. Kết luận

AI là công cụ hỗ trợ thực hiện nhiệm vụ,
không thay thế trách nhiệm của thành viên.

Mọi câu lệnh, cấu hình, kết quả thực nghiệm
và nội dung tài liệu cần được thành viên
kiểm tra trước khi đưa lên repository.

Sản phẩm cuối cùng phải đáp ứng đề bài,
phù hợp với kiến trúc chung và có khả năng
tái tạo trên môi trường của nhóm.
