# BigDataLab Hadoop Setup

Repository cung cấp cấu hình Docker Compose để triển khai môi trường Hadoop 3.3.6 phục vụ dự án Big Data của nhóm.

## 1. Mục tiêu

Giúp các thành viên sử dụng chung một môi trường Hadoop đã được chuẩn bị sẵn, hạn chế việc cài đặt và cấu hình thủ công trên từng máy.

## 2. Công nghệ sử dụng

- Docker Desktop
- Docker Compose
- Apache Hadoop 3.3.6
- HDFS – Distributed Storage
- YARN – Resource Management
- Apache Sqoop 1.4.7

## 3. Yêu cầu trước khi bắt đầu

- Windows 10/11.
- Docker Desktop đã cài đặt và đang chạy.
- Git đã được cài đặt.
- Có kết nối Internet để tải Docker Image.

## 4. Triển khai môi trường

### Bước 1: Clone repository

Mở terminal và chạy:

```bash
git clone https://github.com/Minh08012005/BigDataLab-Hadoop-Setup.git
```

Di chuyển vào thư mục:

```bash
cd BigDataLab-Hadoop-Setup
```

### Bước 2: Khởi động Hadoop

Chạy lệnh:

```bash
docker compose up -d
```

Docker sẽ tải image nếu máy chưa có và tạo container theo cấu hình.

### Bước 3: Kiểm tra container

```bash
docker ps
```

Kết quả mong đợi: container `hadoop-node` có trạng thái `Up`.

### Bước 4: Kiểm tra Hadoop Services

```bash
docker exec hadoop-node jps
```

Các tiến trình mong đợi:

- NameNode
- DataNode
- ResourceManager
- NodeManager
- Jps

### Bước 5: Kiểm tra HDFS

Kiểm tra Safe Mode:

```bash
docker exec hadoop-node hdfs dfsadmin -safemode get
```

Kết quả mong đợi:

```text
Safe mode is OFF
```

Kiểm tra thư mục gốc HDFS:

```bash
docker exec hadoop-node hdfs dfs -ls /
```

### Bước 6: Truy cập giao diện Hadoop

Sau khi các dịch vụ hoạt động:

- HDFS NameNode: http://localhost:9870
- YARN ResourceManager: http://localhost:8088

## 5. Quản lý môi trường

Khởi động:

```bash
docker compose up -d
```

Dừng container:

```bash
docker compose down
```

Xem log:

```bash
docker logs --tail 80 hadoop-node
```

**Lưu ý:** Không sử dụng `docker compose down -v` nếu muốn giữ dữ liệu HDFS và Hive Metastore. Không format lại NameNode sau khi HDFS đã được khởi tạo thành công.

## 6. Kiến trúc triển khai

```text
Windows
   |
   v
Docker Desktop
   |
   v
Docker Compose
   |
   v
Hadoop Container
   |
   +-- HDFS
   |    +-- NameNode
   |    +-- DataNode
   |
   +-- YARN
   |    +-- ResourceManager
   |    +-- NodeManager
   |
   +-- Sqoop
   |
   v
Persistent Docker Volumes
```

---

_BigDataLab – Hadoop Environment Setup_
