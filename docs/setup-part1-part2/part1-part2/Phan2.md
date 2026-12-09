# Phần 2 – Thu thập dữ liệu bằng Sqoop và Flume

Các lệnh trong phần này được thực hiện từ **Windows PowerShell**, tại thư mục gốc của repository `BigDataLab-Hadoop-Setup`, trừ khi có ghi chú khác.

Phần 2 gồm hai luồng độc lập:

- **2A – PostgreSQL → Sqoop → HDFS:** chuyển dữ liệu chuyến đi từ bảng PostgreSQL sang HDFS.
- **2B – File log → Flume → HDFS:** kiểm thử việc thu nhận một sự kiện từ file và ghi sự kiện đó vào HDFS.

## 2A. PostgreSQL → Sqoop → HDFS

### Mục đích và cấu hình đã kiểm thử

Nạp 5 file CSV vào một bảng PostgreSQL, sau đó dùng Sqoop nhập toàn bộ bảng sang HDFS.

| Thành phần | Giá trị đã kiểm thử |
|---|---|
| PostgreSQL container | `citibike-postgres` |
| Docker network dùng để kết nối | `bigdata-net` |
| Database | `citibike` |
| Bảng nguồn | `public.citibike_trips_lab` |
| PostgreSQL username dùng khi kiểm thử | `student` |
| Mật khẩu dùng trong môi trường kiểm thử hiện tại | `citibike123` |
| Công cụ | Sqoop 1.4.7 |
| Script | `scripts/sqoop-import-citibike.ps1` |

> Mỗi thành viên chạy PostgreSQL trong Docker trên máy của mình. Container, dữ liệu và mật khẩu trong container là môi trường riêng của máy đó; không được tự động chia sẻ giữa các thành viên. Để làm theo tài liệu này, cấu hình PostgreSQL local cần có database `citibike`, user `student` và mật khẩu `citibike123`. Nếu máy đã khởi tạo PostgreSQL volume với mật khẩu khác, cần đồng bộ lại cấu hình/tài khoản trước khi chạy Sqoop. `citibike123` chỉ là mật khẩu dùng cho môi trường lab cục bộ, không dùng cho hệ thống thật hoặc tài khoản cá nhân khác.

### Bước 1. Kiểm tra đủ 5 file CSV trên máy

Các file cần có trong thư mục dữ liệu CSV đã chuẩn bị ở Phần 1:

```text
202401-citibike-tripdata_1.csv
202401-citibike-tripdata_2.csv
202402-citibike-tripdata_1.csv
202402-citibike-tripdata_2.csv
202402-citibike-tripdata_3.csv
```

Trong PowerShell, `$CitiBikeDataDir` là đường dẫn đến thư mục chứa 5 file CSV. Kiểm tra sự tồn tại và dung lượng:

```powershell
$CsvFiles = @(
    '202401-citibike-tripdata_1.csv',
    '202401-citibike-tripdata_2.csv',
    '202402-citibike-tripdata_1.csv',
    '202402-citibike-tripdata_2.csv',
    '202402-citibike-tripdata_3.csv'
)

foreach ($Name in $CsvFiles) {
    $Path = Join-Path $CitiBikeDataDir $Name
    if (!(Test-Path $Path)) {
        throw "Missing CSV file: $Path"
    }
    Get-Item $Path | Select-Object Name, Length
}
```

Chỉ tiếp tục khi cả 5 file đều được tìm thấy.

### Bước 2. Copy 5 CSV vào PostgreSQL container

Tạo thư mục nhận file trong container:

```powershell
docker exec citibike-postgres mkdir -p /tmp/citibike-input
```

Copy từng file từ máy Windows vào container:

```powershell
foreach ($Name in $CsvFiles) {
    $Source = Join-Path $CitiBikeDataDir $Name
    docker cp "$Source" "citibike-postgres:/tmp/citibike-input/$Name"
    if ($LASTEXITCODE -ne 0) {
        throw "Copy failed: $Name"
    }
}
```

Kiểm tra các file đã có trong container:

```powershell
docker exec citibike-postgres ls -lh /tmp/citibike-input
```

Kết quả cần có đủ 5 file với dung lượng khác 0.

### Bước 3. Tạo bảng và nạp dữ liệu vào PostgreSQL

Mở phiên `psql` trong database `citibike` bằng tài khoản `student`:

```powershell
docker exec -it citibike-postgres psql -U student -d citibike
```

Tạo bảng đích với 13 cột theo thứ tự các trường trong CSV:

```sql
CREATE TABLE public.citibike_trips_lab (
    ride_id text,
    rideable_type text,
    started_at text,
    ended_at text,
    start_station_name text,
    start_station_id text,
    end_station_name text,
    end_station_id text,
    start_lat text,
    start_lng text,
    end_lat text,
    end_lng text,
    member_casual text
);
```

Nếu bảng `public.citibike_trips_lab` đã tồn tại, không chạy lại lệnh `CREATE TABLE`. Trước khi nạp, kiểm tra bảng chưa có dữ liệu để tránh nạp trùng:

```sql
SELECT COUNT(*) FROM public.citibike_trips_lab;
```

Nạp 5 file trong cùng một giao dịch. Chạy khối lệnh sau tại dấu nhắc `citibike=#` của `psql`:

```sql
\set ON_ERROR_STOP on
BEGIN;
\copy public.citibike_trips_lab FROM '/tmp/citibike-input/202401-citibike-tripdata_1.csv' WITH (FORMAT csv, HEADER MATCH)
\copy public.citibike_trips_lab FROM '/tmp/citibike-input/202401-citibike-tripdata_2.csv' WITH (FORMAT csv, HEADER MATCH)
\copy public.citibike_trips_lab FROM '/tmp/citibike-input/202402-citibike-tripdata_1.csv' WITH (FORMAT csv, HEADER MATCH)
\copy public.citibike_trips_lab FROM '/tmp/citibike-input/202402-citibike-tripdata_2.csv' WITH (FORMAT csv, HEADER MATCH)
\copy public.citibike_trips_lab FROM '/tmp/citibike-input/202402-citibike-tripdata_3.csv' WITH (FORMAT csv, HEADER MATCH)
COMMIT;
```

Kiểm tra tổng số bản ghi:

```sql
SELECT COUNT(*) AS total_trips FROM public.citibike_trips_lab;
```

Kết quả kiểm thử trên máy review:

| File CSV | Số bản ghi nạp được |
|---|---:|
| `202401-citibike-tripdata_1.csv` | 1.000.000 |
| `202401-citibike-tripdata_2.csv` | 888.085 |
| `202402-citibike-tripdata_1.csv` | 1.000.000 |
| `202402-citibike-tripdata_2.csv` | 1.000.000 |
| `202402-citibike-tripdata_3.csv` | 121.501 |
| **Tổng cộng** | **4.009.586** |

Thoát `psql` bằng `\q`.

![Số bản ghi PostgreSQL](images/postgres-count.webp)

### Bước 4. Kiểm tra kết nối Sqoop đến PostgreSQL

Chạy từ PowerShell:

```powershell
docker exec -it hadoop-node sqoop list-tables --connect jdbc:postgresql://citibike-postgres:5432/citibike --username student -P
```

Khi được hỏi `Enter password`, nhập `citibike123` (terminal không hiển thị ký tự khi nhập). Kết quả cần liệt kê bảng `citibike_trips_lab`. Nếu không kết nối được, kiểm tra container PostgreSQL đang chạy, hai container cùng kết nối được qua Docker network `bigdata-net`, và thông tin tài khoản/database chính xác.

### Bước 5. Chạy script Sqoop import

Tại thư mục gốc repository, chạy:

```powershell
.\scripts\sqoop-import-citibike.ps1 -Username student
```

Khi script yêu cầu mật khẩu PostgreSQL, nhập `citibike123`. Terminal có thể không hiển thị ký tự khi nhập; đó là bình thường.

Script dùng Sqoop để nhập bảng `citibike_trips_lab` từ database `citibike` vào HDFS. Mỗi lần chạy tạo một thư mục đích riêng theo thời gian, có dạng:

```text
/raw/citibike/sqoop/lan_<timestamp>/
```

Script sử dụng một mapper (`--num-mappers 1`) và ghi dữ liệu dạng text, phân tách các trường bằng ký tự tab. Vì mỗi lần chạy tạo một thư mục mới, khi bàn giao cần ghi rõ thư mục của lần chạy thành công được chọn làm đầu vào cho Phần 3.

### Bước 6. Kiểm tra kết quả trên HDFS

Lấy đường dẫn thư mục được script in ra ở lần chạy vừa hoàn thành. Ví dụ, lần kiểm thử ngày 09/12/2026 tạo thư mục:

```text
/raw/citibike/sqoop/lan_20261209_095849/
```

Liệt kê nội dung (thay đường dẫn nếu lần chạy của bạn có timestamp khác):

```powershell
docker exec hadoop-node hdfs dfs -ls -h /raw/citibike/sqoop/lan_20261209_095849/
```

Một lần chạy thành công có `_SUCCESS` và file dữ liệu `part-m-00000`. Đếm số dòng trong file:

```powershell
docker exec hadoop-node bash -o pipefail -c "hdfs dfs -cat /raw/citibike/sqoop/lan_20261209_095849/part-m-00000 | wc -l"
```

Kết quả kiểm thử ngày 09/12/2026:

- Sqoop job: `completed successfully`.
- Số bản ghi MapReduce đọc và ghi: **4.009.586**.
- Dung lượng file `part-m-00000`: khoảng **747,6 MiB** (747,6414 MB theo log Sqoop).
- HDFS có `_SUCCESS` và `part-m-00000`.
- Số dòng đọc từ HDFS: **4.009.586**, khớp với số bản ghi PostgreSQL.

![File đầu ra và cờ thành công](images/hdfs-sqoop.webp)

**Kết luận 2A:** dữ liệu từ bảng PostgreSQL đã được Sqoop chuyển sang HDFS và số lượng bản ghi khớp nhau. Khi bàn giao Phần 3, sử dụng đúng thư mục `lan_<timestamp>` của lần chạy thành công trên máy/môi trường được bàn giao; không cộng dữ liệu từ CSV gốc với dữ liệu Sqoop vì đó là cùng một nguồn chuyến đi.

## 2B. File log → Flume → HDFS

### Mục đích và cấu hình

Kiểm thử việc thu nhận một sự kiện từ file. Flume Agent `a1` đọc file hoàn chỉnh từ `spooldir`, chuyển sự kiện qua `memory channel` và ghi ra HDFS bằng `HDFS sink`. File cấu hình nằm tại:

```text
config/flume/citibike-flume.conf
```

### Bước 1. Chuẩn bị thư mục và cấu hình

Mở **Terminal thứ nhất** trong VS Code, tại thư mục gốc repository. Chạy lần lượt:

```powershell
docker exec hadoop-node mkdir -p /tmp/citibike-flume/inbox /tmp/citibike-flume/staging
docker cp .\config\flume\citibike-flume.conf hadoop-node:/tmp/citibike-flume/citibike-flume.conf
docker exec hadoop-node hdfs dfs -mkdir -p /raw/citibike/logs
```

### Bước 2. Khởi động Flume Agent

Vẫn trong Terminal thứ nhất, chạy:

```powershell
docker exec -it hadoop-node flume-ng agent --name a1 --conf-file /tmp/citibike-flume/citibike-flume.conf -Dflume.root.logger=INFO,console
```

Giữ Terminal thứ nhất mở để Agent tiếp tục chạy. Không nhấn `Ctrl + C` cho đến khi hoàn tất kiểm tra ở các bước sau.

### Bước 3. Tạo và gửi một sự kiện kiểm thử

Mở **Terminal thứ hai** trong VS Code. Tạo mã nhận diện lần chạy, ghi sự kiện vào thư mục staging rồi chuyển file đã ghi xong vào inbox:

```powershell
$run = Get-Date -Format 'yyyyMMdd_HHmmss'
docker exec hadoop-node sh -c "echo 'run=$run event=citibike_test' > /tmp/citibike-flume/staging/$run.log && mv /tmp/citibike-flume/staging/$run.log /tmp/citibike-flume/inbox/"
```

Lệnh `mv` đưa file hoàn chỉnh vào `inbox` để Flume spooldir tiếp nhận. Không tự sửa hoặc copy lại file đang được Flume xử lý.

### Bước 4. Kiểm tra file trên HDFS

Chờ khoảng 10–15 giây để Agent xử lý và đóng file HDFS, sau đó chạy ở Terminal thứ hai:

```powershell
docker exec hadoop-node hdfs dfs -ls -h /raw/citibike/logs
```

Kiểm tra nội dung sự kiện vừa tạo (giữ nguyên biến `$run` trong cùng cửa sổ PowerShell):

```powershell
docker exec hadoop-node hdfs dfs -cat '/raw/citibike/logs/citibike-events*' | Select-String -SimpleMatch "run=$run event=citibike_test"
```

Kết quả phải hiển thị đúng dòng có mã `$run` vừa tạo, ví dụ:

```text
run=20261209_100607 event=citibike_test
```

Nếu chưa thấy kết quả, kiểm tra log ở Terminal thứ nhất và chờ Agent xử lý xong trước khi kết luận lỗi.

### Kết quả thực nghiệm ngày 09/12/2026

- Flume Agent `a1` khởi động và tiếp tục chạy trong Terminal thứ nhất.
- File sự kiện được tạo ở staging, sau đó chuyển vào inbox.
- HDFS xuất hiện file dạng `citibike-events.<timestamp>` trong `/raw/citibike/logs/`.
- File kiểm thử có kích thước **40 bytes**.
- Đọc nội dung từ HDFS thu được đúng sự kiện `run=20261209_100607 event=citibike_test`.

![Đối chiếu sự kiện vừa tạo với nội dung HDFS](images/flume-event.webp)

**Kết luận 2B:** Flume đã tiếp nhận file log và ghi sự kiện kiểm thử vào HDFS thành công.

### Dừng Flume Agent

Sau khi kiểm tra xong, quay lại Terminal thứ nhất đang chạy Flume và nhấn `Ctrl + C` để dừng Agent.

## Đề xuất bàn giao Phần 3

- **Nguồn dữ liệu chuyến đi:** dùng file `part-m-00000` trong thư mục HDFS `/raw/citibike/sqoop/lan_<timestamp>/` của lần Sqoop import thành công. File là văn bản phân tách bằng tab, không có dòng tiêu đề; thứ tự 13 trường theo bảng `public.citibike_trips_lab`.
- **Không đếm trùng:** CSV gốc và dữ liệu chuyến đi đã nhập bằng Sqoop là cùng một nguồn. Phần 3 chỉ chọn một nguồn để xử lý dữ liệu chuyến đi.
- **Nguồn log:** `/raw/citibike/logs/` chỉ chứa sự kiện kiểm thử Flume, không phải dữ liệu chuyến đi để phân tích.
- **Phạm vi môi trường:** các đường dẫn HDFS và dữ liệu nêu trên thuộc Docker/HDFS của máy đã chạy kiểm thử. Thành viên khác cần chạy lại các bước tương ứng trên máy của mình hoặc nhận dữ liệu từ một môi trường HDFS dùng chung đã được nhóm thống nhất.
- **Thông tin cần bàn giao:** ghi lại chính xác thư mục `lan_<timestamp>` của Sqoop trên môi trường được chọn làm đầu vào Phần 3.
