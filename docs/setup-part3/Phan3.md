# PHẦN 3 – DATA PROCESSING: HIVE VÀ PIG

## 1. Mục tiêu

Thực hiện xử lý và làm sạch dữ liệu Citi Bike bằng hai công cụ thuộc hệ sinh thái Hadoop:

- Apache Hive: truy vấn và làm sạch dữ liệu bằng HiveQL.
- Apache Pig: xử lý dữ liệu bằng Pig Latin.

Sau khi xử lý, kiểm tra số lượng bản ghi hợp lệ và đối chiếu kết quả giữa hai công cụ.

## 2. Môi trường thực hiện

| Thành phần | Phiên bản |
|---|---|
| Hadoop | 3.3.6 |
| Apache Hive | 3.1.3 |
| Apache Pig | 0.17.0 |
| Hệ điều hành | Windows, sử dụng Docker |
| Container xử lý | `hadoop-node` |

## 3. Dữ liệu đầu vào

Dữ liệu được lấy từ kết quả import PostgreSQL bằng Sqoop ở Phần 2.

- Đường dẫn HDFS:

```text
/raw/citibike/sqoop/lan_20261209_175245/
```

- File dữ liệu: `part-m-00000`
- Định dạng: TSV, phân tách bằng ký tự tab.
- Số trường dữ liệu: 13.
- Tổng số bản ghi: **4,009,586**.

Các trường dữ liệu gồm:

```text
ride_id
rideable_type
started_at
ended_at
start_station_name
start_station_id
end_station_name
end_station_id
start_lat
start_lng
end_lat
end_lng
member_casual
```

## 4. Xử lý dữ liệu bằng Apache Hive

### 4.1. Kiểm tra Hive Metastore

Kiểm tra trạng thái Hive Metastore bằng lệnh:

```bash
schematool -dbType postgres -info
```

Kết quả: Hive Metastore hoạt động và thông tin schema được xác nhận.

Kiểm tra database:

```sql
SHOW DATABASES;
```

Kết quả có database `citibike` và `default`.

### 4.2. Tạo bảng dữ liệu raw

Tạo bảng external:

```sql
citibike.citibike_trips_raw
```

Bảng gồm 13 trường kiểu `STRING`, đọc dữ liệu trực tiếp từ HDFS:

```text
/raw/citibike/sqoop/lan_20261209_175245
```

Kiểm tra số lượng bản ghi:

```sql
SELECT COUNT(*)
FROM citibike.citibike_trips_raw;
```

Kết quả:

```text
4009586
```

### 4.3. Kiểm tra chất lượng dữ liệu

Thực hiện kiểm tra các điều kiện:

- Các trường bắt buộc không được NULL hoặc rỗng.
- Thời gian bắt đầu và kết thúc phải đúng định dạng.
- Thời gian kết thúc phải lớn hơn thời gian bắt đầu.
- `member_casual` chỉ nhận `member` hoặc `casual`.
- Tọa độ phải chuyển đổi được sang kiểu số.
- Latitude nằm trong khoảng [-90, 90].
- Longitude nằm trong khoảng [-180, 180].

Kết quả kiểm tra:

| Tiêu chí | Kết quả |
|---|---:|
| Thiếu trường bắt buộc | 0 |
| Timestamp không hợp lệ | 0 |
| Thời lượng chuyến đi không hợp lệ | 0 |
| Giá trị member_casual không hợp lệ | 0 |
| Tọa độ NULL hoặc rỗng | 0 |
| Latitude ngoài phạm vi | 0 |
| Longitude ngoài phạm vi | 0 |
| Không chuyển đổi được tọa độ | 11,576 |

Có 11,576 bản ghi không chuyển đổi được tọa độ, cần loại khỏi dữ liệu sạch.

### 4.4. Làm sạch và lưu dữ liệu

Tạo bảng:

```sql
citibike.citibike_trips_cleaned
```

Các trường tọa độ được chuyển từ `STRING` sang `DOUBLE`.

Áp dụng các điều kiện lọc đã kiểm tra ở mục 4.3.

Dữ liệu sạch được lưu tại:

```text
/processed/citibike/hive_cleaned
```

Job xử lý Hive:

```text
job_1796809445338_0007
```

Trạng thái: `SUCCESS`.

Kiểm tra kết quả:

```sql
SELECT COUNT(*)
FROM citibike.citibike_trips_cleaned;
```

Kết quả:

```text
3998010
```

## 5. Xử lý dữ liệu bằng Apache Pig

### 5.1. Xây dựng Pig script

File xử lý chính:

```text
scripts/pig/citibike_clean.pig
```

Pig đọc dữ liệu từ:

```text
/raw/citibike/sqoop/lan_20261209_175245/part-m-00000
```

Các bước xử lý:

1. LOAD dữ liệu bằng `PigStorage('\t')`.
2. Khai báo 13 trường dữ liệu kiểu `chararray`.
3. Chuyển đổi các trường tọa độ sang kiểu `double`.
4. Kiểm tra các trường bắt buộc.
5. Kiểm tra định dạng timestamp bằng `ToDate()`.
6. Kiểm tra thời gian kết thúc lớn hơn thời gian bắt đầu.
7. Kiểm tra loại thành viên.
8. Kiểm tra tọa độ và phạm vi hợp lệ.
9. STORE dữ liệu đã lọc lên HDFS.

### 5.2. Chạy Pig script

Copy script vào container:

```powershell
docker cp .\scripts\pig\citibike_clean.pig hadoop-node:/tmp/citibike_clean.pig
```

Thực thi:

```powershell
docker exec hadoop-node pig -x mapreduce /tmp/citibike_clean.pig
```

Thông tin job:

```text
job_1796809445338_0009
```

- Số map: 6.
- Reduce: 0.
- Kiểu xử lý: MAP_ONLY.
- Trạng thái: `Success!`

### 5.3. Kiểm tra kết quả Pig

Đường dẫn dữ liệu đầu ra:

```text
/processed/citibike/pig_cleaned
```

Kiểm tra số lượng bản ghi độc lập bằng HDFS:

```powershell
docker exec hadoop-node bash -c "hdfs dfs -cat '/processed/citibike/pig_cleaned/part-m-*' | wc -l"
```

Kết quả:

```text
3998010
```

Dung lượng dữ liệu đầu ra:

```text
745.9 M
```

Lưu ý: số lượng bản ghi trên được xác nhận bằng cách đọc các file kết quả trực tiếp từ HDFS, không sử dụng thống kê `Successfully read` của Pig.

### 5.4. Kiểm thử hành vi CAST tọa độ trong Pig 0.17

Nhóm thực hiện kiểm thử riêng bằng Pig 0.17 để xác minh cách chuyển đổi tọa độ từ `chararray` sang `double` và cách FILTER xử lý giá trị NULL.

**1. Tạo dữ liệu thử nghiệm**

File `scripts/pig/test_cast_input.txt`:

```text
valid,40.7128
empty,
invalid,abc
zero,0
negative,-73.9877
```

**2. Tạo script kiểm thử**

File `scripts/pig/test_cast_behavior.pig`:

```pig
raw = LOAD '/tmp/pig_cast_test.txt'
USING PigStorage(',')
AS (id:chararray, coord:chararray);

typed = FOREACH raw GENERATE
    id,
    coord,
    (double)coord AS converted;

filtered = FILTER typed BY
    converted IS NOT NULL AND
    converted >= -90 AND
    converted <= 90;

DUMP filtered;
```

**3. Đưa dữ liệu và script vào môi trường Hadoop**

Chạy tại thư mục gốc repository trên PowerShell:

```powershell
docker cp .\scripts\pig\test_cast_input.txt hadoop-node:/tmp/pig_cast_test.txt
```

```powershell
docker exec hadoop-node hdfs dfs -put -f /tmp/pig_cast_test.txt /tmp/pig_cast_test.txt
```

```powershell
docker cp .\scripts\pig\test_cast_behavior.pig hadoop-node:/tmp/test_cast_behavior.pig
```

**4. Chạy kiểm thử**

```powershell
docker exec hadoop-node pig -x mapreduce /tmp/test_cast_behavior.pig
```

**5. Kết quả thực nghiệm**

Kết quả CAST trước khi FILTER:

| ID | Giá trị đầu vào | Kết quả CAST |
|---|---|---|
| valid | 40.7128 | 40.7128 |
| empty | Chuỗi rỗng | NULL |
| invalid | abc | NULL |
| zero | 0 | 0.0 |
| negative | -73.9877 | -73.9877 |

Kết quả sau FILTER:

```text
(valid,40.7128,40.7128)
(zero,0,0.0)
(negative,-73.9877,-73.9877)
```

**Kết luận:** Trong phép thử với Pig 0.17, chuỗi rỗng và chuỗi không phải số được CAST thành NULL. Điều kiện `IS NOT NULL` kết hợp với kiểm tra phạm vi tọa độ đã loại bỏ các bản ghi không hợp lệ. Giá trị 0 và số âm hợp lệ vẫn được giữ lại.

**Minh chứng:** `images/21-pig-cast-null-filter-test.png`.

*Lưu ý: Đây là kiểm thử độc lập trên dữ liệu mẫu, không phải phép đo lại toàn bộ dữ liệu Citi Bike. Các file kiểm thử được lưu trong `scripts/pig/` để có thể chạy lại.*
## 6. Đối chiếu kết quả Hive và Pig

| Nội dung | Số lượng |
|---|---:|
| Dữ liệu đầu vào | 4,009,586 |
| Dữ liệu sạch bằng Hive | 3,998,010 |
| Dữ liệu sạch bằng Pig | 3,998,010 |
| Số bản ghi bị loại | 11,576 |
| Tỷ lệ dữ liệu giữ lại | 99.71% |

Công thức:

```text
Tỷ lệ giữ lại = 3,998,010 / 4,009,586 × 100
              ≈ 99.71%
```

Kết quả Hive và Pig có cùng số lượng bản ghi sau xử lý: **3,998,010**.

Điều này cho thấy hai quy trình xử lý đã cho kết quả thống nhất về số lượng bản ghi.
### Đối chiếu tập hợp ride_id giữa Hive và Pig

Ngoài việc so sánh tổng số bản ghi và số lượng theo loại xe, nhóm thực hiện đối chiếu trực tiếp tập hợp `ride_id` giữa hai kết quả Hive và Pig.

Quy trình thực hiện:
- Trích xuất trường `ride_id` từ bảng `citibike.citibike_trips_cleaned` của Hive.
- Trích xuất trường đầu tiên (`ride_id`) từ các file kết quả Pig tại `/processed/citibike/pig_cleaned/`.
- Sắp xếp hai danh sách theo thứ tự tăng dần.
- Sử dụng lệnh `fc.exe` trên Windows để so sánh hai file.

Kết quả:
- Hive: 3.998.010 `ride_id`.
- Pig: 3.998.010 `ride_id`.
- Kết quả so sánh: `FC: no differences encountered`.

Như vậy, hai hệ thống tạo ra cùng một tập hợp gồm 3.998.010 `ride_id`, không phát hiện ID bị thiếu hoặc thừa giữa hai kết quả.

**Lưu ý:** Phép đối chiếu này xác nhận sự tương đồng về tập hợp `ride_id`, không khẳng định toàn bộ giá trị của 13 trường dữ liệu trên từng bản ghi giống nhau.

## 7. Cấu trúc dữ liệu trên HDFS

```text
/raw/citibike/
└── sqoop/
    └── lan_20261209_175245/
        └── part-m-00000

/processed/citibike/
├── hive_cleaned/
│   ├── part-*
│   └── _SUCCESS
└── pig_cleaned/
    ├── part-m-00000
    ├── part-m-00001
    ├── part-m-00002
    ├── part-m-00003
    ├── part-m-00004
    ├── part-m-00005
    └── _SUCCESS
```

## 8. Ảnh minh chứng

Các ảnh minh chứng được lưu trong thư mục:

```text
docs/setup-part3/images/
```

### 8.1. Kết quả xử lý Hive

- `08-citibike-hive-count-results(1).png`
- `08-citibike-hive-count-results(2).png`

### 8.2. Pig script

- `09-citibike-pig-script(1).png`
- `09-citibike-pig-script(2).png`

### 8.3. Kết quả xử lý Pig

- `10-citibike-pig-result.png`


### 8.4. Phân tích số chuyến theo thời gian

- `11-time_analysis(1).png`
- `11-time_analysis(2).png`
- `11-time_analysis(3).png`

### 8.5. Phân tích loại xe và nhóm người dùng

- `12-pig-bike-type-analysis.png` – Kết quả phân tích loại xe bằng Pig.
- `13-hive-bike-type-analysis.png` – Kết quả phân tích loại xe bằng Hive.
- `14-hive-user-type-analysis.png` – Kết quả phân tích nhóm người dùng bằng Hive.

### 8.6. Phân tích trạm và cặp trạm

- `15-hive-top-stations(1).png`
- `15-hive-top-stations(2).png`
- `16-hive-station-pairs-analysis.png`

### 8.7. Kiểm tra cấu hình đường dẫn đầu vào

- `17-input-path-validation.png` – Kiểm tra đường dẫn đầu vào trên HDFS.
- `17-pig-input-path-validation.png` – Kiểm tra tham số đường dẫn đầu vào khi chạy Pig.



### 8.8. Thiết lập và kiểm tra môi trường Hadoop, HDFS và Hive

- `01-hadoop-ready.png` – Trạng thái môi trường Hadoop.
- `02-hdfs-check.png` – Kiểm tra HDFS.
- `03-hive-metastore-schematool.png` – Kiểm tra Hive Metastore.
- `03-hive-version.png` – Phiên bản Hive.
- `04-hive-show-databases.png` – Kiểm tra cơ sở dữ liệu Hive.
- `04-hive-table-create-insert-select.png` – Tạo bảng và thao tác dữ liệu Hive.
- `05-hive-hdfs-storage-verification.png` – Kiểm tra dữ liệu Hive trên HDFS.

### 8.9. Kiểm tra thao tác đọc và lọc dữ liệu bằng Pig

- `06-pig-script-hdfs-read.png` – Đọc dữ liệu từ HDFS bằng Pig.
- `07-pig-filter-operation.png` – Thao tác lọc dữ liệu bằng Pig.

### 8.10. Chạy lại Hive và Pig với đường dẫn đầu vào cấu hình

- 18-hive-configured-input-path.png – Chạy lại Hive với tham số INPUT_HDFS_PATH, kết quả Job SUCCESS.
- 19-pig-configured-input-path.png – Chạy lại Pig với tham số INPUT_HDFS_PATH, kết quả Success.

Cả hai công cụ đều xử lý thành công 3,998,010 bản ghi.
### 8.11. Kiểm chứng đối chiếu Hive/Pig và hành vi CAST trong Pig

- `20-hive-pig-ride-id-comparison.png` – Đối chiếu danh sách `ride_id` giữa Hive và Pig bằng `fc.exe`, kết quả không có khác biệt.
- `21-pig-cast-null-filter-test.png` – Kiểm thử CAST chuỗi rỗng, chuỗi không hợp lệ thành NULL và FILTER loại bỏ các bản ghi không hợp lệ trong Pig 0.17.

## 9. Cấu hình đường dẫn đầu vào

Đường dẫn HDFS đầu vào được quản lý tập trung tại file `config/part3_paths.properties`.

Nội dung hiện tại:

```properties
INPUT_HDFS_PATH=/raw/citibike/sqoop/lan_20261209_175245
```

Khi chuyển sang môi trường khác, cần thay giá trị `INPUT_HDFS_PATH` bằng thư mục HDFS thực tế chứa file `part-m-00000` sau khi import bằng Sqoop.

Hive nhận biến qua `--hivevar`, Pig nhận biến qua `-param`. Hai script sử dụng biến này thay vì cố định đường dẫn import của một máy cụ thể.

## 10. Hướng dẫn chạy lại Hive và Pig

### 10.1. Chuẩn bị đường dẫn đầu vào

Đọc đường dẫn HDFS từ file cấu hình:

```powershell
$inputPath = (Get-Content .\config\part3_paths.properties |
    Where-Object { $_ -match '^INPUT_HDFS_PATH=' }) -replace '^INPUT_HDFS_PATH=', ''
```

Kiểm tra dữ liệu đầu vào:

```powershell
docker exec hadoop-node hdfs dfs -ls $inputPath
```

Đảm bảo thư mục chứa file `part-m-00000`.

### 10.2. Chạy lại Hive

Copy script mới nhất vào container:

```powershell
docker cp .\scripts\hive\citibike_clean.hql hadoop-node:/tmp/citibike_clean.hql
```

Chạy Hive:

```powershell
docker exec hadoop-node hive --hivevar INPUT_HDFS_PATH=$inputPath -f /tmp/citibike_clean.hql
```

Hive sử dụng `INSERT OVERWRITE` để ghi đè dữ liệu tại bảng đích. Script cập nhật LOCATION của bảng raw theo đường dẫn đầu vào hiện tại.

### 10.3. Chạy lại Pig

Copy script mới nhất vào container:

```powershell
docker cp .\scripts\pig\citibike_clean.pig hadoop-node:/tmp/citibike_clean.pig
```

Kiểm tra thư mục output:

```powershell
docker exec hadoop-node hdfs dfs -ls /processed/citibike/pig_cleaned
```

Nếu output cũ tồn tại, chỉ xóa khi đã xác nhận không cần giữ lại:

```powershell
docker exec hadoop-node hdfs dfs -rm -r /processed/citibike/pig_cleaned
```

Chạy Pig:

```powershell
docker exec hadoop-node pig -x mapreduce -param INPUT_HDFS_PATH=$inputPath /tmp/citibike_clean.pig
```

Pig sử dụng `STORE`, do đó thư mục output phải chưa tồn tại trước khi chạy.

### 10.4. Kiểm tra kết quả

Kiểm tra số bản ghi Hive:

```powershell
docker exec hadoop-node hive -e "SELECT COUNT(*) FROM citibike.citibike_trips_cleaned;"
```

Kiểm tra số bản ghi Pig:

```powershell
docker exec hadoop-node bash -c "hdfs dfs -cat '/processed/citibike/pig_cleaned/part-m-*' | wc -l"
```

Kết quả của cả hai công cụ trong lần chạy kiểm chứng: `3,998,010` bản ghi.

Không xóa thư mục dữ liệu raw đầu vào.
## 11. Phân tích dữ liệu Citi Bike

Các phân tích dưới đây được thực hiện trên tập dữ liệu đã làm sạch gồm 3,998,010 chuyến đi. Phạm vi dữ liệu bao gồm 61 ngày, từ 31/12/2023 đến hết tháng 02/2024.

### 11.1. Phân tích số chuyến theo thời gian

**Mục tiêu:** Xác định mức độ sử dụng dịch vụ theo tháng, ngày và giờ trong ngày.

**Script:** `scripts/hive/analysis/01_time_analysis.hql`.

**Kết quả theo tháng:**

| Tháng | Số chuyến |
|---|---:|
| 12/2023 | 365 |
| 01/2024 | 1,881,827 |
| 02/2024 | 2,115,818 |

Tháng 12/2023 chỉ có dữ liệu ngày 31/12 nên không thể so sánh trực tiếp với hai tháng đầy đủ.

**Kết quả theo ngày:**

- Có dữ liệu trong 61 ngày.
- Ngày có số chuyến cao nhất trong các ngày đầy đủ là 09/02/2024, với 96,995 chuyến.

**Kết quả theo giờ:**

- Cao nhất: 17:00, với 365,126 chuyến.
- Tiếp theo: 18:00 với 323,682 chuyến và 16:00 với 309,772 chuyến.
- Thấp nhất: 03:00, với 11,854 chuyến.

**Nhận xét:** Lượng chuyến tập trung nhiều vào buổi chiều, đặc biệt trong khoảng 16:00–18:00. Khung giờ rạng sáng có lượng chuyến thấp hơn đáng kể.

**Giới hạn:** Đây là thống kê trên khoảng thời gian dữ liệu được cung cấp, không đại diện cho toàn bộ năm hoặc mọi mùa trong năm. Số liệu theo giờ được tổng hợp theo giờ trong ngày, không phân biệt ngày làm việc và ngày nghỉ.

### 11.2. Phân tích mức độ sử dụng theo loại xe

**Mục tiêu:** Thống kê số chuyến và tỷ lệ sử dụng của từng loại xe.

**Scripts:**

- Hive: `scripts/hive/analysis/02_bike_type_analysis.hql`.
- Pig: `scripts/pig/analysis/02_bike_type_analysis.pig`.

**Kết quả:**

| Loại xe | Số chuyến | Tỷ lệ |
|---|---:|---:|
| electric_bike | 2,571,945 | 64.33% |
| classic_bike | 1,426,065 | 35.67% |

**Đối chiếu:** Hive và Pig cho kết quả số chuyến trùng khớp ở cả hai loại xe.

**Nhận xét:** Electric bike chiếm tỷ lệ 64.33%, cao hơn classic bike (35.67%), tương đương khoảng 1.8 lần số chuyến.

**Giới hạn:** Kết quả phản ánh số chuyến trong tập dữ liệu đang xét, không đủ để kết luận nguyên nhân người dùng lựa chọn từng loại xe.

### 11.3. Phân tích nhóm người sử dụng dịch vụ

**Mục tiêu:** So sánh số chuyến và thời lượng chuyến đi giữa hai nhóm Member và Casual.

**Script:** `scripts/hive/analysis/03_user_type_analysis.hql`.

**Kết quả:**

| Nhóm người dùng | Số chuyến | Tỷ lệ | Thời lượng TB (giây) |
|---|---:|---:|---:|
| member | 3,539,896 | 88.54% | 616.36 |
| casual | 458,114 | 11.46% | 972.98 |

**Nhận xét:** Member chiếm phần lớn số chuyến, với 88.54%. Tuy nhiên, thời lượng chuyến trung bình của Casual khoảng 972.98 giây (16 phút 13 giây), cao hơn Member với 616.36 giây (10 phút 16 giây).

**Giới hạn:** Thời lượng trung bình chỉ phản ánh sự khác biệt trong tập dữ liệu hiện tại, không chứng minh nguyên nhân hành vi hoặc mục đích sử dụng của hai nhóm. Phân tích này được thực hiện bằng Hive.

### 11.4. Phân tích các trạm bắt đầu và kết thúc phổ biến

**Mục tiêu:** Xác định 10 trạm có số lượt bắt đầu và kết thúc chuyến cao nhất.

**Script:** `scripts/hive/analysis/04_station_analysis.hql`.

**Kết quả Top 10:**

| Hạng | Trạm | Lượt bắt đầu | Lượt kết thúc |
|---:|---|---:|---:|
| 1 | W 21 St & 6 Ave | 17,871 | 17,916 |
| 2 | 1 Ave & E 68 St | 13,915 | 13,996 |
| 3 | 8 Ave & W 31 St | 13,739 | 13,726 |
| 4 | Lafayette St & E 8 St | 13,032 | 13,150 |
| 5 | W 31 St & 7 Ave | 12,625 | 12,696 |
| 6 | Broadway & W 25 St | 12,612 | 12,672 |
| 7 | Ave A & E 14 St | 12,498 | 12,492 |
| 8 | E 33 St & 1 Ave | 11,891 | 11,927 |
| 9 | W 41 St & 8 Ave | 11,636 | 11,728 |
| 10 | University Pl & E 14 St | 11,298 | 11,610 |

**Nhận xét:** W 21 St & 6 Ave đứng đầu cả hai danh sách, cho thấy đây là trạm có lưu lượng bắt đầu và kết thúc chuyến cao nhất trong tập dữ liệu. Top 10 trạm bắt đầu và kết thúc có cùng danh sách và thứ tự.

**Giới hạn:** Số lượt được tính theo mã và tên trạm trong dữ liệu. Kết quả không thể hiện sức chứa, tình trạng xe tại trạm hoặc lưu lượng theo từng thời điểm.

### 11.5. Phân tích các cặp trạm và luồng di chuyển

**Mục tiêu:** Xác định các cặp trạm bắt đầu – kết thúc xuất hiện nhiều nhất, qua đó nhận diện những luồng di chuyển phổ biến trong dữ liệu.

**Script:** `scripts/hive/analysis/05_station_pairs_analysis.hql`.

**Kết quả Top 5:**

| Trạm bắt đầu | Trạm kết thúc | Số chuyến |
|---|---|---:|
| Central Park S & 6 Ave | Central Park S & 6 Ave | 888 |
| 1 Ave & E 62 St | 1 Ave & E 68 St | 844 |
| E 48 St & 5 Ave | W 41 St & 8 Ave | 778 |
| W 21 St & 6 Ave | 9 Ave & W 22 St | 770 |
| W 41 St & 8 Ave | E 48 St & 5 Ave | 724 |

**Nhận xét:** Cặp Central Park S & 6 Ave đến chính trạm này có 888 chuyến và đứng đầu kết quả. Một số cặp trạm khác thể hiện luồng di chuyển giữa các khu vực lân cận.

**Giới hạn:** Kết quả đếm số chuyến theo cặp trạm trong dữ liệu hiện có. Các chuyến có thông tin trạm thiếu hoặc không xác định có thể không được phản ánh đầy đủ. Đây không phải phân tích tuyến đường thực tế hoặc khoảng cách di chuyển.

### 11.6. Kiểm tra chất lượng dữ liệu sau làm sạch

**Mục tiêu:** Kiểm tra tính duy nhất của mã chuyến đi và phân bố thời lượng chuyến nhằm đánh giá chất lượng tập dữ liệu sau xử lý.

**Kết quả kiểm tra trùng lặp:**

| Chỉ tiêu | Kết quả |
|---|---:|
| Tổng số bản ghi | 3,998,010 |
| Số ride_id phân biệt | 3,998,010 |
| Số bản ghi trùng dư | 0 |

**Kết quả thống kê thời lượng:**

| Chỉ tiêu | Giá trị (giây) |
|---|---:|
| Nhỏ nhất | 61 |
| Lớn nhất | 90,030 |
| Trung bình | 657.22 |
| Trung vị (Median) | 469.52 |
| Phân vị 95% (P95) | 1,682.99 |

**Nhận xét:** Không phát hiện ride_id trùng trong tập dữ liệu sau làm sạch. Thời lượng trung bình là 657.22 giây, cao hơn trung vị 469.52 giây, cho thấy phân bố thời lượng có một số chuyến dài kéo giá trị trung bình lên.

Thời lượng lớn nhất là 90,030 giây (khoảng 25 giờ). Giá trị này được giữ lại theo quy tắc xử lý hiện tại; không tự đặt ngưỡng thời lượng tối đa khi chưa có căn cứ nghiệp vụ.

**Giới hạn:** Thống kê mô tả không tự xác định được các chuyến dài là lỗi hay chuyến đi hợp lệ. Cần có quy định nghiệp vụ hoặc nguồn đối chiếu trước khi quyết định loại bỏ.

### 11.7. Đối chiếu kết quả xử lý giữa Hive và Pig

**Mục tiêu:** Đánh giá mức độ nhất quán giữa hai công cụ xử lý dữ liệu Hive và Pig thông qua số lượng bản ghi sau làm sạch và kết quả phân loại loại xe.

**1. Đối chiếu tổng số bản ghi sau làm sạch**

| Công cụ | Số bản ghi |
|---|---:|
| Hive | 3,998,010 |
| Pig | 3,998,010 |

Hai công cụ cho kết quả cùng tổng số bản ghi sau làm sạch.

**2. Đối chiếu theo loại xe**

| Loại xe | Hive | Pig |
|---|---:|---:|
| electric_bike | 2,571,945 | 2,571,945 |
| classic_bike | 1,426,065 | 1,426,065 |
| Tổng cộng | 3,998,010 | 3,998,010 |

Kết quả phân nhóm theo loại xe giữa Hive và Pig trùng khớp ở cả hai nhóm.

**3. Đối chiếu logic làm sạch**

Hai script cùng kiểm tra mã chuyến đi, loại xe, thời gian bắt đầu và kết thúc, thứ tự thời gian, loại người dùng và tính hợp lệ của bốn tọa độ địa lý.

- Hive sử dụng CAST để chuyển tọa độ sang DOUBLE và unix_timestamp để kiểm tra thời gian.
- Pig sử dụng phép ép kiểu (double) và hàm ToDate để chuyển đổi, kiểm tra dữ liệu.
- Cả hai script đều không yêu cầu tên trạm và mã trạm bắt buộc phải có giá trị.

**4. Nhận xét và giới hạn**

Kết quả tổng số bản ghi và phân nhóm loại xe trùng khớp cho thấy hai quy trình có mức độ nhất quán tốt trên các chỉ tiêu đã đối chiếu.

Tuy nhiên, hai công cụ sử dụng các hàm chuyển đổi dữ liệu khác nhau. Việc cùng số lượng bản ghi đầu ra không chứng minh từng bản ghi trong hai tập kết quả hoàn toàn giống nhau. Báo cáo hiện chưa thực hiện đối chiếu toàn bộ từng dòng giữa hai tập dữ liệu.

Các phân tích về thời gian, người dùng, trạm và cặp trạm được thực hiện bằng Hive; không xem đây là các chỉ tiêu đã được đối chiếu độc lập với Pig.

## 12. Kết luận
Hoàn thành quá trình xử lý và làm sạch dữ liệu Citi Bike bằng Apache Hive và Apache Pig.

Dữ liệu đầu vào gồm 4,009,586 bản ghi. Sau khi áp dụng các điều kiện kiểm tra và làm sạch, còn lại 3,998,010 bản ghi hợp lệ, loại bỏ 11,576 bản ghi có tọa độ không hợp lệ.

Hai công cụ Hive và Pig cho kết quả cùng số lượng bản ghi sau xử lý. Dữ liệu sạch đã được lưu trên HDFS tại hai đường dẫn riêng biệt:

- `/processed/citibike/hive_cleaned`
- `/processed/citibike/pig_cleaned`

Phần 3 hoàn thành và sẵn sàng cho các bước tiếp theo của dự án BigDataLab.