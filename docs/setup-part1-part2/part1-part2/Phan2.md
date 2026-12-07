# Phần 2 – Thu thập dữ liệu bằng Sqoop và Flume

Người thực hiện: Đào Duy Quang. Các lệnh docker dưới đây chạy từ Windows PowerShell.

## 2A. PostgreSQL → Sqoop → HDFS

Mục đích: nhập dữ liệu của 5 CSV vào một bảng quan hệ, rồi dùng Sqoop chuyển toàn bộ bảng đó sang HDFS.

| Thành phần | Giá trị thực nghiệm |
|---|---|
| Container nguồn, mạng | citibike-postgres, bigdata-net |
| PostgreSQL, database, bảng | 15, citibike, public.citibike_trips_lab |
| Tài khoản và volume trên máy thực nghiệm | postgres, citibike_pgdata |
| Tài khoản và volume trong SETUP.md | student, citibike_source_data |
| Công cụ và file chạy | Sqoop 1.4.7, scripts/sqoop-import-citibike.ps1 |

### Chuẩn bị nguồn

Đưa 5 CSV vào /tmp/citibike-input của container PostgreSQL. Trong database citibike, tạo bảng với 13 cột text theo thứ tự tiêu đề CSV:

```sql
CREATE TABLE public.citibike_trips_lab (
  ride_id text, rideable_type text, started_at text, ended_at text,
  start_station_name text, start_station_id text, end_station_name text,
  end_station_id text, start_lat text, start_lng text,
  end_lat text, end_lng text, member_casual text
);
```

Trong psql, nạp lần lượt từng file bằng lệnh dưới đây, thay tên file theo bảng ở Phần 1. Việc tạo bảng và 5 lần nạp được chạy trong cùng giao dịch BEGIN/COMMIT với ON_ERROR_STOP=1.

```text
\copy public.citibike_trips_lab FROM '/tmp/citibike-input/202401-citibike-tripdata_1.csv' WITH (FORMAT csv, HEADER MATCH)
```

```sql
SELECT COUNT(*) AS tong_so_chuyen FROM public.citibike_trips_lab;
```

Năm lần COPY ghi nhận lần lượt 1.000.000, 888.085, 1.000.000, 1.000.000 và 121.501 dòng. Tổng sau COMMIT là **4.009.586**.

![Số bản ghi PostgreSQL](images/postgres-count.webp)

### Kiểm tra kết nối và nhập dữ liệu

```powershell
docker exec -it hadoop-node sqoop list-tables --connect jdbc:postgresql://citibike-postgres:5432/citibike --username postgres -P
.\scripts\sqoop-import-citibike.ps1
```

Ở phiên bản đã chạy trên máy thực nghiệm, script dùng user postgres và yêu cầu nhập mật khẩu tại terminal. Tham số --num-mappers 1 tạo một phần dữ liệu; --as-textfile và ký tự tab xác định định dạng đầu ra. Script tạo thư mục theo từng lần chạy. Cần chọn đúng một lần chạy thành công để tránh đọc trùng dữ liệu.

### Kết quả và đối chiếu

Thư mục của lần chạy đã kiểm tra: `/raw/citibike/sqoop/lan_20261207_112559/`. Có cờ _SUCCESS và file part-m-00000 kích thước 783.958.799 byte.

![File đầu ra và cờ thành công](images/hdfs-sqoop.webp)

```powershell
docker exec hadoop-node bash -o pipefail -c "hdfs dfs -cat /raw/citibike/sqoop/lan_20261207_112559/part-m-00000 | wc -l"
```

**Kết quả đối chiếu:** PostgreSQL có 4.009.586 bản ghi.
Dữ liệu sau khi Sqoop nhập vào HDFS có 4.009.586 dòng.
Như vậy, số lượng bản ghi giữa PostgreSQL và HDFS khớp nhau. Giá trị nguồn để so sánh là 4.009.586.

## 2B. File log → Flume → HDFS

Mục đích: kiểm thử việc thu nhận một sự kiện từ file. Agent a1 của Flume 1.11.0 đọc file hoàn chỉnh từ spooldir, chuyển sự kiện qua memory channel và ghi ra HDFS bằng HDFS sink. Cấu hình nằm tại config/flume/citibike-flume.conf.

Trong terminal thứ nhất, chạy từ thư mục gốc của repo:

```powershell
docker exec hadoop-node mkdir -p /tmp/citibike-flume/inbox /tmp/citibike-flume/staging
docker cp .\config\flume\citibike-flume.conf hadoop-node:/tmp/citibike-flume/citibike-flume.conf
docker exec hadoop-node hdfs dfs -mkdir -p /raw/citibike/logs
docker exec -it hadoop-node flume-ng agent --name a1 --conf-file /tmp/citibike-flume/citibike-flume.conf -Dflume.root.logger=INFO,console
```

Giữ agent hoạt động. Trong terminal thứ hai, tạo một sự kiện có mã lần chạy rồi chuyển file đã ghi xong vào inbox:

```powershell
$run = Get-Date -Format 'yyyyMMdd_HHmmss'
docker exec hadoop-node sh -c "echo 'run=$run event=citibike_test' > /tmp/citibike-flume/staging/$run.log && mv /tmp/citibike-flume/staging/$run.log /tmp/citibike-flume/inbox/"
docker exec hadoop-node hdfs dfs -ls -h /raw/citibike/logs
docker exec hadoop-node hdfs dfs -cat '/raw/citibike/logs/citibike-events*' | Select-String -SimpleMatch "run=$run event=citibike_test"
```

Chờ agent đóng file theo chu kỳ 10 giây trước khi đọc. Kết quả thực nghiệm: file citibike-events.1796627312226 dài 40 byte, đã đóng, đọc lại được đúng dòng `run=20261207_140815 event=citibike_test`.

![Đối chiếu sự kiện vừa tạo với nội dung HDFS](images/flume-event.webp)

## Đề xuất bàn giao Phần 3

Đầu vào chuyến đi từ Sqoop là part-m-00000 của lần chạy ghi ở trên. File văn bản phân cột bằng tab, không có dòng tiêu đề, thứ tự 13 trường theo bảng PostgreSQL. Đầu vào CSV gốc được mô tả trong Phan1.md. Chọn một nguồn để xử lý dữ liệu chuyến đi; cộng cả hai nguồn sẽ đếm lặp. Thư mục /raw/citibike/logs/ chứa sự kiện kiểm thử riêng. Đường dẫn HDFS này thuộc môi trường Docker của máy thực nghiệm; thành viên chạy trên máy khác cần tái tạo dữ liệu hoặc nhận dữ liệu trên môi trường dùng chung. Chờ nhóm xác nhận nguồn và đường dẫn bàn giao chính thức.
