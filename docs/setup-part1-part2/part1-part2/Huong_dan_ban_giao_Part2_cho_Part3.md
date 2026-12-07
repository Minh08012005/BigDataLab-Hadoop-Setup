# HƯỚNG DẪN BÀN GIAO DỮ LIỆU PART 2 CHO PART 3

**Dự án:** BigDataLab -- Citi Bike\
**Người bàn giao:** Đào Duy Quang\
**Mục đích:** Chuyển dữ liệu đầu ra của Part 2 cho thành viên thực hiện
Part 3, để họ tiếp tục xử lý bằng Apache Pig và Apache Hive trên máy
tính riêng mà không phải tải lại 5 CSV, tạo lại PostgreSQL nguồn hoặc
chạy lại Sqoop.

------------------------------------------------------------------------

## 1. Phạm vi bàn giao

Part 2 đã nhập dữ liệu Citi Bike từ PostgreSQL vào HDFS bằng Sqoop.

Thông tin dữ liệu đã kiểm chứng:

  --------------------------------------------------------------------------------
  Thuộc tính                          Giá trị
  ----------------------------------- --------------------------------------------
  PostgreSQL database nguồn           `citibike`

  Bảng nguồn                          `public.citibike_trips_lab`

  Số bản ghi                          `4.009.586`

  HDFS source directory               `/raw/citibike/sqoop/lan_20261207_112559/`

  File dữ liệu                        `part-m-00000`

  Định dạng                           TextFile

  Dấu phân cách trường                Tab (`\t`)

  Header                              Không có

  Số trường                           13

  Kích thước file đã xuất             `783.958.799` byte (xấp xỉ 747,6 MiB / 784
                                      MB theo cách hiển thị làm tròn)
  --------------------------------------------------------------------------------

**Lưu ý:** Đường dẫn HDFS ở trên thuộc Docker/HDFS trên máy người làm
Part 2. Nó không tự xuất hiện trên máy người làm Part 3 khi clone
repository. File dữ liệu được bàn giao riêng qua nơi lưu trữ dùng chung,
chẳng hạn Google Drive.

## 2. Cấu trúc 13 trường dữ liệu

Thứ tự trường trong file `part-m-00000`:

    STT Tên trường
  ----- ----------------------
      1 `ride_id`
      2 `rideable_type`
      3 `started_at`
      4 `ended_at`
      5 `start_station_name`
      6 `start_station_id`
      7 `end_station_name`
      8 `end_station_id`
      9 `start_lat`
     10 `start_lng`
     11 `end_lat`
     12 `end_lng`
     13 `member_casual`

Các trường trong bảng PostgreSQL nguồn được khai báo kiểu `text`. Khi
tạo schema cho Pig/Hive, người nhận cần giữ đúng thứ tự 13 trường và
kiểm tra kiểu dữ liệu phù hợp với mục đích xử lý.

## 3. Kiểm tra file trên máy người bàn giao

File đã được xuất khỏi HDFS và lưu tại:

``` text
C:\Users\DAO DUY QUANG\part-m-00000
```

Kết quả kiểm tra kích thước:

``` powershell
Get-Item "C:\Users\DAO DUY QUANG\part-m-00000" |
    Select-Object Name, Length
```

Kết quả thực tế:

``` text
Name          Length
----          ------
part-m-00000  783958799
```

## 4. Mã SHA256 để kiểm tra tính toàn vẹn

Mã SHA256 đã tính trên file gốc:

``` text
480F32D27A0180A53C1ADFD7763317E152C3BA585B8F123EDADDE9644D5037A1
```

Người nhận phải tính lại SHA256 sau khi tải file về. Chỉ tiếp tục sử
dụng file khi mã SHA256 trùng khớp hoàn toàn.

Lệnh kiểm tra trên Windows PowerShell:

``` powershell
Get-FileHash ".\part-m-00000" -Algorithm SHA256
```

## 5. Cách bàn giao file

1.  Tạo một thư mục chia sẻ, ví dụ `BigDataLab/Part2_Handoff`.
2.  Upload file `part-m-00000` vào thư mục đó.
3.  Chia sẻ quyền tải file cho thành viên làm Part 3.
4.  Gửi kèm mã SHA256 trong mục 4 của tài liệu này.


Tên file phải được giữ nguyên là `part-m-00000`.

## 6. Hướng dẫn người nhận đưa file vào HDFS trên máy riêng

### 6.1. Chuẩn bị môi trường

Người nhận cần có Docker Desktop hoạt động và container Hadoop của dự án
đã được khởi chạy. Repository cần được clone và setup theo tài liệu
chung của nhóm.

Kiểm tra container:

``` powershell
docker ps
```

Đảm bảo container Hadoop có tên `hadoop-node` đang ở trạng thái `Up`.

### 6.2. Kiểm tra file vừa tải

Mở PowerShell tại thư mục chứa file và chạy:

``` powershell
Get-FileHash ".\part-m-00000" -Algorithm SHA256
```

Đối chiếu với mã SHA256 đã cung cấp. Nếu không trùng, tải lại file và
kiểm tra trước khi tiếp tục.

### 6.3. Chép file từ Windows vào container Hadoop

Chạy tại PowerShell, thay đường dẫn nguồn nếu file nằm ở thư mục khác:

``` powershell
docker cp ".\part-m-00000" hadoop-node:/tmp/part-m-00000
```

### 6.4. Tạo thư mục đầu vào và đưa file lên HDFS

``` powershell
docker exec hadoop-node hdfs dfs -mkdir -p /raw/citibike/sqoop/handoff
```

``` powershell
docker exec hadoop-node hdfs dfs -put /tmp/part-m-00000 /raw/citibike/sqoop/handoff/
```

Nếu HDFS đã có file cùng tên, không tự ý ghi đè hoặc xóa dữ liệu. Kiểm
tra thư mục trước và thống nhất cách xử lý với nhóm.

### 6.5. Kiểm tra file trên HDFS

``` powershell
docker exec hadoop-node hdfs dfs -ls -h /raw/citibike/sqoop/handoff/
```

Kết quả cần có file:

``` text
/raw/citibike/sqoop/handoff/part-m-00000
```

Kiểm tra số dòng:

``` powershell
docker exec hadoop-node bash -o pipefail -c "hdfs dfs -cat /raw/citibike/sqoop/handoff/part-m-00000 | wc -l"
```

Kết quả mong đợi:

``` text
4009586
```

Nếu số dòng không khớp, dừng lại và kiểm tra file, không tiếp tục xử lý
trên dữ liệu chưa xác nhận.

## 7. Thông tin bàn giao cho Pig và Hive

Người nhận có thể sử dụng đường dẫn HDFS sau làm đầu vào:

``` text
/raw/citibike/sqoop/handoff/part-m-00000
```

Thông tin định dạng cần giữ:

-   TextFile.
-   Các trường phân cách bằng tab (`\t`).
-   Không có dòng header.
-   Thứ tự 13 trường như mục 2.
-   Dữ liệu nguồn gồm 4.009.586 dòng.

Khi khai báo schema trong Pig hoặc Hive, cần dùng đúng thứ tự trường.
Không giả định file có header. Cần kiểm tra cách xử lý giá trị rỗng và
kiểu dữ liệu, đặc biệt với các trường thời gian và tọa độ.

**Phân biệt hai đầu vào của Part 2:**

-   Dữ liệu chuyến đi từ Sqoop nằm dưới `/raw/citibike/sqoop/`.
-   Sự kiện log kiểm thử từ Flume nằm dưới `/raw/citibike/logs/`.

Hai nguồn này có mục đích và cấu trúc khác nhau. File `part-m-00000`
trong tài liệu này là dữ liệu chuyến đi Citi Bike; không cộng hoặc trộn
với log Flume khi thống kê số chuyến.

## 8. Những gì người nhận không cần làm lại

Nếu chỉ tiếp tục xử lý dữ liệu chuyến đi của Part 3 từ file bàn giao
này, người nhận không cần:

-   Tải lại 5 file CSV nguồn.
-   Tạo lại bảng PostgreSQL `public.citibike_trips_lab`.
-   Nạp lại dữ liệu CSV vào PostgreSQL.
-   Chạy lại Sqoop để tạo lại file dữ liệu chuyến đi.

Người nhận vẫn cần setup môi trường Hadoop/Pig/Hive theo cấu hình và
hướng dẫn chung của nhóm. Việc tạo Hive Database, Hive Table và chạy
Pig/Hive thuộc phạm vi triển khai Part 3.

## 9. Checklist xác nhận bàn giao

### Người bàn giao

-   [x] Xuất file `part-m-00000` từ HDFS.
-   [x] Kiểm tra kích thước file: `783.958.799` byte.
-   [x] Tính mã SHA256.
-   [ ] Upload file lên thư mục chia sẻ của nhóm.
-   [ ] Gửi link file và mã SHA256 cho người nhận.

### Người nhận

-   [ ] Tải file `part-m-00000`.
-   [ ] Kiểm tra SHA256 trùng khớp.
-   [ ] Chép file vào container `hadoop-node`.
-   [ ] Đưa file lên HDFS.
-   [ ] Kiểm tra đúng đường dẫn, kích thước và số dòng.
-   [ ] Xác nhận đã nhận đủ đầu vào Part 2 để tiếp tục Part 3.

------------------------------------------------------------------------

**Kết luận:** Bàn giao Part 2 cho Part 3 bằng file dữ liệu HDFS đã xuất,
kèm schema, định dạng, đường dẫn và mã SHA256. Cách này giúp thành viên
làm Part 3 tiếp tục trên máy riêng mà không phải thực hiện lại bước thu
thập dữ liệu bằng PostgreSQL và Sqoop.
