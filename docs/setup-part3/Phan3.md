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

## 9. Kết luận

Hoàn thành quá trình xử lý và làm sạch dữ liệu Citi Bike bằng Apache Hive và Apache Pig.

Dữ liệu đầu vào gồm 4,009,586 bản ghi. Sau khi áp dụng các điều kiện kiểm tra và làm sạch, còn lại 3,998,010 bản ghi hợp lệ, loại bỏ 11,576 bản ghi có tọa độ không hợp lệ.

Hai công cụ Hive và Pig cho kết quả cùng số lượng bản ghi sau xử lý. Dữ liệu sạch đã được lưu trên HDFS tại hai đường dẫn riêng biệt:

- `/processed/citibike/hive_cleaned`
- `/processed/citibike/pig_cleaned`

Phần 3 hoàn thành và sẵn sàng cho các bước tiếp theo của dự án BigDataLab.