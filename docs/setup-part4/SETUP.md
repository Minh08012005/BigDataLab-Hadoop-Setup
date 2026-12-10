# PART 4 – AIRFLOW ENVIRONMENT SETUP

## 1. Mục tiêu

Tài liệu hướng dẫn cài đặt, cấu hình và kiểm tra môi trường Apache Airflow phục vụ Phần 4 – Workflow Orchestration của dự án BigDataLab_CitiBike.

Nhóm sử dụng Apache Airflow thay cho Oozie để xây dựng và điều phối pipeline xử lý dữ liệu.

Pipeline dự kiến bao gồm:

1. Thu thập dữ liệu từ PostgreSQL bằng Sqoop hoặc từ nguồn log bằng Flume.
2. Lưu trữ dữ liệu trên HDFS.
3. Xử lý dữ liệu bằng Hive hoặc Apache Pig.
4. Điều phối các bước thực hiện thông qua Apache Airflow.

**Phạm vi tài liệu:** Chuẩn bị môi trường, cấu hình kết nối và kiểm tra khả năng vận hành Airflow. Việc xây dựng DAG hoàn chỉnh thuộc nhiệm vụ phát triển Phần 4.

## 2. Kiến trúc môi trường

### 2.1. Công nghệ sử dụng

| Thành phần             | Công nghệ / Phiên bản           |
| ---------------------- | ------------------------------- |
| Container              | Docker                          |
| Workflow Orchestration | Apache Airflow 3.1.3            |
| Metadata Database      | PostgreSQL 16                   |
| Message Broker         | Redis 7.2                       |
| Hadoop                 | Hadoop 3.3.6                    |
| Hệ điều hành           | Windows, sử dụng Docker Desktop |

### 2.2. Các service Airflow

Docker Compose hiện tại khai báo các service:

| Service               | Chức năng                         |
| --------------------- | --------------------------------- |
| postgres              | Lưu trữ metadata                  |
| redis                 | Message broker                    |
| airflow-init          | Khởi tạo Airflow                  |
| airflow-apiserver     | Cung cấp API và giao diện Airflow |
| airflow-dag-processor | Phân tích DAG                     |
| airflow-scheduler     | Lập lịch tác vụ                   |
| airflow-triggerer     | Xử lý tác vụ bất đồng bộ          |
| airflow-worker        | Thực thi task                     |

### 2.3. Cấu trúc thư mục

```text
airflow/
├── config/
├── dags/
├── logs/
├── plugins/
├── .env
├── .env.example
├── docker-compose.yaml
├── docker-compose.override.yaml
└── init-hive-metastore.sql
```

## 3. Kiểm tra cấu hình ban đầu

### 3.1. Kiểm tra file cấu hình

Kiểm tra file `.env.example`:

```powershell
Get-Content .\airflow\.env.example
```

Cấu hình mẫu hiện tại:

```env
AIRFLOW_UID=50000
AIRFLOW_FERNET_KEY=REPLACE_WITH_GENERATED_FERNET_KEY
```

Lưu ý: Fernet key cần được tạo và cấu hình trước khi khởi chạy môi trường thực tế.

### 3.2. Kiểm tra Docker Compose

Kiểm tra cấu hình Compose chính:

```powershell
docker compose -f .\airflow\docker-compose.yaml config --quiet
```

Kiểm tra danh sách service khi kết hợp file override:

```powershell
docker compose `
  -f .\airflow\docker-compose.yaml `
  -f .\airflow\docker-compose.override.yaml `
  config --services
```

Kiểm tra cấu hình tổng hợp:

```powershell
docker compose `
  -f .\airflow\docker-compose.yaml `
  -f .\airflow\docker-compose.override.yaml `
  config --quiet
```

**Kết quả thực nghiệm đã xác nhận:**

- Docker Compose chính được kiểm tra thành công.
- Docker Compose chính và override được kiểm tra thành công.
- Hệ thống nhận diện đủ 8 service như bảng tại mục 2.2.

**Ảnh minh chứng:**

![01 - Kiểm tra cấu hình Docker Compose](images/01-airflow-compose-validation.png)

---

## 4. Cấu hình môi trường Airflow

## 4. CẤU HÌNH MÔI TRƯỜNG AIRFLOW

### 4.1. Kiểm tra các file cấu hình

Airflow sử dụng Docker Compose để khởi chạy các dịch vụ điều phối workflow. Cấu hình được lưu trong thư mục `airflow/`.

Tại PowerShell, mở thư mục gốc repository và kiểm tra:

```powershell
Test-Path .\airflow\docker-compose.yaml
Test-Path .\airflow\docker-compose.override.yaml
Test-Path .\airflow\.env.example
```

**Kết quả mong đợi:** Cả ba lệnh đều trả về `True`.

### 4.2. Tạo file môi trường .env

File `.env` chứa các biến môi trường phục vụ quá trình khởi chạy Airflow.

Nếu chưa có file `.env`, tạo từ file mẫu:

```powershell
if (-not (Test-Path .\airflow\.env)) {
    Copy-Item .\airflow\.env.example .\airflow\.env
}
```

Mở file:

```powershell
code .\airflow\.env
```

Kiểm tra và cấu hình các biến môi trường cần thiết:

```env
AIRFLOW_UID=50000
AIRFLOW_FERNET_KEY=<YOUR_GENERATED_FERNET_KEY>
```

Lưu ý:

- Giữ nguyên các biến cấu hình khác đã có trong file mẫu.
- `AIRFLOW_UID` sử dụng giá trị 50000 theo cấu hình môi trường của dự án.
- `AIRFLOW_FERNET_KEY` cần được tạo riêng cho môi trường Airflow của từng thành viên.

### 4.3. Tạo Airflow Fernet Key

Airflow sử dụng Fernet Key để mã hóa và giải mã các thông tin nhạy cảm được lưu trong Metadata Database.

Mỗi môi trường Airflow độc lập cần có Fernet Key riêng.

**Bước 1: Tạo key**

Chạy lệnh PowerShell:

```powershell
docker run --rm --entrypoint python apache/airflow:3.1.3 -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
```

Docker sẽ sử dụng Airflow image để tạo một Fernet Key ngẫu nhiên.

**Bước 2: Cập nhật file `.env`**

Sao chép key vừa tạo và thay thế giá trị:

```env
AIRFLOW_FERNET_KEY=<YOUR_GENERATED_FERNET_KEY>
```

Lưu file sau khi cập nhật.

**Lưu ý quan trọng:**

- Không sử dụng Fernet Key của thành viên khác cho môi trường Airflow độc lập.
- Các thành phần Airflow cùng sử dụng một Metadata Database phải dùng chung Fernet Key.
- Không thay đổi key tùy tiện sau khi đã lưu dữ liệu được mã hóa.
- Không đưa file `.env` hoặc Fernet Key lên GitHub.

### 4.4. Kiểm tra bảo mật file .env

Kiểm tra xem Git có bỏ qua file `.env` hay không:

```powershell
git check-ignore -v .\airflow\.env
```

**Kết quả mong đợi:** Git hiển thị quy tắc trong `.gitignore` đang áp dụng cho `airflow/.env`.

File `.env` chỉ tồn tại trên máy cá nhân và không được commit lên repository.

File `.env.example` được sử dụng làm mẫu cấu hình để các thành viên khác có thể tự thiết lập môi trường.

### 4.5. Kiểm tra cấu hình Docker Compose

Sau khi hoàn tất cấu hình `.env`, chạy lệnh:

```powershell
docker compose --env-file .\airflow\.env `
  -f .\airflow\docker-compose.yaml `
  -f .\airflow\docker-compose.override.yaml `
  config --quiet
```

Kiểm tra mã kết thúc:

```powershell
if ($LASTEXITCODE -eq 0) {
    Write-Host "Airflow Compose configuration is valid." -ForegroundColor Green
} else {
    Write-Host "Airflow Compose configuration has errors." -ForegroundColor Red
}
```

**Kết quả mong đợi:**

- Docker Compose không báo lỗi YAML.
- Các biến môi trường cần thiết được nhận diện.
- Cấu hình Airflow hợp lệ và sẵn sàng cho bước khởi chạy.

### 4.6. Minh chứng thực nghiệm

Các ảnh minh chứng cần được bổ sung sau khi thực hiện trên máy cá nhân:

| Ảnh      | Nội dung minh chứng                                                 |
| -------- | ------------------------------------------------------------------- |
| Hình 4.1 | Kiểm tra sự tồn tại của `.env`, `.env.example` và các file Compose. |
| Hình 4.2 | File `.env` đã được cấu hình thành công (che giá trị Fernet Key).   |
| Hình 4.3 | Kết quả tạo Fernet Key thành công. Không hiển thị giá trị key.      |
| Hình 4.4 | Git xác nhận `.env` được ignore.                                    |
| Hình 4.5 | Docker Compose kiểm tra cấu hình thành công.                        |

**Kết luận:** Môi trường Airflow đã được cấu hình các biến môi trường cần thiết và vượt qua bước kiểm tra Docker Compose. Có thể chuyển sang bước khởi chạy và kiểm tra các dịch vụ Airflow.

## 5. KHỞI CHẠY MÔI TRƯỜNG AIRFLOW

### 5.1. Kiểm tra danh sách dịch vụ

Trước khi khởi chạy, kiểm tra các service được khai báo trong Docker Compose.

Tại PowerShell, chạy:

```powershell
docker compose --env-file .\airflow\.env `
  -f .\airflow\docker-compose.yaml `
  -f .\airflow\docker-compose.override.yaml `
  config --services
```

**Kết quả mong đợi:**

Docker Compose hiển thị danh sách các service của hệ thống, bao gồm các thành phần như:

- postgres
- redis
- airflow-apiserver
- airflow-scheduler
- airflow-dag-processor
- airflow-worker
- airflow-triggerer

Lưu ý: Danh sách thực tế phụ thuộc vào các service được khai báo trong repository.

### 5.2. Khởi chạy môi trường Airflow

Sau khi xác nhận cấu hình hợp lệ, khởi chạy toàn bộ môi trường:

```powershell
docker compose --env-file .\airflow\.env `
  -f .\airflow\docker-compose.yaml `
  -f .\airflow\docker-compose.override.yaml `
  up -d
```

**Mục đích:**

- Tạo và khởi chạy các container Airflow.
- Khởi chạy PostgreSQL để lưu metadata của Airflow.
- Khởi chạy Redis phục vụ cơ chế thực thi task.
- Khởi chạy các thành phần điều phối workflow.

Trong lần khởi chạy đầu tiên, Docker có thể cần tải các image và khởi tạo database. Quá trình này có thể mất vài phút.

**Kết quả mong đợi:**

Docker Compose hoàn tất mà không xuất hiện lỗi nghiêm trọng. Các container được tạo và bắt đầu khởi chạy.

### 5.3. Kiểm tra trạng thái các container

Chạy lệnh:

```powershell
docker compose --env-file .\airflow\.env `
  -f .\airflow\docker-compose.yaml `
  -f .\airflow\docker-compose.override.yaml `
  ps -a
```

**Kết quả mong đợi:**

- PostgreSQL ở trạng thái Up hoặc Healthy.
- Redis ở trạng thái Up hoặc Healthy.
- Các dịch vụ Airflow ở trạng thái Up hoặc Healthy.
- Container khởi tạo một lần (nếu có) có thể ở trạng thái Exited (0), đây là trạng thái bình thường khi khởi tạo thành công.

Không coi Exited (0) của một service khởi tạo một lần là lỗi.

### 5.4. Kiểm tra log của Airflow

Nếu các container chưa chuyển sang trạng thái hoạt động ổn định, kiểm tra log:

```powershell
docker compose --env-file .\airflow\.env `
  -f .\airflow\docker-compose.yaml `
  -f .\airflow\docker-compose.override.yaml `
  logs --tail 100
```

Mục đích: Quan sát log của các dịch vụ để phát hiện lỗi khởi tạo database, kết nối Redis hoặc lỗi cấu hình Airflow.

Nếu phát hiện lỗi, cần xử lý trước khi chuyển sang bước tiếp theo.

### 5.5. Truy cập giao diện Airflow

Mở trình duyệt trên máy tính và truy cập:

```text
http://localhost:8080
```

Đăng nhập bằng tài khoản được khai báo trong cấu hình Airflow.

Theo cấu hình mặc định của dự án, nếu không có biến môi trường ghi đè:

| Thông tin | Giá trị |
| --------- | ------- |
| Username  | airflow |
| Password  | airflow |

**Kết quả mong đợi:**

- Trang đăng nhập Airflow hiển thị.
- Đăng nhập thành công.
- Giao diện quản lý Airflow được mở.
- Có thể truy cập khu vực quản lý DAG và các chức năng của hệ thống.

### 5.6. Minh chứng thực nghiệm

Bổ sung các ảnh chụp màn hình sau khi thực hiện:

| Hình     | Nội dung                                                           |
| -------- | ------------------------------------------------------------------ |
| Hình 5.1 | Danh sách service được Docker Compose nhận diện.                   |
| Hình 5.2 | Kết quả thực hiện `docker compose up -d`.                          |
| Hình 5.3 | Kết quả `docker compose ps -a`, thể hiện trạng thái các container. |
| Hình 5.4 | Giao diện đăng nhập Airflow tại localhost:8080.                    |
| Hình 5.5 | Giao diện Airflow sau khi đăng nhập thành công.                    |

**Kết luận:** Môi trường Airflow đã được khởi chạy thành công. Các dịch vụ cần thiết hoạt động và giao diện quản lý Airflow có thể truy cập từ trình duyệt trên máy cá nhân.

### Lưu ý an toàn

Không sử dụng `docker compose down -v` trong quá trình xử lý lỗi khởi chạy thông thường vì có thể xóa các named volume và dữ liệu metadata đã lưu.
