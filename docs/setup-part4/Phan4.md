# PHẦN 4 – ĐIỀU PHỐI PIPELINE BẰNG APACHE AIRFLOW

## 1. Mục tiêu thực nghiệm

Triển khai Apache Airflow để điều phối các công đoạn xử lý dữ liệu Citi Bike, kết nối với hệ thống Hadoop, HDFS, Sqoop, Hive và Pig đã được nhóm xây dựng.

Quá trình thực nghiệm được tiến hành theo từng giai đoạn, từ kiểm tra kết nối đến triển khai workflow xử lý dữ liệu hoàn chỉnh.

## 2. Kiểm tra môi trường Airflow

Hệ thống Airflow được triển khai bằng Docker Compose, sử dụng CeleryExecutor với các thành phần:

- Airflow API Server.
- Airflow Scheduler.
- Airflow Worker.
- Airflow DAG Processor.
- Airflow Triggerer.
- PostgreSQL metadata database.
- Redis.

Kết quả `docker ps` cho thấy các dịch vụ Airflow đang hoạt động và đạt trạng thái `healthy`. Container `hadoop-node` cũng đang chạy.

## 3. Kiểm tra kết nối Airflow với Hadoop

### 3.1. Cấu hình SSH Connection

Airflow sử dụng connection `hadoop_ssh` với các thông tin:

| Thuộc tính      | Giá trị          |
| --------------- | ---------------- |
| Connection ID   | `hadoop_ssh`     |
| Connection Type | `ssh`            |
| Host            | `hadoop-node`    |
| Port            | `22`             |
| Username        | `airflow-runner` |
| Authentication  | SSH private key  |

Connection cho phép Airflow Worker kết nối đến Hadoop container để thực thi lệnh thông qua `SSHOperator`.

### 3.2. Sự cố và cách xử lý

Trong lần kiểm tra đầu tiên, kết nối SSH gặp lỗi:

```text
ssh: connect to host hadoop-node port 22: Connection refused
```

Nguyên nhân được xác định là SSH Server đã được cài đặt nhưng chưa chạy trong container Hadoop.

Kiểm tra chương trình SSH Server:

```powershell
docker exec hadoop-node bash -lc "ps -ef | grep '[s]shd'; command -v sshd || true"
```

Kết quả cho thấy `/usr/sbin/sshd` tồn tại nhưng không có tiến trình SSH Server đang hoạt động.

Tiến hành khởi động:

```powershell
docker exec -u root hadoop-node bash -lc "mkdir -p /run/sshd && /usr/sbin/sshd && pgrep -a sshd"
```

Sau khi khởi động, SSH Server xuất hiện ở trạng thái listener.

### 3.3. Kiểm tra SSHOperator

Thực hiện kiểm tra task `check_ssh_connection` thuộc DAG `citibike_hadoop_integration`:

```powershell
docker exec airflow-airflow-worker-1 airflow tasks test citibike_hadoop_integration check_ssh_connection 2026-12-11
```

Task sử dụng `SSHOperator` để thực thi lệnh sau trên Hadoop:

```bash
whoami && hostname
```

Kết quả:

```text
Authentication (publickey) successful!
Running command: whoami && hostname
airflow-runner
hadoop-node
Task instance in success state
```

![Kết quả task SSHOperator thành công](images/03-ssh-task-success.png)

### 3.4. Nhận xét

Kết quả thực nghiệm chứng minh Airflow đã có thể kết nối đến Hadoop bằng SSH và thực thi lệnh từ xa thông qua `SSHOperator`.

Đây là cơ sở để triển khai các task kiểm tra HDFS và điều phối các công đoạn Sqoop, Hive, Pig ở các bước tiếp theo.

Lưu ý: Bước này mới kiểm chứng một task riêng lẻ bằng `airflow tasks test`, chưa chứng minh toàn bộ DAG đã chạy thành công.

### 3.5. Kiểm tra truy cập HDFS thông qua Airflow

Sau khi kiểm chứng kết nối SSH thành công, nhóm tiếp tục sử dụng task `check_hdfs` trong DAG `citibike_hadoop_integration` để xác nhận Airflow có thể truy cập hệ thống HDFS.

**Lệnh thực nghiệm:**

```powershell
docker exec airflow-airflow-worker-1 airflow tasks test citibike_hadoop_integration check_hdfs 2026-12-11
```

Task sử dụng `SSHOperator` để kết nối đến container `hadoop-node` và thực thi lệnh `hdfs dfs -ls /`.

**Kết quả:** Task hoàn thành thành công, xác nhận Airflow có khả năng yêu cầu Hadoop thực thi lệnh truy cập HDFS.

![Kiểm tra HDFS thành công thông qua Airflow](images/04-hdfs-task-success.png)

**Nhận xét:** Hai task `check_ssh_connection` và `check_hdfs` đã được kiểm chứng độc lập. Đây là cơ sở để tiếp tục tích hợp các công đoạn xử lý dữ liệu bằng Sqoop, Hive và Pig. Chưa kết luận toàn bộ DAG end-to-end đã chạy thành công.

### 3.6. Kiểm tra dữ liệu đầu vào Sqoop trên HDFS

Trước khi tích hợp công đoạn Sqoop vào workflow Airflow, nhóm kiểm tra dữ liệu đã được import từ PostgreSQL sang HDFS trong Part 2.

**Lệnh kiểm tra:**

```powershell
docker exec hadoop-node hdfs dfs -ls /raw/citibike/sqoop/lan_20261209_095849
```

**Kết quả:** Thư mục chứa hai file:

- `_SUCCESS`: dấu hiệu hoàn tất lần import trước.
- `part-m-00000`: file dữ liệu có dung lượng 783.958.799 byte.

![Dữ liệu Sqoop trên HDFS](images/05-sqoop-input-hdfs.png)

**Nhận xét:** Dữ liệu đầu vào của Part 3 hiện có trên HDFS và có thể được sử dụng để kiểm chứng các bước xử lý tiếp theo. Công đoạn Sqoop chưa được Airflow tự động điều phối trong lần kiểm tra này.

### 3.7. Kiểm tra dữ liệu PostgreSQL nguồn

Để chuẩn bị tích hợp Sqoop vào workflow Airflow, nhóm kiểm tra trạng thái PostgreSQL và số lượng bản ghi trong bảng dữ liệu nguồn.

Container `citibike-postgres` ban đầu ở trạng thái `Exited (255)` và đã được khởi động lại thành công.

**Lệnh kiểm tra:**

```powershell
docker exec citibike-postgres psql -U student -d citibike -c "SELECT COUNT(*) AS total_trips FROM public.citibike_trips_lab;"
```

**Kết quả:**

```text
total_trips
-----------
4009586
```

![Kiểm tra dữ liệu PostgreSQL nguồn](images/06-postgres-source-count.png)

**Nhận xét:** PostgreSQL chứa đầy đủ 4.009.586 bản ghi Citi Bike, khớp với kết quả Part 2. Nguồn dữ liệu đã sẵn sàng để kiểm tra kết nối và tích hợp Sqoop vào Airflow.

### 3.8. Kiểm tra công cụ Sqoop trong môi trường Hadoop

Nhóm kiểm tra khả năng sử dụng Sqoop bên trong container `hadoop-node` trước khi tích hợp vào DAG Airflow.

**Lệnh kiểm tra:**

```powershell
docker exec hadoop-node bash -lc "command -v sqoop && sqoop version"
```

**Kết quả:** Sqoop được cài đặt tại `/opt/sqoop/bin/sqoop`, phiên bản 1.4.7.

![Kiểm tra phiên bản Sqoop](images/07-sqoop-version.png)

Một số cảnh báo xuất hiện do môi trường không cài đặt HBase, HCatalog và Accumulo. Các cảnh báo này không làm lệnh kiểm tra phiên bản thất bại.

**Nhận xét:** Môi trường Hadoop đã có công cụ Sqoop. Bước tiếp theo là tích hợp lệnh import PostgreSQL → HDFS vào DAG Airflow và kiểm chứng dữ liệu đầu ra.

### 3.9. Kiểm tra kết nối Hadoop – PostgreSQL và xác thực Sqoop

Để Sqoop có thể lấy dữ liệu từ PostgreSQL khi được Airflow kích hoạt, nhóm kiểm tra kết nối mạng từ `hadoop-node` đến container `citibike-postgres` và tài khoản thực thi `airflow-runner`.

**Kiểm tra khả năng kết nối TCP:**

```powershell
docker exec hadoop-node bash -lc "getent hosts citibike-postgres; timeout 5 bash -c 'echo > /dev/tcp/citibike-postgres/5432' && echo POSTGRES_TCP_OK"
```

**Kết quả:** Tên `citibike-postgres` được phân giải và xuất hiện `POSTGRES_TCP_OK`, chứng minh kết nối TCP đến cổng PostgreSQL 5432 hoạt động.

Nhóm kiểm tra môi trường của người dùng `airflow-runner`: các chương trình Sqoop, HDFS, Java tồn tại; `JAVA_HOME=/opt/java/openjdk` và `PATH` có các thư mục công cụ cần thiết.

Script import gốc của Part 2 sử dụng tham số `-P`, yêu cầu nhập mật khẩu tương tác. Để Airflow chạy tự động, nhóm tạo file mật khẩu riêng tại `/home/airflow-runner/.sqoop-password`, do `airflow-runner` sở hữu với quyền `600`, không đưa mật khẩu vào mã DAG hoặc Git.

**Lệnh kiểm tra xác thực (thực hiện trong Bash của `hadoop-node` dưới quyền `airflow-runner`):**

```bash
sqoop list-tables \
  --connect jdbc:postgresql://citibike-postgres:5432/citibike \
  --username student \
  --password-file file:///home/airflow-runner/.sqoop-password
```

Ban đầu PostgreSQL từ chối xác thực do file mật khẩu chứa thêm ký tự xuống dòng. Sau khi bỏ ký tự xuống dòng cuối file, Sqoop liệt kê thành công các bảng, trong đó có `citibike_trips_lab`.

**Nhận xét:** Sqoop đã kết nối được tới PostgreSQL theo chế độ không tương tác. File mật khẩu hiện nằm trong filesystem của container và cần cơ chế cấp lại khi tái tạo container.

### 3.10. Bổ sung task `sqoop_import` vào DAG Airflow

Nhóm mở rộng DAG `airflow/dags/citibike_hadoop_integration.py` từ hai task kiểm tra kết nối thành ba task có quan hệ phụ thuộc:

```text
check_ssh_connection → check_hdfs → sqoop_import
```

Task mới sử dụng `SSHOperator` và connection `hadoop_ssh` để đăng nhập vào `hadoop-node` dưới tài khoản `airflow-runner`, sau đó chạy Sqoop với các tham số kế thừa Part 2:

| Tham số | Giá trị |
| --- | --- |
| JDBC URL | `jdbc:postgresql://citibike-postgres:5432/citibike` |
| Bảng nguồn | `citibike_trips_lab` |
| Tài khoản | `student` |
| Xác thực | `--password-file` |
| Mapper | `1` |
| Định dạng đầu ra | Text, phân cách TAB |
| HDFS output | `/raw/citibike/sqoop/airflow_<run_id>` |

DAG sử dụng đường dẫn đầu ra riêng cho lần chạy thay vì ghi đè thư mục Sqoop cũ. Cuối task có bước kiểm tra `_SUCCESS`, liệt kê file HDFS, đếm số dòng và in `SQOOP_IMPORT_SUCCESS` khi thành công.

**Lệnh kiểm tra cú pháp và khả năng Airflow nhận diện task:**

```powershell
docker exec airflow-airflow-worker-1 python -m py_compile /opt/airflow/dags/citibike_hadoop_integration.py
docker exec airflow-airflow-worker-1 airflow tasks list citibike_hadoop_integration
```

**Kết quả:** Cú pháp Python hợp lệ và Airflow nhận diện đủ ba task `check_ssh_connection`, `check_hdfs`, `sqoop_import`.

### 3.11. Các sự cố khi chạy DAG và cách khắc phục

**Sự cố 1 – Task `sqoop_import` ở trạng thái `Removed`:** Trong lần thử đầu tiên, DAG Run sử dụng DAG version `v5` được tạo trước khi Airflow ghi nhận phiên bản mới `v6`. Vì vậy task mới chưa được chạy. Sau khi DAG version `v6` được lưu, nhóm tạo DAG Run mới; task `sqoop_import` bắt đầu được thực thi. Trạng thái `Success` của DAG Run cũ không được dùng làm bằng chứng Sqoop đã chạy.

**Sự cố 2 – Không đủ quyền ghi vào HDFS:** Task Sqoop thất bại do `airflow-runner` không có quyền ghi trong `/raw/citibike/sqoop` (`root:supergroup`, quyền `755`). Nhóm đổi chủ sở hữu thư mục cha cho `airflow-runner` và xác nhận quyền ghi bằng phép thử tạo tệp rỗng.

```powershell
docker exec -u root hadoop-node hdfs dfs -chown airflow-runner /raw/citibike/sqoop
docker exec -u airflow-runner hadoop-node hdfs dfs -touchz /raw/citibike/sqoop/airflow_write_test
```

**Sự cố 3 – Không đủ quyền ghi vào thư mục staging của YARN:** Khi Sqoop khởi tạo MapReduce job, log báo:

```text
Permission denied: user=airflow-runner, access=WRITE,
inode="/tmp/hadoop-yarn/staging":root:supergroup:drwxr-xr-x
```

Nhóm cấp quyền phù hợp cho thư mục staging dùng chung và kiểm tra sticky bit:

```powershell
docker exec -u root hadoop-node hdfs dfs -chmod 1777 /tmp/hadoop-yarn/staging
docker exec hadoop-node hdfs dfs -ls -d /tmp/hadoop-yarn/staging
```

**Kết quả:** Quyền hiển thị `drwxrwxrwt`. Phạm vi thay đổi chỉ áp dụng cho thư mục staging, không mở quyền toàn bộ HDFS.

### 3.12. Kết quả thực thi Sqoop thông qua Airflow

Ngày 11/12/2026, nhóm trigger một DAG Run mới của `citibike_hadoop_integration`, sử dụng DAG version `v6`. Airflow lần lượt hoàn thành `check_ssh_connection`, `check_hdfs` và `sqoop_import`.

**Kết quả được ghi nhận trong Airflow UI và log:**

| Chỉ tiêu | Kết quả |
| --- | --- |
| Task | `sqoop_import` – `Success` |
| Thời gian task | Khoảng 48,958 giây |
| Tổng bản ghi import | **4.009.586** |
| Dung lượng tệp dữ liệu HDFS | Khoảng **747,6 MiB** |
| Thư mục HDFS | `/raw/citibike/sqoop/airflow_20261211T142700_1` |
| File đầu ra | `_SUCCESS`, `part-m-00000` |
| Thông báo kết thúc | `SQOOP_IMPORT_SUCCESS` |

Các dòng log tiêu biểu:

```text
Retrieved 4009586 records.
Imported record count:
4009586
SQOOP_IMPORT_SUCCESS
Task instance in success state
```

![Airflow hiển thị task Sqoop thành công](images/airflow-sqoop-task-success.png)

![Log Sqoop import đủ bản ghi](images/airflow-sqoop-log-success.png)

**Nhận xét:** Airflow đã điều phối thực tế công đoạn import PostgreSQL → HDFS thông qua `SSHOperator` và Sqoop. Kết quả 4.009.586 bản ghi khớp với số bản ghi nguồn PostgreSQL. Đây là minh chứng cho khâu thu thập dữ liệu bằng Sqoop; pipeline đầy đủ Hive/Pig và phân tích vẫn cần triển khai tiếp.

## 4. Các bước thực nghiệm tiếp theo

- Tích hợp Hive Cleaning và Pig Cleaning, sử dụng đúng thư mục Sqoop của lần chạy Airflow.
- Chạy năm truy vấn phân tích Hive và đối chiếu đầu ra Hive/Pig.
- Kiểm chứng chạy lại, dependency, xử lý lỗi và nhánh Flume nếu thuộc phạm vi workflow.
- Hoàn thiện cơ chế tự khởi động SSH Server và cấp file mật khẩu khi tái tạo container.
- Chạy DAG end-to-end, lưu ảnh Graph, log và minh chứng cho Chương 5.
