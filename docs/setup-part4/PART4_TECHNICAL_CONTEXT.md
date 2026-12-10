# PART 4 – TECHNICAL CONTEXT & HANDOVER NOTES

**Dự án:** BigDataLab – Citi Bike  
**Người thực hiện Part 4:** Trương Quốc Anh  
**Hỗ trợ môi trường/review:** Minh  
**Nhóm trưởng/review:** Trường  
**Repository:** `Minh08012005/BigDataLab-Hadoop-Setup`

> Tài liệu này tóm tắt bối cảnh kỹ thuật để AI và Quốc Anh bắt đầu Part 4. Đây không phải bản thay thế source code hoặc tài liệu gốc. Trước mỗi lần chạy, phải kiểm tra branch, file thực tế, cấu hình và dữ liệu trên máy đang dùng. Các trạng thái bên dưới phản ánh những gì đã được ghi nhận trong tài liệu/kết quả bàn giao; không tự suy rộng thành kiểm thử end-to-end.

## 1. Mục tiêu dự án và kiến trúc tổng thể

Dự án xây dựng Big Data pipeline cho Citi Bike Trip Data 2024 bằng Docker/Docker Compose và các công cụ Hadoop ecosystem.

| Thành phần | Vai trò |
|---|---|
| PostgreSQL | Lưu dữ liệu quan hệ nguồn Citi Bike và database Hive Metastore riêng |
| Sqoop 1.4.7 | Import dữ liệu từ PostgreSQL sang HDFS |
| HDFS / Hadoop 3.3.6 | Lưu trữ dữ liệu raw và processed; YARN thực thi job |
| Pig 0.17.0 | Làm sạch/biến đổi dữ liệu |
| Hive 3.1.3 | Tạo bảng, làm sạch, truy vấn và phân tích |
| Flume 1.11.0 | Thu thập log/event theo một luồng riêng |
| Airflow 3.1.3 | Điều phối task, dependency, lịch chạy và theo dõi thực thi |
| Docker Compose | Khởi chạy và quản lý các service/container |

Luồng dữ liệu chuyến đi chính:

```text
Citi Bike CSV → PostgreSQL → Sqoop → HDFS raw
                                      ├──→ Pig cleaning → HDFS pig_cleaned
                                      └──→ Hive cleaning → HDFS hive_cleaned
                                                               ↓
                                                      5 Hive analysis scripts
```

Flume thu thập log/event vào HDFS theo luồng độc lập. Không xem Flume là nguồn dữ liệu trip CSV và không nối nó thành dependency bắt buộc của pipeline phân tích nếu chưa có yêu cầu.

Airflow là lớp điều phối, không thay thế Hadoop, HDFS, Pig hoặc Hive. DAG cần gọi các công đoạn hiện có và thể hiện rõ dependency, trạng thái, log và kiểm tra đầu ra.

## 2. Part 1 – Dữ liệu nguồn và HDFS

- Bộ dữ liệu gốc gồm 5 CSV của tháng 01 và tháng 02/2024:
  - `202401-citibike-tripdata_1.csv`
  - `202401-citibike-tripdata_2.csv`
  - `202402-citibike-tripdata_1.csv`
  - `202402-citibike-tripdata_2.csv`
  - `202402-citibike-tripdata_3.csv`
- Dữ liệu CSV nguồn được lưu trên HDFS tại `/raw/citibike/source_csv/`.
- Hadoop container chính: `hadoop-node`.
- Hadoop version: `3.3.6`.
- HDFS NameNode UI: `http://localhost:9870`.
- YARN ResourceManager UI: `http://localhost:8088`.
- Môi trường Hadoop chạy bằng Docker; HDFS trên mỗi máy cá nhân là môi trường riêng, không tự đồng bộ dữ liệu qua Git.

## 3. Part 2 – PostgreSQL, Sqoop và Flume

### 3.1. PostgreSQL → Sqoop → HDFS

Bảng PostgreSQL nguồn:

```text
Database: citibike
Table: public.citibike_trips_lab
Username trong lab: student
```

Bảng có 13 trường, được khai báo `text` để giữ dữ liệu raw. Việc parse timestamp và chuyển kiểu tọa độ thuộc xử lý Part 3; không thay đổi schema raw chỉ để tránh CAST ở Part 3.

13 trường theo thứ tự:

```text
ride_id, rideable_type, started_at, ended_at,
start_station_name, start_station_id,
end_station_name, end_station_id,
start_lat, start_lng, end_lat, end_lng, member_casual
```

- Sqoop version: `1.4.7`.
- Script import: `scripts/sqoop-import-citibike.ps1` (xác minh file có trong branch hiện tại trước khi dùng).
- Mỗi lần import tạo thư mục timestamp, dạng `/raw/citibike/sqoop/lan_<timestamp>/`.
- File dữ liệu thường là `part-m-00000`, định dạng TSV, tab-delimited, không có header.
- Số bản ghi import đã được kiểm chứng: **4,009,586**.

**Đường dẫn cần đặc biệt chú ý:**

- Bản ghi lịch sử trong `Phan3.md` dùng `/raw/citibike/sqoop/lan_20261209_175245`.
- Cấu hình trên máy Minh được chốt sau review Part 3 là `/raw/citibike/sqoop/lan_20261209_095849`, quản lý qua `config/part3_paths.properties` với key `INPUT_HDFS_PATH`.
- Đây không phải đường dẫn chung cho mọi máy. Timestamp thay đổi theo lần import và HDFS không được chia sẻ giữa máy thành viên.
- Trước mỗi lần chạy phải đọc cấu hình hiện tại, kiểm tra HDFS thực tế và xác nhận có `part-m-00000` (và `_SUCCESS` nếu job tạo ra marker đó).

**Lưu ý về tính nhất quán source:** trong snapshot script đi kèm bộ tài liệu khi tạo handover, `citibike_clean.hql` và `citibike_clean.pig` vẫn hiển thị đường dẫn timestamp cũ được hardcode. Trong quá trình review, Minh đã kiểm tra các script/config và thống nhất dùng đường dẫn cấu hình hiện tại. Vì vậy, AI phải kiểm tra file trên branch mới nhất; không mặc định snapshot cũ hoặc file trong tài liệu đã đồng bộ với source mới nhất. Nếu script chưa nhận tham số động, đề xuất sửa nhỏ để truyền `INPUT_HDFS_PATH`, rồi kiểm tra lại trước khi chạy.

### 3.2. Flume → HDFS

- Flume version: `1.11.0`.
- Dùng để kiểm thử luồng log/event riêng, đầu ra tại `/raw/citibike/logs/`.
- Luồng này không phải nguồn dữ liệu trip và không phải dependency mặc định của Hive/Pig cleaning.
- Part 4 có thể mô tả Flume trong sơ đồ kiến trúc/đánh giá hệ thống; chỉ tạo task Flume nếu yêu cầu và điều kiện thực nghiệm thực tế hỗ trợ.

## 4. Part 3 – Pig, Hive và kết quả đã xác nhận

### 4.1. Công cụ, script và bảng

- Pig `0.17.0`; Hive `3.1.3`; Hadoop `3.3.6`.
- Hive cleaning script: `scripts/hive/citibike_clean.hql`.
- Pig cleaning script: `scripts/pig/citibike_clean.pig`.
- Hive tables:
  - `citibike.citibike_trips_raw`
  - `citibike.citibike_trips_cleaned`
- Output HDFS:
  - `/processed/citibike/hive_cleaned`
  - `/processed/citibike/pig_cleaned`

Các điều kiện làm sạch đã mô tả: `ride_id` và `rideable_type` không rỗng; timestamp parse hợp lệ; `ended_at > started_at`; `member_casual` thuộc `member` hoặc `casual`; bốn tọa độ chuyển đổi được và nằm trong giới hạn latitude/longitude hợp lệ. Tên/mã trạm không được dùng làm điều kiện bắt buộc trong logic hiện tại.

### 4.2. Kết quả thực nghiệm baseline

| Chỉ tiêu | Kết quả |
|---|---:|
| Đầu vào Sqoop | 4,009,586 |
| Sau Hive cleaning | 3,998,010 |
| Sau Pig cleaning | 3,998,010 |
| Bản ghi bị loại | 11,576 |

Minh đã trực tiếp chạy kiểm chứng cả 5 file phân tích Hive và xác nhận kết quả khớp với số liệu trong `Phan3.md`. Hai mục 11.6 (kiểm tra chất lượng dữ liệu) và 11.7 (đối chiếu Hive/Pig) cũng đã được Minh xác nhận OK. Đối chiếu được xác nhận trong phạm vi kiểm tra đã thực hiện; không tự tuyên bố so sánh toàn bộ từng dòng nếu không có bằng chứng.

Phạm vi thời gian trong dữ liệu sạch: **61 ngày, từ 31/12/2023 đến 29/02/2024**. Tháng 12/2023 chỉ có ngày 31/12; không tự loại ngày này. Khi báo cáo cần giải thích đây là phạm vi dữ liệu thực tế, không phải tháng 12 đầy đủ.

Một số số liệu phân tích baseline:

- Theo tháng: 12/2023 = 365; 01/2024 = 1,881,827; 02/2024 = 2,115,818 chuyến.
- Theo loại xe: `electric_bike` = 2,571,945 (64.33%); `classic_bike` = 1,426,065 (35.67%).
- Theo nhóm người dùng: `member` = 3,539,896 (88.54%); `casual` = 458,114 (11.46%).
- Chất lượng: 3,998,010 bản ghi; 3,998,010 `ride_id` phân biệt trong kết quả kiểm chứng; 0 bản ghi trùng dư theo kiểm tra đã báo cáo.

Đây là baseline để đối chiếu. Nếu workflow chạy với input khác, ghi lại input/run ID và số liệu mới; không sửa baseline lịch sử để ép khớp.

### 4.3. Năm script phân tích Hive

Thư mục: `scripts/hive/analysis/`

| Hướng | Script | Nội dung |
|---|---|---|
| 1 | `01_time_analysis.hql` | Số chuyến theo tháng, ngày, giờ |
| 2 | `02_bike_type_analysis.hql` | Số chuyến và tỷ lệ theo loại xe |
| 3 | `03_user_type_analysis.hql` | So sánh Member và Casual |
| 4 | `04_station_analysis.hql` | Top trạm bắt đầu và kết thúc |
| 5 | `05_station_pairs_analysis.hql` | Các cặp trạm đi–đến phổ biến |

Các script này chạy trên dữ liệu Hive cleaned; trong DAG, chúng phải phụ thuộc vào thành công của Hive cleaning.

## 5. Airflow environment – trạng thái bàn giao

### 5.1. Cấu hình tổng quan

- Apache Airflow `3.1.3`.
- Executor: `CeleryExecutor`.
- PostgreSQL `16`: Airflow Metadata Database.
- Redis `7.2`: Celery message broker.
- Docker Compose.
- Airflow API Server/UI: `http://localhost:8080`.
- Các service Airflow: API Server, Scheduler, DAG Processor, Worker, Triggerer; ngoài ra có PostgreSQL và Redis.
- Các file cấu hình chính:
  - `airflow/docker-compose.yaml`
  - `airflow/docker-compose.override.yaml`
  - `airflow/.env.example`
  - `.env` là file local, không commit.

Minh đã thực nghiệm khởi chạy môi trường và truy cập Airflow UI thành công. Ảnh `docker compose ps -a` đã cho thấy các service Airflow chính ở trạng thái Up/healthy; `airflow-init` kết thúc `Exited (0)` là hành vi bình thường của service khởi tạo một lần.

### 5.2. Fernet key và secrets

- `AIRFLOW_FERNET_KEY` là key mã hóa dữ liệu nhạy cảm Airflow.
- Mỗi môi trường cá nhân có thể tạo key riêng; không yêu cầu các thành viên dùng chung key.
- Không đưa key thật, mật khẩu, token hoặc private key vào prompt, code, log, ảnh công khai hay Git.
- `.env` không commit; dùng `.env.example` làm mẫu.

### 5.3. Kết nối Airflow – Hadoop qua SSH

- Airflow và Hadoop kết nối qua Docker network dùng chung `bigdata-net`.
- SSH Connection ID đã ghi nhận: `hadoop_ssh`.
- Host: `hadoop-node`; login: `airflow-runner`; port: `22`.
- SSH key path trong Airflow Worker: `/opt/airflow/config/ssh/airflow_hadoop_key`.
- SSH public key đi kèm tên `airflow_hadoop_key.pub`.
- SSH Provider đã được kiểm tra import thành công trong Worker.

Các thông tin connection/key phải được xác minh lại trên máy Quốc Anh; không sao chép private key của Minh. Việc Connection tồn tại, key có mặt và provider import được **chưa tự chứng minh** SSH handshake hay lệnh HDFS đã chạy thành công.

### 5.4. DAG hiện có

File: `airflow/dags/citibike_hadoop_integration.py`

DAG ID: `citibike_hadoop_integration`.

Nội dung đã ghi nhận:

1. `check_ssh_connection`: `SSHOperator`, connection `hadoop_ssh`, chạy `whoami && hostname`.
2. `check_hdfs`: `SSHOperator`, thiết lập Java/Hadoop environment rồi chạy `java -version` và `hdfs dfs -ls /`.
3. Dependency: `check_ssh_connection >> check_hdfs`.
4. `schedule=None`, `catchup=False`.

Đây là DAG smoke test SSH/Hadoop, **không phải** DAG Citi Bike end-to-end. Giữ lại để kiểm tra kết nối; không ghi đè hoặc xóa khi chưa có lý do.

Tài liệu `SETUP-part4.md` ghi nhận DAG được Airflow nhận diện, connection `hadoop_ssh` tồn tại, key có trong Worker và SSH Provider import được. Tài liệu cũng nêu rằng chưa có minh chứng DAG tích hợp chạy thành công đầu-cuối. Do đó cần phân biệt rõ các trạng thái: cấu hình đã có, DAG đã được nhận diện, SSH handshake đã kiểm thử, HDFS command đã chạy, và pipeline Citi Bike end-to-end đã chạy.

## 6. Báo cáo Part 4 – các mục cần hoàn thiện

Bám theo đề cương báo cáo hiện được bàn giao:

### 5.2. Thiết kế workflow

- **5.2.1. Sơ đồ workflow:** mô tả các action/task và dependency.
- **5.2.2. Trình tự thực hiện:** thứ tự task, phụ thuộc, điều kiện thực hiện và xử lý lỗi.

### 5.3. Cấu hình Apache Airflow

Trình bày cấu trúc thư mục Airflow, DAG Python, file cấu hình, khai báo task/dependency và tham số kết nối tới Big Data.

### 5.4. Triển khai và chạy workflow

Khởi động thành phần Airflow, đưa DAG vào hệ thống, kích hoạt workflow, theo dõi trạng thái task và kiểm tra kết quả.

### 5.5. Kết quả thực thi

Minh chứng gồm giao diện Airflow, sơ đồ DAG, DAG Run/task status, log và kết quả dữ liệu sau xử lý.

### 5.6. Đánh giá toàn bộ hệ thống

Đánh giá HDFS, Sqoop, Flume, Hive, Pig và Apache Airflow theo đúng kết quả thực hiện. Phân biệt: đã triển khai, đã kiểm thử riêng, đã tích hợp trong DAG, đã chạy end-to-end.

## 7. Các điểm kỹ thuật cần xác minh trước khi thiết kế DAG

1. **Điểm bắt đầu:** DAG bắt đầu từ HDFS raw đã import hay bao gồm cả Sqoop từ PostgreSQL? Không tự tuyên bố tự động hóa Sqoop nếu DAG không gọi Sqoop.
2. **Input path:** đọc `INPUT_HDFS_PATH` từ cấu hình hiện tại và kiểm tra tồn tại trên HDFS. Không hardcode timestamp máy Minh.
3. **Script parameterization:** kiểm tra HQL/Pig script hiện tại có nhận `INPUT_HDFS_PATH` qua Hive variable/Pig parameter hay còn hardcode. Sửa tối thiểu nếu cần và kiểm thử độc lập trước.
4. **Script deployment:** xác minh script có sẵn trong container Hadoop bằng volume mount hay phải copy/deploy; không giả định file Windows tự xuất hiện trong container.
5. **SSH execution:** xác minh SSH connection, key, user, quyền, hostname, port và command environment.
6. **Sqoop task (nếu có):** kiểm tra PostgreSQL nguồn, network, JDBC driver, credentials, output theo timestamp, `part-m-00000` và marker hoàn thành.
7. **Hive/Pig dependency:** cả hai script làm sạch đọc raw. Có thể chạy thành hai nhánh độc lập nếu tài nguyên và script thực tế cho phép. Không mặc định thứ tự trước/sau.
8. **Hive analytics:** năm script phân tích phải chạy sau Hive cleaning.
9. **Rerun safety:** Hive dùng `INSERT OVERWRITE`; Pig dùng `STORE` và có thể lỗi nếu output đã tồn tại. Thiết kế cách xử lý output cũ an toàn, không xóa dữ liệu khi chưa xác nhận.
10. **Validation:** kiểm tra input, output, `_SUCCESS` khi phù hợp, số bản ghi và các kết quả chính. Không truyền dữ liệu lớn qua XCom.
11. **Execution mode:** cân nhắc chạy thủ công (`schedule=None`, `catchup=False`) nếu phù hợp với yêu cầu; không tự bật lịch định kỳ.
12. **Không giả định Docker control:** Airflow không thể chạy `docker exec` trên Docker host trừ khi có cơ chế/socket được cấu hình và được chấp thuận. Ưu tiên cơ chế SSH hiện có nếu phù hợp.

## 8. An toàn repository và dữ liệu

- Kiểm tra branch và `git status` trước khi sửa.
- Không tự ý commit/push/merge hoặc đổi branch.
- Không chạy `docker compose down -v`; không xóa named volumes.
- Không format NameNode, không xóa `/raw/citibike/...`.
- Không xóa output processed trước khi xác minh tác động và được đồng ý.
- Không đổi phiên bản Hadoop/Hive/Pig/Sqoop/Flume/Airflow hoặc sửa cấu hình Docker/Hive Metastore chung nếu chưa giải thích và xin xác nhận.
- Không commit `.env`, credentials, Fernet key, SSH private key.
- Không sửa số liệu Part 3 đã được xác nhận để làm đẹp kết quả.

## 9. Tài liệu nên đọc trong repository

Tìm các file thực tế trên branch hiện tại; tên/vị trí có thể thay đổi theo branch:

- `README.md`
- `PROJECT_CONTEXT.md`
- `TEAM_WORKFLOW.md`
- `Phan1.md`, `Phan2.md`, `Phan3.md`
- `REVIEW_PART3.md`
- `SETUP.md`, `SETUP-part4.md`
- `airflow/docker-compose.yaml`
- `airflow/docker-compose.override.yaml`
- `airflow/dags/citibike_hadoop_integration.py`
- `airflow/dags/test_airflow.py`
- `scripts/hive/citibike_clean.hql`
- `scripts/pig/citibike_clean.pig`
- `scripts/hive/analysis/01_time_analysis.hql` đến `05_station_pairs_analysis.hql`
- `config/part3_paths.properties`
- script Sqoop import và các file cấu hình có liên quan.

Nếu một file không có trong branch, ghi nhận và tìm đúng vị trí; không giả định nó tồn tại. Đặc biệt, chỉ đọc `HANDOVER_PART3.md` nếu repository thực sự có file này.

---

**Nguyên tắc kết luận:** Chỉ báo cáo những gì đã được chạy và có bằng chứng. Cấu hình tồn tại không đồng nghĩa kết nối thành công; DAG được nhận diện không đồng nghĩa task chạy thành công; các task chạy riêng lẻ không đồng nghĩa pipeline end-to-end đã được nghiệm thu.
