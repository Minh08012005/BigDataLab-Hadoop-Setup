# BigDataLab Hadoop Setup

Repository cung cấp cấu hình triển khai môi trường **Apache Hadoop 3.3.6** bằng Docker Compose, phục vụ dự án Big Data của nhóm.

Mục tiêu là giúp tất cả thành viên sử dụng chung một môi trường Hadoop đã được chuẩn bị và kiểm thử, hạn chế việc cài đặt, cấu hình thủ công trên từng máy.

> **Ngày cập nhật:** 01/12/2026  
> **Trạng thái:** Đã triển khai và kiểm thử trên máy phát triển của nhóm.

---

## 1. Mục tiêu của Repository

Repository này được xây dựng nhằm:

- Chuẩn hóa môi trường Hadoop cho các thành viên trong nhóm.
- Sử dụng Docker để giảm sự khác biệt về môi trường giữa các máy.
- Đơn giản hóa quá trình cài đặt và khởi động Hadoop.
- Bảo toàn dữ liệu HDFS khi container khởi động lại.
- Cung cấp hướng dẫn để thành viên mới có thể tự thiết lập môi trường.

## 2. Công nghệ sử dụng

| Công nghệ           | Vai trò                                    |
| ------------------- | ------------------------------------------ |
| Docker Desktop      | Quản lý container                          |
| Docker Compose      | Khởi tạo và quản lý môi trường             |
| Apache Hadoop 3.3.6 | Nền tảng xử lý và lưu trữ dữ liệu phân tán |
| HDFS                | Hệ thống lưu trữ dữ liệu phân tán          |
| YARN                | Quản lý tài nguyên và điều phối ứng dụng   |

## 3. Cấu trúc Repository

```text
BigDataLab-Hadoop-Setup/
│
├── docker-compose.yml
│
├── scripts/
│   └── start-hadoop.sh
│
├── .gitignore
│
└── README.md
```

### Vai trò của từng file

| File / Thư mục            | Chức năng                                                                            |
| ------------------------- | ------------------------------------------------------------------------------------ |
| `docker-compose.yml`      | Khai báo image Hadoop, container, port và các volume lưu trữ                         |
| `scripts/start-hadoop.sh` | Kiểm tra trạng thái NameNode, xử lý khởi tạo lần đầu và khởi động các dịch vụ Hadoop |
| `.gitignore`              | Loại trừ các file và dữ liệu cục bộ không cần đưa lên Git                            |
| `README.md`               | Hướng dẫn sử dụng Repository và thiết lập môi trường                                 |

**Lưu ý về `start-hadoop.sh`:**

Script có cơ chế kiểm tra trạng thái NameNode trước khi khởi động:

- Nếu NameNode đã được khởi tạo, script bỏ qua bước format.
- Nếu đây là lần khởi tạo đầu tiên và thư mục dữ liệu trống, script mới thực hiện format.
- Nếu phát hiện dữ liệu tồn tại nhưng thiếu metadata cần thiết, script dừng lại để tránh format nhầm và làm mất dữ liệu.

Nhờ đó, dữ liệu và metadata HDFS được bảo vệ qua các lần khởi động lại container.

## 4. Yêu cầu trước khi cài đặt

Thành viên cần chuẩn bị:

1. Windows 10/11.
2. Docker Desktop đã được cài đặt và đang hoạt động.
3. Git đã được cài đặt.
4. Visual Studio Code (khuyến nghị).

Kiểm tra Docker bằng PowerShell:

```powershell
docker --version
docker compose version
```

Kiểm tra Docker Engine:

```powershell
docker info
```

**Kết quả mong đợi:** Các lệnh trả về thông tin phiên bản và Docker Engine hoạt động bình thường.

## 5. Hướng dẫn thiết lập môi trường

### Bước 1. Clone Repository

Mở Terminal trong VS Code hoặc PowerShell.

Chạy:

```powershell
git clone https://github.com/Minh08012005/BigDataLab-Hadoop-Setup.git
```

Di chuyển vào thư mục:

```powershell
cd BigDataLab-Hadoop-Setup
```

### Bước 2. Kiểm tra cấu trúc Repository

Chạy:

```powershell
Get-ChildItem -Recurse
```

Xác nhận có các thành phần:

- `docker-compose.yml`
- `scripts/start-hadoop.sh`
- `.gitignore`
- `README.md`

### Bước 3. Kiểm tra cấu hình Docker Compose

Chạy:

```powershell
docker compose config
```

**Kết quả mong đợi:** Docker hiển thị cấu hình đã chuẩn hóa, không có lỗi YAML.

Đồng thời xác nhận cấu hình sử dụng image:

```text
minh119962/bigdatalab-hadoop:3.3.6
```

### Bước 4. Khởi động Hadoop

Chạy:

```powershell
docker compose up -d
```

Docker sẽ tải image nếu máy chưa có, tạo container, network và các volume cần thiết.

Kiểm tra container:

```powershell
docker ps
```

**Kết quả mong đợi:** Container `hadoop-node` có trạng thái `Up`.

### Bước 5. Kiểm tra các dịch vụ Hadoop

Chạy:

```powershell
docker exec hadoop-node jps
```

Các dịch vụ cần xuất hiện:

- NameNode
- DataNode
- ResourceManager
- NodeManager

Ngoài ra, kết quả có thể hiển thị tiến trình `Jps` của chính lệnh kiểm tra.

### Bước 6. Kiểm tra trạng thái HDFS

Kiểm tra Safe Mode:

```powershell
docker exec hadoop-node hdfs dfsadmin -safemode get
```

**Kết quả mong đợi:**

```text
Safe mode is OFF
```

Kiểm tra thư mục gốc HDFS:

```powershell
docker exec hadoop-node hdfs dfs -ls /
```

### Bước 7. Truy cập giao diện Hadoop

Sau khi các dịch vụ hoạt động, mở trình duyệt:

| Giao diện            | Địa chỉ               |
| -------------------- | --------------------- |
| HDFS NameNode        | http://localhost:9870 |
| YARN ResourceManager | http://localhost:8088 |

**Kết quả mong đợi:**

- HDFS NameNode hiển thị trạng thái hoạt động.
- YARN ResourceManager hiển thị giao diện quản lý tài nguyên.
- Có thể truy cập hai giao diện từ trình duyệt trên máy chủ.

## 6. Kiểm thử khả năng bảo toàn dữ liệu HDFS

Đây là bước kiểm tra quan trọng để xác nhận dữ liệu không bị mất khi container khởi động lại.

### Bước 1. Tạo thư mục thử nghiệm

```powershell
docker exec hadoop-node hdfs dfs -mkdir -p /setup-test
```

### Bước 2. Tạo file thử nghiệm

```powershell
docker exec hadoop-node hdfs dfs -touchz /setup-test/persistence-check.txt
```

Kiểm tra:

```powershell
docker exec hadoop-node hdfs dfs -ls /setup-test
```

### Bước 3. Khởi động lại container

```powershell
docker restart hadoop-node
```

Đợi Hadoop khởi động hoàn tất.

### Bước 4. Kiểm tra dịch vụ và dữ liệu

```powershell
docker exec hadoop-node jps
```

```powershell
docker exec hadoop-node hdfs dfsadmin -safemode get
```

```powershell
docker exec hadoop-node hdfs dfs -ls /setup-test
```

**Kết quả mong đợi:**

- Các dịch vụ Hadoop hoạt động trở lại.
- Safe Mode ở trạng thái OFF.
- File `persistence-check.txt` vẫn tồn tại sau khi restart.

### Bước 5. Dọn dữ liệu thử nghiệm

Sau khi kiểm tra thành công:

```powershell
docker exec hadoop-node hdfs dfs -rm -r /setup-test
```

## 7. Quản lý môi trường

Các lệnh thường dùng:

| Công việc          | Lệnh                                |
| ------------------ | ----------------------------------- |
| Khởi động Hadoop   | `docker compose up -d`              |
| Kiểm tra container | `docker ps`                         |
| Xem log Hadoop     | `docker logs --tail 60 hadoop-node` |
| Kiểm tra dịch vụ   | `docker exec hadoop-node jps`       |
| Restart container  | `docker restart hadoop-node`        |
| Dừng môi trường    | `docker compose down`               |

**Lưu ý quan trọng về dữ liệu:**

- Các volume `hadoop_data` và `hive_metastore` được sử dụng để lưu trữ dữ liệu độc lập với vòng đời container.
- `docker compose down` dừng và xóa container/network nhưng giữ lại các named volume.
- Không sử dụng `docker compose down -v` nếu muốn bảo toàn dữ liệu, vì tùy chọn `-v` sẽ xóa các named volume được Compose quản lý.
- Không tự ý format NameNode khi môi trường đã được khởi tạo.

## 8. Kết quả triển khai

Môi trường Hadoop của nhóm đã được kiểm thử với các nội dung:

- Triển khai Hadoop bằng Docker Compose.
- Khởi động thành công NameNode, DataNode, ResourceManager và NodeManager.
- Truy cập thành công giao diện HDFS và YARN.
- Kiểm tra HDFS Safe Mode.
- Khởi động lại container và xác nhận file thử nghiệm vẫn tồn tại.
- Kiểm tra cơ chế bỏ qua format khi NameNode đã được khởi tạo.

Các kết quả trên đã được xác nhận trong quá trình triển khai thử nghiệm trên máy phát triển của nhóm.

## 9. Tài liệu hướng dẫn chi tiết

README này cung cấp thông tin tổng quan và các lệnh cần thiết để sử dụng Repository.

Đối với thành viên mới chưa quen với Docker hoặc Hadoop, vui lòng tham khảo tài liệu hướng dẫn setup chi tiết do nhóm cung cấp.

Tài liệu này sẽ hướng dẫn từng bước, kèm hình ảnh minh họa và kết quả mong đợi để thành viên có thể tự thực hiện và kiểm tra môi trường.

---

**BigDataLab – Hadoop Environment Setup**

Repository phục vụ việc chuẩn hóa và bàn giao môi trường Hadoop cho các thành viên trong nhóm Big Data.

## Hadoop – Hive – PostgreSQL Infrastructure

### 1. Giới thiệu

Môi trường Hadoop được mở rộng với PostgreSQL làm hệ quản trị dữ liệu cho Hive Metastore.

Hệ thống sử dụng Docker để triển khai và quản lý môi trường, giúp các thành viên có thể sử dụng chung nền tảng khi phát triển Data Pipeline.

### 2. Thành phần

| Thành phần     | Vai trò                              |
| -------------- | ------------------------------------ |
| Hadoop 3.3.6   | Distributed Storage và xử lý dữ liệu |
| HDFS           | Lưu trữ dữ liệu phân tán             |
| Hive 3.1.3     | Truy vấn và quản lý dữ liệu          |
| PostgreSQL 15  | Lưu trữ Hive Metastore               |
| JDBC Driver    | Kết nối Hive với PostgreSQL          |
| Docker Compose | Quản lý môi trường triển khai        |

### 3. Cấu trúc thư mục

```text
BigDataLab-Hadoop-Setup/
├── config/
│   └── hive/
│       └── hive-site.xml
├── drivers/
│   └── postgresql-42.2.27.jar
├── scripts/
│   ├── postgres/
│   │   └── init-databases.sql
│   └── start-hadoop.sh
├── .gitignore
├── Dockerfile
├── docker-compose.yml
├── README.md
└── TEAM_WORKFLOW.md
```

### 4. Khởi động môi trường

Build Hadoop image:

```bash
docker compose build hadoop
```

Khởi động Hadoop:

```bash
docker compose up -d hadoop
```

Kiểm tra container:

```bash
docker ps
```

### 5. Khởi tạo Hive Metastore

Khởi tạo schema lần đầu:

```bash
docker exec hadoop-node bash -c "schematool -dbType postgres -initSchema -verbose"
```

Kiểm tra thông tin schema:

```bash
docker exec hadoop-node bash -c "schematool -dbType postgres -info"
```

### 6. Kiểm tra Hive

Tạo database thử nghiệm:

```bash
docker exec hadoop-node bash -c "hive -e 'CREATE DATABASE IF NOT EXISTS metadata_test; SHOW DATABASES;'"
```

### 7. Kiểm tra kết nối

Hive Metastore sử dụng PostgreSQL làm backend lưu trữ metadata.

Thông tin kết nối được cấu hình trong:

```text
config/hive/hive-site.xml
```

Các thành viên cần đảm bảo PostgreSQL container đang hoạt động và Hadoop container có thể truy cập PostgreSQL thông qua Docker network.

### 8. Lưu ý

- Không khởi tạo lại Hive Metastore schema nếu schema đã tồn tại.
- Không xóa Docker volumes khi chưa sao lưu dữ liệu.
- JDBC Driver phải được đặt đúng vị trí trong thư mục `drivers/`.
- Các thông tin đăng nhập PostgreSQL được chia sẻ qua kênh nội bộ của nhóm, không lưu mật khẩu trực tiếp trong tài liệu công khai.
