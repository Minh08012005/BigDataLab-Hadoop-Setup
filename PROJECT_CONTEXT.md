# PROJECT CONTEXT – BIGDATALAB CITI BIKE

## 1. Project Overview

Dự án BigDataLab xây dựng một hệ thống Big Data Pipeline sử dụng bộ dữ liệu **Citi Bike Trip Data 2024**.

Mục tiêu:

- Thu thập và lưu trữ dữ liệu.
- Xử lý và phân tích dữ liệu lớn.
- Điều phối các công đoạn thành một pipeline thống nhất.
- Xây dựng môi trường có thể triển khai lại trên máy của các thành viên.

Ngôn ngữ lập trình chính: Python, SQL và các script cần thiết.

Môi trường triển khai: Docker và Docker Compose.

## 2. System Architecture

### 2.1. Công nghệ và vai trò

| Thành phần           | Vai trò                                    |
| -------------------- | ------------------------------------------ |
| Docker               | Đóng gói và chạy môi trường                |
| Hadoop 3.3.6         | Nền tảng Big Data                          |
| HDFS                 | Lưu trữ dữ liệu phân tán                   |
| YARN                 | Quản lý tài nguyên và thực thi job         |
| PostgreSQL           | Cơ sở dữ liệu quan hệ và lưu metadata      |
| Sqoop 1.4.7          | Import/export dữ liệu giữa RDBMS và Hadoop |
| Flume 1.11.0         | Thu thập log/event vào Hadoop              |
| Hive 3.1.3           | Truy vấn và phân tích dữ liệu              |
| Pig 0.17.0           | Làm sạch và biến đổi dữ liệu               |
| Apache Airflow 3.1.3 | Điều phối workflow thay cho Oozie          |

### 2.2. Pipeline tổng thể

```text
          CITIBIKE CSV
                |
                v
           POSTGRESQL
          (Source Data)
                |
                | Sqoop Import
                v
              HDFS
             (/raw)
                |
                v
          APACHE PIG
       (Clean / Transform)
                |
                v
              HDFS
          (/processed)
                |
                v
              HIVE
       (Query / Analytics)
                |
                v
       ANALYTICAL RESULTS
                |
                v
            REPORTING


    FLUME ---------> HDFS
    (Log/Event ingestion)


    APACHE AIRFLOW
    (Workflow Orchestration)
           |
           +---- Sqoop
           +---- Pig
           +---- Hive
           +---- Hadoop tasks
```

**Vai trò kết nối:**

- PostgreSQL lưu dữ liệu quan hệ đầu vào.
- Sqoop chuyển dữ liệu từ PostgreSQL sang HDFS.
- HDFS là tầng lưu trữ dữ liệu.
- Pig xử lý và biến đổi dữ liệu.
- Hive thực hiện truy vấn phân tích.
- Flume đảm nhiệm một luồng thu thập log/event riêng.
- Airflow quản lý thứ tự thực hiện và phụ thuộc giữa các công đoạn.
- YARN quản lý tài nguyên thực thi các job Hadoop.

Đây là kiến trúc mục tiêu. Không mặc định toàn bộ pipeline đã được triển khai hoặc kiểm thử end-to-end.

HBase chưa được xác nhận là thành phần bắt buộc trong kiến trúc hiện tại. Không tự ý bổ sung HBase nếu chưa có quyết định của nhóm.

## 3. Current Infrastructure

### 3.1. Hadoop Environment

Hadoop được triển khai bằng Docker Compose.

- Hadoop version: 3.3.6.
- Container: `hadoop-node`.
- HDFS NameNode UI: http://localhost:9870
- YARN ResourceManager UI: http://localhost:8088

Hadoop image gốc:

```text
minh119962/bigdatalab-hadoop:3.3.6
```

Dockerfile của repository mở rộng image này bằng PostgreSQL JDBC Driver để Hive kết nối PostgreSQL.

Các thành phần Hadoop, Hive, Pig, Sqoop và Flume được tích hợp trong image theo cấu hình của nhóm.

Hadoop hiện được triển khai theo mô hình một container, không phải cụm nhiều máy độc lập.

### 3.2. PostgreSQL và Hive Metastore

PostgreSQL có hai vai trò cần phân biệt:

1. Database lưu dữ liệu nguồn Citi Bike.
2. Database lưu metadata cho Hive Metastore.

Hive được cấu hình trong:

```text
config/hive/hive-site.xml
```

JDBC Driver:

```text
drivers/postgresql-42.2.27.jar
```

Cấu hình hiện tại khai báo Hive Metastore sử dụng database `hive_metastore`.

**Lưu ý:** Repository hiện có nhiều cấu hình PostgreSQL với tên database và tài khoản khác nhau. Airflow Compose cũng khai báo một PostgreSQL service riêng cho metadata của Airflow. Không mặc định PostgreSQL của Airflow chính là PostgreSQL của Hive. Khi thay đổi kết nối phải kiểm tra Compose, database, tài khoản và Docker Network tương ứng.

### 3.3. Airflow Environment

Airflow được triển khai riêng trong thư mục:

```text
airflow/
```

Thông tin chính:

- Apache Airflow 3.1.3.
- Executor: CeleryExecutor.
- PostgreSQL: Metadata Database của Airflow.
- Redis 7.2: Celery Message Broker.
- API Server: cổng 8080.

Các thành phần chính:

- API Server
- Scheduler
- DAG Processor
- Worker
- Triggerer

Airflow Web UI:

```text
http://localhost:8080
```

Airflow kết nối với Hadoop thông qua Docker Network dùng chung `bigdata-net` và SSH.

DAG tích hợp kiểm tra kết nối:

```text
airflow/dags/citibike_hadoop_integration.py
```

DAG này kiểm tra SSH và khả năng truy cập Hadoop/HDFS. Đây là bước kiểm thử tích hợp cơ bản, chưa phải pipeline Citi Bike end-to-end.

## 4. Repository Structure

```text
BigDataLab-Hadoop-Setup/
│
├── airflow/
│   ├── dags/
│   │   ├── citibike_hadoop_integration.py
│   │   └── test_airflow.py
│   ├── docker-compose.yaml
│   ├── docker-compose.override.yaml
│   └── .env.example
│
├── config/
│   └── hive/
│       └── hive-site.xml
│
├── drivers/
│   └── postgresql-42.2.27.jar
│
├── scripts/
│   ├── postgres/
│   │   └── init-databases.sql
│   └── start-hadoop.sh
│
├── Dockerfile
├── docker-compose.yml
├── .gitignore
├── README.md
├── PROJECT_CONTEXT.md
└── TEAM_WORKFLOW.md
```

Các file quan trọng:

| File                                   | Chức năng                                                           |
| -------------------------------------- | ------------------------------------------------------------------- |
| `docker-compose.yml`                   | Triển khai Hadoop                                                   |
| `Dockerfile`                           | Mở rộng Hadoop image, bổ sung JDBC Driver                           |
| `scripts/start-hadoop.sh`              | Khởi động Hadoop và bảo vệ NameNode khỏi format lại không cần thiết |
| `config/hive/hive-site.xml`            | Cấu hình Hive Metastore                                             |
| `airflow/docker-compose.yaml`          | Triển khai Airflow                                                  |
| `airflow/docker-compose.override.yaml` | Kết nối Airflow với Docker Network của Hadoop                       |
| `airflow/dags/`                        | Chứa các DAG                                                        |
| `.gitignore`                           | Loại trừ file local, secrets, logs và file sinh tự động             |

Các file `.env`, SSH private key, logs và cấu hình sinh tự động không được đưa lên Git. Thành viên cần tạo cấu hình local theo file mẫu và hướng dẫn setup.

## 5. Implementation Status

| Thành phần                | Trạng thái                       |
| ------------------------- | -------------------------------- |
| Hadoop Docker Environment | Đã triển khai và kiểm thử cơ bản |
| HDFS / YARN               | Đã kiểm thử                      |
| HDFS Persistent Storage   | Đã kiểm thử                      |
| PostgreSQL JDBC Driver    | Đã tích hợp vào Hadoop image     |
| Hive Metastore            | Đã thực hiện kiểm thử cơ bản     |
| Hive Table / Query        | Đã kiểm thử                      |
| Airflow Environment       | Đã triển khai, truy cập Web UI   |
| Airflow - Hadoop SSH      | Có DAG kiểm thử tích hợp         |
| Sqoop Import thực tế      | Cần kiểm thử trong pipeline      |
| Flume Ingestion           | Cần triển khai và kiểm thử       |
| Pig Processing            | Cần triển khai và kiểm thử       |
| Pipeline End-to-End       | Chưa nghiệm thu                  |

Trạng thái phải được cập nhật khi có kết quả kiểm thử mới. Không đánh dấu hoàn thành chỉ vì đã tạo file cấu hình hoặc tải Docker image.

## 6. Development Rules and AI Usage

AI được sử dụng để hỗ trợ thành viên:

- Nghiên cứu công nghệ.
- Thiết kế và viết code.
- Giải thích cấu hình.
- Phân tích và sửa lỗi.
- Kiểm thử và viết tài liệu.

### Nguyên tắc khi sử dụng AI

1. Đọc `PROJECT_CONTEXT.md` trước khi thực hiện nhiệm vụ.
2. Đọc thêm các file liên quan trực tiếp đến nhiệm vụ.
3. Tận dụng cấu hình và thành phần đã có, tránh cài đặt trùng lặp.
4. Không tự ý thay đổi kiến trúc chung hoặc phiên bản công nghệ.
5. Phân biệt lệnh chạy trên Windows PowerShell và lệnh chạy trong container.
6. Giải thích mục đích của các thay đổi và lệnh quan trọng.
7. Đưa ra cách kiểm thử và kết quả mong đợi.
8. Không tự nhận một chức năng đã chạy thành công khi chưa có bằng chứng.
9. Không xóa Docker volume, format HDFS hoặc thay đổi dữ liệu quan trọng khi chưa đánh giá rủi ro.
10. Không đưa mật khẩu, token hoặc SSH private key vào prompt.

### Prompt mẫu cho thành viên

```text
Tôi đang tham gia dự án BigDataLab - Citi Bike.

Đây là file PROJECT_CONTEXT.md của dự án.
Hãy đọc và hiểu kiến trúc trước khi hỗ trợ tôi.

Nhiệm vụ được giao:
[Mô tả nhiệm vụ]

Yêu cầu:

1. Phân tích vị trí của nhiệm vụ trong pipeline.
2. Kiểm tra các công nghệ và cấu hình hiện có.
3. Đề xuất cách triển khai phù hợp với kiến trúc chung.
4. Chỉ rõ file cần tạo hoặc chỉnh sửa.
5. Hướng dẫn thực hiện từng bước.
6. Giải thích các lệnh và cấu hình quan trọng.
7. Đưa ra cách kiểm thử và kết quả mong đợi.
8. Không tự ý thay đổi các thành phần chung.
9. Nếu thiếu thông tin, hãy hỏi hoặc hướng dẫn kiểm tra trước.

Mục tiêu là tạo ra sản phẩm có thể chạy,
kiểm thử và bàn giao cho các thành viên khác.
```

## 7. Documentation and Collaboration

Các tài liệu có vai trò riêng:

- `README.md`: Hướng dẫn cài đặt và sử dụng môi trường.
- `PROJECT_CONTEXT.md`: Cung cấp kiến trúc và bối cảnh kỹ thuật cho AI và thành viên.
- `TEAM_WORKFLOW.md`: Quy định phân công, phát triển, review và tích hợp code.

Nguyên tắc chung:

- Phát triển trên branch riêng.
- Kiểm thử trước khi bàn giao.
- Commit và push code lên GitHub.
- Tạo Pull Request khi hoàn thành nhiệm vụ.
- Review thay đổi trước khi merge vào `main`.
- Cập nhật tài liệu khi kiến trúc hoặc cấu hình thay đổi.

**Mục tiêu cuối cùng: Xây dựng một Big Data Pipeline có thể tái tạo, kiểm thử, tích hợp và vận hành trên môi trường thống nhất của nhóm.**
