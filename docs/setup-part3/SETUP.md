# HƯỚNG DẪN SETUP MÔI TRƯỜNG – PHẦN 3

**Dự án:** BigDataLab – Citi Bike  
**Người phụ trách môi trường:** Minh  
**Thành viên thực hiện:** Nguyễn Mạnh Thế  
**Phạm vi:** Data Processing  
**Công nghệ:** Apache Hive và Apache Pig

---

## 1. Mục đích

Tài liệu hướng dẫn chuẩn bị và kiểm thử môi trường
phục vụ Phần 3 – Xử lý dữ liệu trong dự án
BigDataLab Citi Bike.

Các mục tiêu chính:

- Kiểm tra Apache Hive và Apache Pig.
- Kiểm tra PostgreSQL Hive Metastore.
- Kiểm thử khả năng truy vấn dữ liệu bằng Hive.
- Kiểm thử khả năng xử lý dữ liệu bằng Pig.
- Kiểm tra khả năng đọc và ghi dữ liệu trên HDFS.
- Chuẩn bị môi trường tiếp nhận dữ liệu từ Phần 1 và 2.

Tài liệu chỉ sử dụng dữ liệu mẫu để kiểm thử
môi trường, không thay thế bài làm chính thức
của thành viên.

## 2. Điều kiện tiên quyết

Trước khi thực hiện tài liệu này, thành viên
cần hoàn thành hướng dẫn setup môi trường chung:

- [README.md](../../README.md)

Đồng thời đọc các tài liệu:

- [PROJECT_CONTEXT.md](../../PROJECT_CONTEXT.md)
- [TEAM_WORKFLOW.md](../../TEAM_WORKFLOW.md)

Đảm bảo:

- Docker Desktop đang hoạt động.
- Container hadoop-node đang chạy.
- Hadoop, HDFS và YARN hoạt động.
- HDFS Safe Mode ở trạng thái OFF.
- Docker Network bigdata-net đã tồn tại.

**Lưu ý về minh chứng:** Các kết quả và ảnh minh họa đã có trong tài liệu là kết quả tham chiếu từ môi trường đã được kiểm thử. Thành viên tiếp nhận, đặc biệt là Thế, cần tự chạy lại các lệnh trên máy của mình và chụp ảnh kết quả thực tế để bổ sung vào báo cáo/bản bàn giao; không xem ảnh của thành viên khác là minh chứng thực nghiệm trên máy mình.

Không tự ý cài đặt lại Hive hoặc Pig vì
các công nghệ này đã được tích hợp trong
Docker Image của dự án.

## 3. Các bước setup và kiểm thử

### 3.1. Khởi động và kiểm tra Hadoop

**Mục tiêu:** Xác nhận môi trường Hadoop chung đã khởi động thành công trước khi thực hiện xử lý dữ liệu bằng Hive và Pig.

**Bước 1. Kiểm tra Docker Containers**

Tại PowerShell, chạy:

```powershell
docker ps
```

**Kết quả thực nghiệm:**

Các container Hadoop, Airflow, PostgreSQL và Redis đều đang hoạt động (`Up`). Các container có healthcheck đều báo `healthy`.

**Bước 2. Kiểm tra Hadoop Java Processes**

```powershell
docker exec hadoop-node jps
```

**Kết quả thực nghiệm:**

```text
DataNode
NodeManager
ResourceManager
NameNode
Jps
```

Bốn tiến trình chính của Hadoop đã xuất hiện.

**Bước 3. Kiểm tra HDFS Safe Mode**

```powershell
docker exec hadoop-node hdfs dfsadmin -safemode get
```

**Kết quả thực nghiệm:**

```text
Safe mode is OFF
```

**Ảnh minh chứng thực nghiệm:**

![Kết quả kiểm tra Docker Containers, Hadoop JPS và HDFS Safe Mode](./images/01-hadoop-ready.png)

**Bước 4. Kiểm tra cấu trúc thư mục HDFS**

```powershell
docker exec hadoop-node hdfs dfs -ls /
```

**Kết quả thực nghiệm:**

HDFS trả về 5 thư mục:

- `/airflow_test`
- `/airflow_webhdfs_test`
- `/setup-test`
- `/tmp`
- `/user`

Điều này chứng minh hệ thống có thể truy cập và liệt kê cấu trúc thư mục HDFS.

**Bước 5. Kiểm tra dung lượng lưu trữ HDFS**

```powershell
docker exec hadoop-node hdfs dfs -df -h /
```

**Kết quả thực nghiệm:**

| Thông số        |   Giá trị |
| --------------- | --------: |
| Tổng dung lượng | 1006.9 GB |
| Đã sử dụng      |    376 KB |
| Còn trống       |  936.5 GB |
| Tỷ lệ sử dụng   |        0% |

**Ảnh minh chứng kiểm tra HDFS:**

![Kết quả kiểm tra cấu trúc thư mục và dung lượng HDFS](./images/02-hdfs-check.png)

**Kết luận mục 3.1:**

Môi trường Hadoop đã khởi động thành công. Các tiến trình NameNode, DataNode, ResourceManager và NodeManager hoạt động. HDFS đã thoát Safe Mode, có thể truy cập cấu trúc thư mục và trả về thông tin dung lượng lưu trữ bình thường.

**Kết luận:** Hadoop đã khởi động thành công, các tiến trình HDFS và YARN hoạt động, HDFS đã thoát Safe Mode và sẵn sàng cho các bước kiểm thử tiếp theo.

### 3.2. Kiểm tra phiên bản Apache Hive

**Mục tiêu:** Xác nhận Apache Hive đã được tích hợp và có thể khởi chạy trong môi trường Hadoop.

**Bước 1. Kiểm tra phiên bản Hive**

Chạy lệnh:

```powershell
docker exec hadoop-node hive --version
```

**Kết quả thực nghiệm:**

```text
Hive 3.1.3
```

Hive trả về thông tin phiên bản 3.1.3 thành công.

**Lưu ý về cảnh báo SLF4J:**

Trong quá trình khởi chạy xuất hiện cảnh báo:

```text
SLF4J: Class path contains multiple SLF4J bindings.
```

Đây là cảnh báo liên quan đến nhiều logging bindings trong classpath. Lệnh kiểm tra phiên bản vẫn thực hiện thành công. Cần tiếp tục kiểm thử các chức năng Hive trước khi đánh giá ảnh hưởng của cảnh báo này.

**Ảnh minh chứng:**

![Kết quả kiểm tra phiên bản Apache Hive 3.1.3](./images/03-hive-version.png)

**Kết luận:** Apache Hive 3.1.3 đã được tích hợp và có thể khởi chạy lệnh kiểm tra phiên bản trong container Hadoop.

### 3.3. Chuẩn bị PostgreSQL Hive Metastore

**Mục tiêu:** Đảm bảo PostgreSQL có role `student` và database `hive_metastore` để Hive lưu trữ metadata. Đây là bước cần hoàn thành trước khi chạy `schematool` và truy vấn Hive.

**Lưu ý về hai tài khoản/database:** PostgreSQL service dùng chung với môi trường Airflow. `airflow` là user và database mặc định phục vụ Airflow; `student` và `hive_metastore` là user/database riêng phục vụ Hive Metastore. Không thay thế hoặc đổi tên database Airflow.

#### Bước 1. Kiểm tra cấu hình và khởi động PostgreSQL service

Tại thư mục gốc repository, kiểm tra cấu hình Compose trước:

```powershell
docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml config --quiet
```

Nếu lệnh không báo lỗi và trở về dấu nhắc PowerShell, cấu hình Compose hợp lệ. Sau đó khởi động riêng PostgreSQL service:

```powershell
docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml up -d postgres
```

Kiểm tra service:

```powershell
docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml ps postgres
```

Đợi PostgreSQL ở trạng thái `Up`/`healthy` trước khi tiếp tục.

#### Bước 2. Tạo role và database cho Hive Metastore

Repository có file `airflow/init-hive-metastore.sql`, được mount vào thư mục `/docker-entrypoint-initdb.d/` của PostgreSQL service.

- **Volume PostgreSQL mới, chưa từng được khởi tạo:** PostgreSQL tự chạy file SQL khi khởi tạo data directory lần đầu. Kiểm tra log:

  ```powershell
  docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml logs postgres
  ```

  Tìm tên file `10-init-hive-metastore.sql` trong log và xác nhận quá trình khởi tạo kết thúc thành công.

- **Volume PostgreSQL đã tồn tại từ trước:** PostgreSQL không chạy lại các file trong `/docker-entrypoint-initdb.d/`. Không xóa volume chỉ để chạy lại script, vì volume còn chứa dữ liệu Airflow. Hãy kiểm tra trước:

  ```powershell
  docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml exec postgres psql -U airflow -d airflow -c "SELECT rolname FROM pg_roles WHERE rolname = 'student';"
  ```

  ```powershell
  docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml exec postgres psql -U airflow -d airflow -c "SELECT datname FROM pg_database WHERE datname = 'hive_metastore';"
  ```

  Nếu truy vấn role chưa trả về `student`, tạo role:

  ```powershell
  docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml exec postgres psql -U airflow -d airflow -c "CREATE ROLE student WITH LOGIN PASSWORD 'student123';"
  ```

  Nếu role `student` đã tồn tại nhưng cần đồng bộ mật khẩu theo cấu hình dự án, chạy:

  ```powershell
  docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml exec postgres psql -U airflow -d airflow -c "ALTER ROLE student WITH LOGIN PASSWORD 'student123';"
  ```

  Nếu truy vấn database chưa trả về `hive_metastore`, tạo database:

  ```powershell
  docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml exec postgres psql -U airflow -d airflow -c "CREATE DATABASE hive_metastore OWNER student;"
  ```

  Nếu database đã tồn tại, đảm bảo owner là `student`:

  ```powershell
  docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml exec postgres psql -U airflow -d airflow -c "ALTER DATABASE hive_metastore OWNER TO student;"
  ```

Kiểm tra owner sau khi tạo/cập nhật:

```powershell
docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml exec postgres psql -U airflow -d airflow -c "SELECT datname, pg_get_userbyid(datdba) AS owner FROM pg_database WHERE datname = 'hive_metastore';"
```

**Kết quả mong đợi:** database `hive_metastore` có owner là `student`.

**Thông tin cấu hình dùng trong môi trường lab:**

| Thành phần | Giá trị |
| --- | --- |
| PostgreSQL service/container | `postgres` |
| PostgreSQL quản trị ban đầu | User `airflow`, database `airflow` |
| Hive Metastore database | `hive_metastore` |
| Hive Metastore user | `student` |
| Mật khẩu lab của `student` | `student123` |

Các mật khẩu trên là giá trị dùng chung cho môi trường thực hành của nhóm; cần thống nhất với `init-hive-metastore.sql` và `hive-site.xml`.

#### Bước 3. Kiểm tra đăng nhập PostgreSQL

Chạy:

```powershell
docker compose -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml exec postgres bash -lc "PGPASSWORD=student123 psql -h 127.0.0.1 -U student -d hive_metastore -c 'SELECT current_user, current_database();'"
```

**Kết quả mong đợi:**

```text
 current_user | current_database
--------------+------------------
 student      | hive_metastore
(1 row)
```

Kết quả này xác nhận role `student` đăng nhập được vào database `hive_metastore`.

#### Bước 4. Kiểm tra cấu hình kết nối trong Hive

Mở file `config/hive/hive-site.xml` và xác nhận các thuộc tính sau:

| Property | Giá trị cần có |
| --- | --- |
| `javax.jdo.option.ConnectionURL` | `jdbc:postgresql://postgres:5432/hive_metastore` |
| `javax.jdo.option.ConnectionDriverName` | `org.postgresql.Driver` |
| `javax.jdo.option.ConnectionUserName` | `student` |
| `javax.jdo.option.ConnectionPassword` | `student123` |

Có thể kiểm tra nhanh bằng PowerShell:

```powershell
Select-String -Path .\config\hive\hive-site.xml -Pattern 'ConnectionURL|ConnectionDriverName|ConnectionUserName|ConnectionPassword' -Context 0,1
```

Hostname `postgres` là tên service trong Docker Compose. Không thay bằng `localhost` hoặc IP container khi Hive chạy trong container `hadoop-node`.

Kiểm tra Docker DNS từ `hadoop-node`:

```powershell
docker exec hadoop-node getent hosts postgres
```

Lệnh cần trả về địa chỉ IP của PostgreSQL service. Nếu không phân giải được hostname, kiểm tra hai container có cùng Docker network mà dự án sử dụng hay không.

#### Bước 5. Khởi tạo schema Hive Metastore

Chỉ thực hiện bước này khi database `hive_metastore` vừa được tạo và chưa có schema Hive. Không chạy lại `-initSchema` trên database đã khởi tạo.

```powershell
docker exec hadoop-node schematool -dbType postgres -initSchema
```

**Kết quả mong đợi:** `schematool` hoàn thành khởi tạo schema mà không có lỗi.

Sau đó kiểm tra thông tin schema:

```powershell
docker exec hadoop-node schematool -dbType postgres -info
```

**Kết quả thực nghiệm trên môi trường đã kiểm thử:**

- Metastore URL: `jdbc:postgresql://postgres:5432/hive_metastore`
- JDBC Driver: `org.postgresql.Driver`
- Metastore User: `student`
- Metastore Schema Version: `3.1.0`
- Kết quả: `schemaTool completed`

Nếu `-info` báo schema chưa tồn tại, quay lại kiểm tra database/user và thực hiện `-initSchema` một lần. Nếu báo schema đã tồn tại, không khởi tạo lại; dùng `-info` để kiểm tra.

**Ảnh minh chứng cần chụp khi thực hiện trên máy thành viên:**

- PostgreSQL đăng nhập thành công với kết quả `student | hive_metastore`.
- Kết quả `schematool -initSchema` (chỉ ở lần khởi tạo mới) và `schematool -info`.

**Kết luận:** PostgreSQL đã có database và user dành riêng cho Hive Metastore; cấu hình JDBC trong `hive-site.xml` trỏ đến đúng service; schema Metastore được khởi tạo và kiểm tra thành công.

### 3.4. Kiểm tra Hive thực thi truy vấn Metastore

**Mục tiêu:** Xác nhận Hive có thể truy cập Hive Metastore và truy vấn danh sách database hiện có.

**Thực hiện:**

```powershell
docker exec hadoop-node hive -e "SHOW DATABASES;"
```

**Kết quả thực nghiệm:**

Hive trả về danh sách:

```text
bigdatalab_test
default
```

Thông tin thực thi:

- Truy vấn hoàn thành với trạng thái `OK`.
- Số bản ghi trả về: 2.
- Thời gian thực thi: 0.958 seconds.

**Kết luận:** Hive truy vấn thành công danh sách database từ Hive Metastore. Kết nối giữa Hive và Metastore hoạt động theo kết quả kiểm thử.

![Hive SHOW DATABASES verification](images/04-hive-show-databases.png)

### 3.5. Kiểm tra tạo bảng và thao tác dữ liệu Hive

**Mục tiêu:** Xác nhận Hive có thể tạo database, tạo bảng, ghi dữ liệu và truy vấn dữ liệu thành công.

#### Bước 1. Khởi động Hive

Tại PowerShell, chạy:

```powershell
docker exec -it hadoop-node hive
```

Sau khi xuất hiện dấu nhắc `hive>`, thực hiện các lệnh tiếp theo.

#### Bước 2. Chọn database thử nghiệm

```sql
USE bigdatalab_test;
```

**Kết quả mong đợi:**

```text
OK
```

#### Bước 3. Tạo bảng thử nghiệm

```sql
CREATE TABLE IF NOT EXISTS the_hive_io_test (
    station_id INT,
    station_name STRING
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE;
```

**Kết quả mong đợi:**

```text
OK
```

#### Bước 4. Kiểm tra bảng đã được tạo

```sql
SHOW TABLES;
```

**Kết quả mong đợi:** Danh sách bảng xuất hiện, trong đó có:

```text
the_hive_io_test
```

#### Bước 5. Thêm dữ liệu thử nghiệm

```sql
INSERT INTO TABLE the_hive_io_test
VALUES
(1, 'Station A'),
(2, 'Station B'),
(3, 'Station C');
```

**Kết quả mong đợi:**

- MapReduce Job hoàn thành.
- Có thông báo `SUCCESS`.
- Câu lệnh kết thúc với `OK`.

#### Bước 6. Truy vấn dữ liệu

```sql
SELECT * FROM the_hive_io_test;
```

**Kết quả mong đợi:**

```text
1    Station A
2    Station B
3    Station C
```

#### Kết quả thực nghiệm

![Hive table create insert select](images/04-hive-table-create-insert-select.png)

**Kết luận:** Các thao tác tạo bảng, ghi dữ liệu và truy vấn dữ liệu trên Apache Hive đã được thực hiện thành công. Hive có thể làm việc với database `bigdatalab_test` và trả về chính xác 3 bản ghi thử nghiệm.

**Lưu ý:** Đây là dữ liệu mẫu phục vụ kiểm thử môi trường, không phải dữ liệu Citi Bike chính thức của dự án.

### 3.6. Kiểm tra dữ liệu Hive được lưu trữ trên HDFS

**Mục tiêu:** Xác nhận dữ liệu được tạo thông qua Hive thực sự được lưu trữ trên HDFS và có thể đọc trực tiếp từ hệ thống tệp phân tán.

#### Bước 1. Kiểm tra thư mục lưu trữ bảng

**Thực hiện trên PowerShell:**

```powershell
docker exec hadoop-node hdfs dfs -ls /user/hive/warehouse/bigdatalab_test.db/the_hive_io_test
```

**Kết quả thực nghiệm:**

- HDFS tìm thấy 1 file dữ liệu.
- File được tạo: `000000_0`.
- Kích thước: 36 bytes.

#### Bước 2. Đọc dữ liệu trực tiếp từ HDFS

```powershell
docker exec hadoop-node hdfs dfs -cat /user/hive/warehouse/bigdatalab_test.db/the_hive_io_test/*
```

**Kết quả thực nghiệm:**

```text
1,Station A
2,Station B
3,Station C
```

#### Kết quả thực nghiệm

![Hive HDFS storage verification](images/05-hive-hdfs-storage-verification.png)

**Kết luận:** Dữ liệu được tạo và ghi thông qua Apache Hive đã được lưu trữ thành công trên HDFS. Có thể truy cập thư mục lưu trữ và đọc trực tiếp nội dung file bằng các lệnh HDFS.

Điều này xác nhận Hive và HDFS có thể phối hợp hoạt động trong môi trường Docker của dự án.

### 3.7. Kiểm tra Apache Pig

**Mục tiêu:** Xác nhận Apache Pig đã được tích hợp trong môi trường Hadoop, có thể kết nối HDFS và thực hiện các thao tác xử lý dữ liệu bằng Pig Latin.

#### Bước 1. Kiểm tra phiên bản Apache Pig

**Thực hiện trên PowerShell:**

```powershell
docker exec hadoop-node pig -version
```

**Kết quả thực nghiệm:**

```text
Apache Pig version 0.17.0 (r1797386)
compiled Jun 02 2017, 15:41:58
```

**Kết luận:** Apache Pig phiên bản 0.17.0 đã được tích hợp trong container Hadoop.

#### Bước 2. Khởi chạy Apache Pig với MapReduce

**Thực hiện:**

```powershell
docker exec -it hadoop-node pig -x mapreduce
```

**Kết quả thực nghiệm:**

- Pig khởi chạy thành công.
- Execution Type được lựa chọn: MAPREDUCE.
- Pig kết nối tới HDFS tại `hdfs://localhost:9000`.
- Xuất hiện giao diện tương tác `grunt>`.

**Lưu ý về JobHistoryServer:**

Trong quá trình thử nghiệm, Pig xuất hiện thông báo kết nối lại tới cổng 10020. Kiểm tra tiến trình Hadoop cho thấy JobHistoryServer chưa chạy.

Khởi động dịch vụ bằng lệnh:

```powershell
docker exec hadoop-node bash -c "mapred --daemon start historyserver"
```

Kiểm tra:

```powershell
docker exec hadoop-node jps
```

Kết quả xác nhận có tiến trình:

```text
JobHistoryServer
```

Sau đó Pig có thể thực thi MapReduce và nhận kết quả thành công.

#### Bước 3. Đọc dữ liệu từ HDFS bằng Pig

Tại giao diện `grunt>`, thực hiện:

```pig
data = LOAD '/user/hive/warehouse/bigdatalab_test.db/the_hive_io_test/000000_0' USING PigStorage(',') AS (station_id:int, station_name:chararray);
```

Tiếp tục hiển thị dữ liệu:

```pig
DUMP data;
```

**Kết quả thực nghiệm:**

```text
(1,Station A)
(2,Station B)
(3,Station C)
```

Thông tin thực thi:

- Successfully read 3 records.
- Successfully stored 3 records.
- FinalApplicationStatus = SUCCEEDED.
- MapReduceLauncher = Success.

**Kết luận:** Apache Pig đọc thành công 3 bản ghi từ dữ liệu được lưu trữ trên HDFS và hiển thị đúng nội dung.

Ảnh minh chứng:

![Pig đọc dữ liệu từ HDFS](images/06-pig-script-hdfs-read.png)

#### Bước 4. Thử nghiệm lọc dữ liệu bằng Pig Latin

**Mục tiêu:** Kiểm tra khả năng xử lý và lọc dữ liệu theo điều kiện.

Tại giao diện `grunt>`, thực hiện:

```pig
filtered = FILTER data BY station_id >= 2;
DUMP filtered;
```

**Kết quả thực nghiệm:**

```text
(2,Station B)
(3,Station C)
```

Thông tin thực thi:

- FinalApplicationStatus = SUCCEEDED.
- MapReduceLauncher = Success.
- Total records written = 2.

**Kết luận:** Apache Pig thực hiện thành công thao tác lọc dữ liệu theo điều kiện `station_id >= 2`. Kết quả trả về chính xác hai bản ghi thỏa mãn điều kiện.

Ảnh minh chứng:

![Pig lọc dữ liệu](images/07-pig-filter-operation.png)

#### Kết luận chung

Apache Pig phiên bản 0.17.0 đã được tích hợp và khởi chạy thành công trong container Hadoop.

Các thực nghiệm xác nhận:

- Pig có thể kết nối và đọc dữ liệu từ HDFS.
- Pig có thể sử dụng MapReduce để xử lý dữ liệu.
- Pig thực hiện thành công thao tác LOAD, DUMP và FILTER.
- Kết quả xử lý khớp với dữ liệu mẫu đã được kiểm tra bằng Hive.

Như vậy, môi trường Apache Pig đã sẵn sàng cho các bài toán xử lý dữ liệu thuộc Phần 3 của dự án.
