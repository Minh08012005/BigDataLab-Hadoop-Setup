# TEAM WORKFLOW – BIGDATALAB

> **Ngày cập nhật:** 01/12/2026  
> **Mục đích:** Thống nhất mô hình làm việc, phân công trách nhiệm, quy trình phát triển và tích hợp pipeline của nhóm Big Data.

---

## 1. MÔ HÌNH LÀM VIỆC

Nhóm áp dụng mô hình:

**Individual Development → GitHub Review → Pipeline Integration**

Nguyên tắc:

- Mỗi thành viên chủ động phát triển nhiệm vụ được giao trên máy cá nhân.
- Các thành viên sử dụng chung bộ cấu hình môi trường do nhóm chuẩn hóa.
- AI được sử dụng như công cụ hỗ trợ lập trình, giải thích công nghệ, xử lý lỗi và kiểm thử.
- Mã nguồn và cấu hình được quản lý tập trung trên GitHub.
- Các sản phẩm được review trước khi tích hợp vào pipeline hoàn chỉnh.

### Sơ đồ quy trình

```text
       PHÂN CÔNG NHIỆM VỤ
               |
               v
    PHÁT TRIỂN ĐỘC LẬP
       (Máy cá nhân)
               |
               v
       AI HỖ TRỢ PHÁT TRIỂN
               |
               v
       KIỂM THỬ CÔNG ĐOẠN
               |
               v
        GITHUB / PULL REQUEST
               |
               v
       REVIEW VÀ XÁC NHẬN
          /          \
         /            \
      ĐẠT            CHƯA ĐẠT
       |                 |
       v                 v
    TÍCH HỢP         CHỈNH SỬA
       |
       v
  PIPELINE HOÀN CHỈNH
       |
       v
  KIỂM THỬ END-TO-END
```

---

## 2. PHÂN CÔNG VAI TRÒ

### 2.1. Nhóm trưởng – Trường

- Điều phối hoạt động và phân công nhiệm vụ.
- Theo dõi tiến độ thực hiện của các thành viên.
- Phối hợp review source code và kết quả thực nghiệm.
- Tham gia quyết định chấp nhận hoặc yêu cầu chỉnh sửa sản phẩm.
- Phối hợp kiểm thử và tích hợp pipeline hoàn chỉnh.

### 2.2. Minh – Phụ trách môi trường và Airflow

- Xây dựng, chuẩn hóa và duy trì môi trường Docker/Hadoop.
- Xây dựng tài liệu hướng dẫn setup cho các thành viên.
- Hỗ trợ kỹ thuật trong quá trình triển khai.
- Trực tiếp đảm nhận thành phần Apache Airflow trong pipeline.
- Thiết kế và quản lý các DAG điều phối workflow.
- Phối hợp với Trường review và tích hợp các công đoạn.

### 2.3. Các thành viên

- Thực hiện nhiệm vụ theo phân công.
- Chủ động nghiên cứu và sử dụng AI để hỗ trợ công việc.
- Phát triển và kiểm thử trên môi trường cá nhân.
- Quản lý source code trên GitHub.
- Bàn giao sản phẩm kèm kết quả thực nghiệm và minh chứng.
- Chủ động báo cáo khó khăn hoặc vấn đề kỹ thuật.

---

## 3. NGUYÊN TẮC PHÁT TRIỂN

### 3.1. Môi trường làm việc

Các thành viên sử dụng bộ môi trường Hadoop đã được nhóm chuẩn hóa:

- Docker Image Hadoop 3.3.6.
- Docker Compose.
- Startup Script.
- HDFS và YARN.

Mỗi thành viên triển khai môi trường trên máy cá nhân, không cần tự cài đặt và cấu hình Hadoop từ đầu.

Airflow được Minh phụ trách triển khai và tích hợp trong pipeline.

### 3.2. Sử dụng AI

Các thành viên được khuyến khích sử dụng AI để:

- Tìm hiểu công nghệ và kiến thức chuyên môn.
- Hỗ trợ viết và giải thích code.
- Phân tích lỗi và đề xuất phương án xử lý.
- Hỗ trợ kiểm thử và đánh giá kết quả.
- Hỗ trợ viết tài liệu kỹ thuật.

**Lưu ý:**

- Thành viên phải hiểu nội dung code do AI đề xuất.
- Phải kiểm tra và chạy thử trước khi bàn giao.
- Không đưa mật khẩu, token hoặc thông tin nhạy cảm vào AI.
- Không chấp nhận kết quả AI nếu chưa được kiểm chứng.

---

## 4. QUY TRÌNH GIT VÀ BÀN GIAO

### 4.1. Quy trình làm việc

1. Nhận nhiệm vụ từ nhóm trưởng.
2. Clone repository và tạo branch riêng cho công việc.
3. Phát triển và kiểm thử trên máy cá nhân.
4. Commit và push source code lên GitHub.
5. Tạo Pull Request để review.
6. Trường và Minh kiểm tra kết quả.
7. Chỉnh sửa nếu có yêu cầu.
8. Merge khi được chấp nhận.

### 4.2. Quy ước branch

| Branch      | Mục đích                   |
| ----------- | -------------------------- |
| `main`      | Phiên bản ổn định của nhóm |
| `feature/*` | Phát triển chức năng mới   |
| `fix/*`     | Sửa lỗi                    |
| `docs/*`    | Cập nhật tài liệu          |

Ví dụ:

```bash
git checkout -b feature/data-ingestion
```

### 4.3. Nội dung bàn giao

Mỗi thành viên cần cung cấp:

- Source code và file cấu hình liên quan.
- Hướng dẫn chạy công đoạn.
- Mô tả dữ liệu đầu vào và đầu ra.
- Kết quả kiểm thử thực tế.
- Ảnh chụp màn hình hoặc log minh chứng.
- Các phụ thuộc và lưu ý khi tích hợp với công đoạn tiếp theo.

---

## 5. QUY TRÌNH REVIEW VÀ TÍCH HỢP

### 5.1. Review

Trường và Minh phối hợp kiểm tra theo các tiêu chí:

| Tiêu chí     | Nội dung                                   |
| ------------ | ------------------------------------------ |
| Functional   | Công đoạn thực hiện đúng nhiệm vụ          |
| Reproducible | Có thể chạy lại và tái tạo kết quả         |
| Compatible   | Đầu ra tương thích với công đoạn tiếp theo |
| Documented   | Có hướng dẫn và minh chứng                 |

Sản phẩm chưa đạt sẽ được trả lại để chỉnh sửa.

### 5.2. Tích hợp pipeline

- Các công đoạn đã được review và chấp nhận mới được đưa vào pipeline chính.
- Pipeline hoàn chỉnh được tích hợp và kiểm thử trên một máy chính do nhóm thống nhất (máy của Minh hoặc Trường).
- Minh phụ trách thành phần Airflow và điều phối workflow.
- Trường phối hợp kiểm tra tiến độ, chất lượng và kết quả tích hợp.
- Nhóm thực hiện kiểm thử end-to-end trước khi xác nhận hoàn thành.

---

## 6. KẾ HOẠCH THỰC HIỆN

| Thời gian | Công việc                                             |
| --------- | ----------------------------------------------------- |
| 01–02/12  | Hoàn thiện tài liệu và setup môi trường cho toàn nhóm |
| 03–06/12  | Phát triển các công đoạn được phân công               |
| 07–10/12  | Review, chỉnh sửa và tích hợp                         |
| 11–13/12  | Kiểm thử pipeline, hoàn thiện báo cáo và slide        |
| 14/12     | Trình bày sản phẩm                                    |

---

## 7. NGUYÊN TẮC CHUNG

1. Mỗi thành viên chịu trách nhiệm với nhiệm vụ được giao.
2. Ưu tiên phát triển độc lập, hạn chế phụ thuộc vào máy tính của thành viên khác.
3. Thống nhất cấu hình, phiên bản và quy ước dữ liệu.
4. Mọi sản phẩm phải được kiểm thử trước khi bàn giao.
5. Không tự ý thay đổi cấu hình môi trường chung khi chưa thống nhất.
6. Mọi thay đổi source code phải được quản lý trên GitHub.
7. Ưu tiên hoàn thành và tích hợp từng công đoạn sớm, tránh dồn công việc vào những ngày cuối.

---

**BIGDATALAB – INDIVIDUAL DEVELOPMENT, COLLABORATIVE REVIEW, INTEGRATED PIPELINE.**
