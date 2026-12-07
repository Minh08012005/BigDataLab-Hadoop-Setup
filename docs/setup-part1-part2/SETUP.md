# HƯỚNG DẪN SETUP MÔI TRƯỜNG – PHẦN 1 & 2

**Dự án:** BigDataLab – Citi Bike  
**Phạm vi:** Data Storage & Data Ingestion  
**Người phụ trách:** Đào Duy Quang

---

## 1. Mục tiêu

Chuẩn bị môi trường phục vụ hai phần đầu tiên của
pipeline xử lý dữ liệu Citi Bike:

- Phần 1: Lưu trữ dữ liệu trên HDFS.
- Phần 2: Thu thập dữ liệu bằng Sqoop và Flume.

Tài liệu chỉ hướng dẫn chuẩn bị và kiểm tra môi trường,
không bao gồm lời giải nghiệp vụ của bài tập lớn.

## 2. Điều kiện tiên quyết

Thành viên cần hoàn thành hướng dẫn setup môi trường
chung tại [README.md](../../README.md).

Đảm bảo:

- Docker Desktop đang hoạt động.
- Container `hadoop-node` đang chạy.
- HDFS và YARN đã được khởi động.
- HDFS Safe Mode ở trạng thái OFF.
- Docker Network `bigdata-net` đã được tạo.

## 3. Các thành phần sử dụng

| Thành phần      | Phiên bản | Chức năng                             |
| --------------- | --------- | ------------------------------------- |
| Hadoop          | 3.3.6     | Nền tảng lưu trữ và xử lý dữ liệu     |
| HDFS            | 3.3.6     | Lưu trữ dữ liệu phân tán              |
| YARN            | 3.3.6     | Quản lý tài nguyên thực thi           |
| PostgreSQL      | 15        | Cơ sở dữ liệu nguồn dự kiến           |
| Sqoop           | 1.4.7     | Chuyển dữ liệu từ PostgreSQL vào HDFS |
| Flume           | 1.11.0    | Thu thập dữ liệu log vào HDFS         |
| PostgreSQL JDBC | 42.7.4    | Kết nối Sqoop với PostgreSQL          |

Sqoop, Flume và JDBC Driver đã được tích hợp
trong Hadoop Image của dự án.

Không cần cài đặt thủ công các công nghệ này.

## 4. Kiểm tra các thành phần môi trường

### Bước 1. Kiểm tra Sqoop, Flume và JDBC Driver

**Mục đích:** Xác nhận các công nghệ cần thiết
đã được tích hợp trong Hadoop Container.

Thực hiện tại Windows PowerShell:

```powershell
docker exec hadoop-node sqoop version

docker exec hadoop-node flume-ng version

docker exec hadoop-node bash -c "find /opt -iname 'postgresql*.jar'"
```

**Kết quả mong đợi:**

- Sqoop 1.4.7.
- Flume 1.11.0.
- JDBC Driver dành cho Sqoop:

```text
/opt/sqoop/lib/postgresql-42.7.4.jar
```

**Lưu ý:**

Sqoop có thể hiển thị cảnh báo liên quan đến HBase,
HCatalog, Accumulo và ZooKeeper.

Các thành phần này không cần thiết đối với luồng
import dữ liệu PostgreSQL vào HDFS của dự án.

### Bước 2. Kiểm tra Docker Network

```powershell
docker network inspect bigdata-net --format '{{range .Containers}}{{println .Name}}{{end}}'
```

**Mục đích:**

Xác nhận Hadoop Container đã tham gia mạng nội bộ
`bigdata-net`, phục vụ kết nối giữa Hadoop và
các dịch vụ khác.

**Kết quả mong đợi:**

Danh sách container phải có `hadoop-node`.

### Minh chứng thực nghiệm – 06/12/2026

![Kiểm tra Sqoop, Flume, JDBC Driver và Docker Network](images/01-verify-components.png)

**Đánh giá:**

- Sqoop: Đã xác nhận phiên bản.
- Flume: Đã xác nhận phiên bản.
- JDBC Driver: Đã xác nhận tồn tại.
- Hadoop Network: Đã xác nhận kết nối.

Các bước trên xác nhận công cụ đã được cài đặt,
chưa xác nhận khả năng thu thập dữ liệu thực tế.

### Bước 3. Chuẩn bị PostgreSQL nguồn

**Mục đích:**

PostgreSQL đóng vai trò là hệ quản trị cơ sở dữ liệu
quan hệ nguồn, phục vụ quá trình thu thập dữ liệu
từ PostgreSQL vào HDFS thông qua Apache Sqoop.

PostgreSQL nguồn độc lập với PostgreSQL phục vụ
Hive Metastore và Airflow.

#### 3.1. Kiểm tra container PostgreSQL

Thực hiện tại Windows PowerShell:

```powershell
docker ps -a --filter "name=citibike-postgres"
```

#### 3.2. Khởi tạo hoặc khởi chạy PostgreSQL

**Trường hợp A: Thành viên setup lần đầu**

Nếu chưa tồn tại container `citibike-postgres`,
thực hiện:

```powershell
docker run -d --name citibike-postgres `
  --network bigdata-net `
  -e POSTGRES_USER=student `
  -e POSTGRES_PASSWORD=citibike123 `
  -e POSTGRES_DB=citibike `
  -v citibike_source_data:/var/lib/postgresql/data `
  postgres:15
```

Giải thích:

| Tham số           | Chức năng                    |
| ----------------- | ---------------------------- |
| --name            | Đặt tên container PostgreSQL |
| --network         | Kết nối vào mạng chung       |
| POSTGRES_USER     | Tài khoản database           |
| POSTGRES_PASSWORD | Mật khẩu database            |
| POSTGRES_DB       | Tên database nguồn           |
| -v                | Lưu trữ dữ liệu lâu dài      |
| postgres:15       | PostgreSQL phiên bản 15      |

Thông tin tài khoản trên chỉ dành cho môi trường
thực hành local, không sử dụng trong production.

**Trường hợp B: Container đã tồn tại**

Khởi chạy container:

```powershell
docker start citibike-postgres
```

Nếu container chưa tham gia mạng `bigdata-net`,
thực hiện:

```powershell
docker network connect bigdata-net citibike-postgres
```

Không cần tạo lại container nếu đã tồn tại.
Không xóa volume hoặc dữ liệu hiện có.

#### 3.3. Kiểm tra trạng thái PostgreSQL

```powershell
docker exec citibike-postgres pg_isready
```

Kết quả mong đợi:

```text
/var/run/postgresql:5432 - accepting connections
```

Kết quả trên cho biết PostgreSQL đã sẵn sàng
tiếp nhận kết nối.

#### 3.4. Kiểm tra phân giải hostname từ Hadoop

```powershell
docker exec hadoop-node getent hosts citibike-postgres
```

Kết quả thực nghiệm:

```text
172.23.0.8    citibike-postgres
```

Địa chỉ IP có thể khác nhau trên máy từng thành viên.

Khi cấu hình JDBC, sử dụng hostname
`citibike-postgres` thay vì địa chỉ IP cố định.

#### 3.5. Kiểm tra Docker Network

```powershell
docker network inspect bigdata-net --format '{{range .Containers}}{{println .Name}}{{end}}'
```

Danh sách kết quả cần chứa ít nhất:

```text
hadoop-node
citibike-postgres
```

Các container Airflow không bắt buộc đối với
Phần 1 và Phần 2.

#### Minh chứng thực nghiệm – 06/12/2026

![Khởi chạy PostgreSQL và kiểm tra Docker Network](images/02-postgresql-setup.png)

**Đánh giá:**

- PostgreSQL đã khởi chạy thành công.
- PostgreSQL sẵn sàng tiếp nhận kết nối.
- Hadoop phân giải được hostname PostgreSQL.
- Hai container đã tham gia cùng mạng bigdata-net.

**Trạng thái kiểm thử:**

Trường hợp B đã được kiểm chứng thực tế.
Trường hợp A là hướng dẫn triển khai trên máy mới,
cần xác nhận khi thành viên setup lần đầu.

Khả năng kết nối JDBC và xác thực tài khoản
sẽ được kiểm tra ở bước tiếp theo.

### Bước 4. Kiểm tra kết nối Sqoop với PostgreSQL

**Mục đích:**

Xác nhận Sqoop có thể kết nối và truy cập cơ sở
dữ liệu PostgreSQL thông qua JDBC Driver.

#### 4.1. Thông tin kết nối

| Thông số    | Giá trị           |
| ----------- | ----------------- |
| Hostname    | citibike-postgres |
| Port        | 5432              |
| Database    | citibike          |
| Username    | student           |
| JDBC Driver | PostgreSQL 42.7.4 |

Sử dụng mật khẩu đã thiết lập tại Bước 3.

#### 4.2. Kiểm tra kết nối bằng Sqoop

Thực hiện tại Windows PowerShell:

```powershell
docker exec -it hadoop-node sqoop list-tables `
  --connect jdbc:postgresql://citibike-postgres:5432/citibike `
  --username student `
  -P
```

Khi xuất hiện thông báo `Enter password:`,
nhập mật khẩu PostgreSQL rồi nhấn Enter.

Lưu ý: Terminal không hiển thị ký tự khi nhập mật khẩu.

#### 4.3. Giải thích câu lệnh

| Tham số     | Chức năng                       |
| ----------- | ------------------------------- |
| list-tables | Liệt kê các bảng trong database |
| --connect   | Địa chỉ kết nối JDBC            |
| --username  | Tài khoản PostgreSQL            |
| -P          | Nhập mật khẩu tương tác         |

#### 4.4. Kết quả mong đợi

Sqoop thực hiện kết nối thành công mà không xuất hiện
lỗi xác thực hoặc lỗi kết nối JDBC.

Nếu database đã có bảng, Sqoop sẽ hiển thị tên
các bảng hiện có.

Nếu database mới được khởi tạo và chưa có bảng,
danh sách trả về có thể trống.

#### Minh chứng thực nghiệm – 06/12/2026

![Kiểm tra kết nối Sqoop với PostgreSQL](images/03-sqoop-connection.png)

Kết quả thực nghiệm trên máy quản lý dự án:

```text
INFO sqoop.Sqoop: Running Sqoop version: 1.4.7
INFO manager.SqlManager: Using default fetchSize of 1000
trips
```

**Đánh giá:**

- Kết nối JDBC thành công.
- Xác thực tài khoản PostgreSQL thành công.
- Sqoop truy cập được database citibike.
- Sqoop liệt kê được bảng trips.

Bước này xác nhận khả năng kết nối nguồn dữ liệu,
chưa thực hiện import dữ liệu vào HDFS.

### Bước 5. Kiểm thử Sqoop import dữ liệu vào HDFS

**Mục đích:**

Kiểm chứng khả năng thu thập dữ liệu từ PostgreSQL
vào HDFS thông qua Apache Sqoop và MapReduce.

Sử dụng dữ liệu mẫu nhỏ để kiểm tra môi trường,
không ảnh hưởng đến dữ liệu Citi Bike chính thức.

#### 5.1. Tạo bảng dữ liệu kiểm thử

Thực hiện tại Windows PowerShell:

```powershell
docker exec citibike-postgres psql -U student -d citibike -c "CREATE TABLE IF NOT EXISTS setup_test (id INT PRIMARY KEY, station_name VARCHAR(100));"
```

Thêm ba bản ghi mẫu:

```powershell
docker exec citibike-postgres psql -U student -d citibike -c "INSERT INTO setup_test VALUES (1, 'Station A'), (2, 'Station B'), (3, 'Station C') ON CONFLICT (id) DO NOTHING;"
```

Kiểm tra dữ liệu nguồn:

```powershell
docker exec citibike-postgres psql -U student -d citibike -c "SELECT * FROM setup_test ORDER BY id;"
```

Kết quả mong đợi:

```text
 id | station_name
----+--------------
  1 | Station A
  2 | Station B
  3 | Station C
(3 rows)
```

#### 5.2. Import dữ liệu từ PostgreSQL vào HDFS

```powershell
docker exec -it hadoop-node sqoop import `
  --connect jdbc:postgresql://citibike-postgres:5432/citibike `
  --username student `
  -P `
  --table setup_test `
  --target-dir /setup-test/sqoop `
  --num-mappers 1
```

Nhập mật khẩu PostgreSQL đã thiết lập tại Bước 3.

Giải thích các tham số:

| Tham số         | Chức năng                           |
| --------------- | ----------------------------------- |
| import          | Nhập dữ liệu từ database vào Hadoop |
| --connect       | Địa chỉ kết nối JDBC                |
| --username      | Tài khoản PostgreSQL                |
| -P              | Nhập mật khẩu tương tác             |
| --table         | Bảng dữ liệu nguồn                  |
| --target-dir    | Thư mục đích trên HDFS              |
| --num-mappers 1 | Sử dụng một Mapper                  |

Lưu ý: Thư mục đích không được tồn tại trước khi
thực hiện Sqoop import.

Nếu kiểm thử lại, có thể chọn một thư mục đích mới,
ví dụ `/setup-test/sqoop-run2`.

#### 5.3. Kiểm tra kết quả trên HDFS

Kiểm tra các file được tạo:

```powershell
docker exec hadoop-node hdfs dfs -ls /setup-test/sqoop
```

Kết quả mong đợi gồm hai file:

- `_SUCCESS`: Đánh dấu job hoàn thành thành công.
- `part-m-00000`: Chứa dữ liệu được import.

Đọc nội dung dữ liệu:

```powershell
docker exec hadoop-node hdfs dfs -cat /setup-test/sqoop/part-m-00000
```

Kết quả thực nghiệm:

```text
1,Station A
2,Station B
3,Station C
```

#### 5.4. Minh chứng thực nghiệm – 06/12/2026

![Kiểm thử Sqoop import dữ liệu PostgreSQL vào HDFS](images/04-sqoop-import.png)

Kết quả kiểm thử:

| Chỉ số             | Kết quả                |
| ------------------ | ---------------------- |
| MapReduce Job      | Completed successfully |
| Map Progress       | 100%                   |
| Số Mapper          | 1                      |
| Map input records  | 3                      |
| Map output records | 3                      |
| HDFS bytes written | 36 bytes               |
| Thời gian import   | 22.367 giây            |
| Retrieved records  | 3                      |

**Đánh giá:**

- PostgreSQL cung cấp dữ liệu nguồn thành công.
- Sqoop kết nối và đọc được dữ liệu.
- MapReduce Job thực thi thành công.
- HDFS lưu trữ và đọc lại được dữ liệu.
- Dữ liệu đầu ra khớp với dữ liệu nguồn.

Luồng PostgreSQL → Sqoop → HDFS đã được
kiểm chứng thành công với dữ liệu mẫu.

Thành viên có thể sử dụng môi trường này để
triển khai nghiệp vụ thu thập dữ liệu Citi Bike
theo yêu cầu của bài tập lớn.

### Bước 6. Kiểm thử Flume thu thập dữ liệu vào HDFS

**Mục đích:**

Kiểm chứng khả năng thu thập dữ liệu dạng log
và lưu trữ vào HDFS thông qua Apache Flume.

Sử dụng dữ liệu mẫu để kiểm tra môi trường,
không ảnh hưởng đến dữ liệu Citi Bike chính thức.

#### 6.1. Kiến trúc Flume Agent

Flume Agent gồm ba thành phần chính:

| Thành phần | Loại               | Chức năng                     |
| ---------- | ------------------ | ----------------------------- |
| Source     | Spooling Directory | Đọc file log từ thư mục nguồn |
| Channel    | Memory             | Lưu trữ sự kiện tạm thời      |
| Sink       | HDFS               | Ghi dữ liệu vào HDFS          |

Luồng dữ liệu:

```text
Log File
    |
    v
Spooling Directory Source
    |
    v
Memory Channel
    |
    v
HDFS Sink
    |
    v
HDFS (/setup-test/flume)
```

#### 6.2. Chuẩn bị thư mục kiểm thử

Thực hiện tại Windows PowerShell:

```powershell
docker exec hadoop-node mkdir -p /tmp/flume-setup-test/spool

docker exec hadoop-node hdfs dfs -mkdir -p /setup-test/flume

docker exec hadoop-node hdfs getconf -confKey fs.defaultFS
```

Trong đó:

- `/tmp/flume-setup-test/spool`: Thư mục nguồn
  bên trong container Hadoop.
- `/setup-test/flume`: Thư mục lưu trữ dữ liệu
  trên HDFS.
- `fs.defaultFS`: Địa chỉ hệ thống HDFS mặc định.

#### 6.3. Tạo file cấu hình Flume Agent

Thực hiện toàn bộ khối lệnh sau tại PowerShell:

```powershell
@'
agent.sources = src
agent.channels = ch
agent.sinks = sink

agent.sources.src.type = spooldir
agent.sources.src.spoolDir = /tmp/flume-setup-test/spool
agent.sources.src.channels = ch

agent.channels.ch.type = memory
agent.channels.ch.capacity = 1000
agent.channels.ch.transactionCapacity = 100

agent.sinks.sink.type = hdfs
agent.sinks.sink.channel = ch
agent.sinks.sink.hdfs.path = /setup-test/flume
agent.sinks.sink.hdfs.filePrefix = test-log
agent.sinks.sink.hdfs.fileType = DataStream
agent.sinks.sink.hdfs.writeFormat = Text
agent.sinks.sink.hdfs.rollInterval = 10
agent.sinks.sink.hdfs.rollSize = 0
agent.sinks.sink.hdfs.rollCount = 0
'@ | docker exec -i hadoop-node bash -c "cat > /tmp/flume-setup-test/agent.conf"
```

Kiểm tra nội dung file cấu hình:

```powershell
docker exec hadoop-node cat /tmp/flume-setup-test/agent.conf
```

Giải thích một số tham số:

| Tham số             | Chức năng                              |
| ------------------- | -------------------------------------- |
| spoolDir            | Thư mục chứa file log nguồn            |
| capacity            | Số sự kiện tối đa trong Memory Channel |
| transactionCapacity | Số sự kiện tối đa trong một giao dịch  |
| hdfs.path           | Thư mục đích trên HDFS                 |
| hdfs.filePrefix     | Tiền tố tên file đầu ra                |
| hdfs.fileType       | Kiểu file dữ liệu đầu ra               |
| hdfs.rollInterval   | Chu kỳ đóng file, tính bằng giây       |
| hdfs.rollSize       | Ngưỡng đóng file theo dung lượng       |
| hdfs.rollCount      | Ngưỡng đóng file theo số sự kiện       |

Giá trị 0 của rollSize và rollCount dùng để
vô hiệu hóa hai điều kiện đóng file tương ứng.

#### 6.4. Khởi chạy Flume Agent

```powershell
docker exec -it hadoop-node flume-ng agent `
  --conf /opt/flume/conf `
  --conf-file /tmp/flume-setup-test/agent.conf `
  --name agent `
  "-Dflume.root.logger=INFO,console"
```

Giữ nguyên Terminal đang chạy Flume Agent.

Flume Agent hoạt động liên tục để theo dõi
và thu thập các file trong thư mục nguồn.

Có thể xuất hiện cảnh báo SLF4J multiple bindings.
Trong lần kiểm thử thực tế, cảnh báo này không
ngăn cản quá trình thu thập dữ liệu.

##### Minh chứng cấu hình và khởi chạy Flume

![Cấu hình và khởi chạy Flume Agent](images/05-flume-config-agent.png)

#### 6.5. Tạo dữ liệu log mẫu

Mở một Terminal PowerShell mới trong VS Code.

Không đóng Terminal đang chạy Flume Agent.

```powershell
@'
2026-12-06 INFO Station A
2026-12-06 INFO Station B
2026-12-06 INFO Station C
'@ | docker exec -i hadoop-node bash -c "cat > /tmp/flume-setup-test/sample.log && mv /tmp/flume-setup-test/sample.log /tmp/flume-setup-test/spool/"
```

File log được tạo hoàn chỉnh trước khi chuyển
vào thư mục spool để Flume tiếp nhận.

Không chỉnh sửa file sau khi đã đưa vào thư mục spool.

Đợi khoảng 15–30 giây để Flume xử lý dữ liệu.

#### 6.6. Kiểm tra dữ liệu trên HDFS

Kiểm tra danh sách file:

```powershell
docker exec hadoop-node hdfs dfs -ls /setup-test/flume
```

Đọc nội dung dữ liệu:

```powershell
docker exec hadoop-node hdfs dfs -cat "/setup-test/flume/test-log*"
```

Kết quả thực nghiệm:

```text
2026-12-06 INFO Station A
2026-12-06 INFO Station B
2026-12-06 INFO Station C
```

Trong quá trình ghi dữ liệu, file trên HDFS
có thể xuất hiện với phần mở rộng `.tmp`.

Nếu file vẫn có đuôi `.tmp`, tiếp tục chờ
và kiểm tra lại cho đến khi file được đóng.

Tên file đầu ra có thể khác nhau giữa các lần chạy.

##### Minh chứng thực nghiệm – 06/12/2026

![Kết quả Flume thu thập dữ liệu vào HDFS](images/06-flume-hdfs-result.png)

Kết quả kiểm thử:

- Flume Agent đã được khởi chạy.
- Flume thu thập được file log mẫu.
- Dữ liệu đã được ghi vào HDFS.
- Đọc lại được đầy đủ ba dòng dữ liệu.
- Nội dung đầu ra khớp với dữ liệu nguồn.

Luồng Log File → Flume → HDFS đã được kiểm
chứng về khả năng thu thập và đọc lại dữ liệu.

#### 6.7. Dừng Flume Agent

Sau khi xác nhận dữ liệu đã được ghi đầy đủ
và file trên HDFS đã được đóng, quay lại
Terminal đang chạy Flume Agent.

Nhấn Ctrl + C để dừng tiến trình kiểm thử.

Nếu thực hiện kiểm thử lại, sử dụng tên file
log mới để tránh trùng tên với file đã xử lý.

---

## 7. Tổng kết kiểm thử môi trường

| Thành phần     | Nội dung kiểm thử                | Kết quả |
| -------------- | -------------------------------- | ------- |
| Hadoop         | Khởi chạy môi trường chung       | PASS    |
| HDFS           | Lưu trữ và đọc dữ liệu           | PASS    |
| YARN/MapReduce | Thực thi Sqoop Job               | PASS    |
| PostgreSQL     | Khởi chạy database nguồn hiện có | PASS    |
| Docker Network | Kết nối giữa các container       | PASS    |
| JDBC Driver    | Kết nối PostgreSQL               | PASS    |
| Sqoop          | Import dữ liệu vào HDFS          | PASS    |
| Flume          | Thu thập log và đọc lại từ HDFS  | PASS    |

Các luồng dữ liệu đã được kiểm thử:

```text
PostgreSQL → Sqoop → HDFS

Log File → Flume → HDFS
```

Dữ liệu kiểm thử được lưu trữ riêng tại:

```text
/setup-test/
├── sqoop/
└── flume/
```

Các đường dẫn trên chỉ phục vụ kiểm thử môi trường,
không phải đường dẫn dữ liệu chính thức của dự án.

Lưu ý:

- PostgreSQL đã được kiểm thử trên container
  có sẵn của người quản lý dự án.
- Thành viên cần xác nhận khả năng khởi tạo
  PostgreSQL lần đầu trên máy cá nhân.
- Minh chứng Flume xác nhận dữ liệu đã được ghi
  và đọc lại; cần kiểm tra thêm trạng thái đóng file.

---

## 8. Bàn giao môi trường cho thành viên

### 8.1. Đối tượng thực hiện

- Thành viên: Đào Duy Quang.
- Nhiệm vụ: Phần 1 và Phần 2.
- Phạm vi: Data Storage và Data Ingestion.

### 8.2. Checklist trước khi bắt đầu làm bài

- [ ] Hoàn thành hướng dẫn trong README.md.
- [ ] Hadoop, HDFS và YARN hoạt động.
- [ ] Sqoop và Flume hoạt động.
- [ ] PostgreSQL nguồn hoạt động.
- [ ] Kết nối JDBC thành công.
- [ ] Sqoop import dữ liệu mẫu vào HDFS thành công.
- [ ] Flume thu thập dữ liệu mẫu vào HDFS thành công.
- [ ] Xác nhận file đầu ra Flume đã được đóng.

### 8.3. Nhiệm vụ tiếp theo của thành viên

Sau khi hoàn thành tài liệu SETUP.md,
thành viên bắt đầu thực hiện bài tập lớn
theo nội dung đã được phân công.

Phần 1 – Lưu trữ dữ liệu:

- Chuẩn bị bộ dữ liệu Citi Bike chính thức.
- Xây dựng cấu trúc thư mục lưu trữ trên HDFS.
- Đưa dữ liệu vào HDFS.
- Thu thập minh chứng lưu trữ dữ liệu.
- Viết tài liệu Phan1.md.

Phần 2 – Thu thập dữ liệu:

- Chuẩn bị dữ liệu nguồn trong PostgreSQL.
- Xây dựng câu lệnh Sqoop import.
- Xây dựng cấu hình Flume Agent.
- Thực hiện thu thập dữ liệu vào HDFS.
- Thu thập log và ảnh minh chứng.
- Viết tài liệu Phan2.md.

Thành viên cần thống nhất cấu trúc dữ liệu,
định dạng file và đường dẫn HDFS đầu ra
với người quản lý dự án để bàn giao cho
thành viên phụ trách Phần 3.

### 8.4. Yêu cầu bàn giao sản phẩm

- File Phan1.md.
- File Phan2.md.
- Các câu lệnh và file cấu hình cần thiết.
- Ảnh minh chứng và kết quả thực nghiệm.
- Thông tin dữ liệu đầu ra phục vụ Phần 3.
- Pull Request để người quản lý dự án review.

Không commit dữ liệu thô dung lượng lớn,
mật khẩu cá nhân hoặc dữ liệu không cần thiết
lên GitHub.

---

## 9. Kết luận

Tài liệu này cung cấp hướng dẫn triển khai
và kiểm thử môi trường phục vụ Phần 1 và Phần 2
của dự án BigDataLab Citi Bike.

Các bài kiểm thử sử dụng dữ liệu mẫu nhằm
xác nhận khả năng hoạt động của các công nghệ.

Tài liệu SETUP.md không thay thế nội dung
bài làm chính thức của thành viên.

Thành viên chịu trách nhiệm triển khai
nghiệp vụ trên bộ dữ liệu Citi Bike thực tế
theo yêu cầu của đề bài.

---

## 10. Hướng dẫn bắt đầu thực hiện nhiệm vụ

Sau khi hoàn thành toàn bộ các bước setup
và xác nhận môi trường hoạt động, thành viên
đọc tiếp tài liệu:

[Hướng dẫn sử dụng AI – AI_GUIDE.md](AI_GUIDE.md)

Tài liệu hướng dẫn cách cung cấp bối cảnh
dự án cho AI, triển khai nhiệm vụ, xử lý lỗi,
thu thập minh chứng và xây dựng bài làm
theo đúng kiến trúc chung của nhóm.
