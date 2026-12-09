# Phần 1 – Lưu trữ dữ liệu Citi Bike trên HDFS

**Người thực hiện ban đầu:** Đào Duy Quang  
**Phạm vi dữ liệu:** Tháng 01 và tháng 02 năm 2024.

## 1. Mục tiêu

Lưu trữ dữ liệu Citi Bike dạng CSV vào HDFS để cung cấp dữ liệu nguồn cho các bước xử lý tiếp theo của dự án BigDataLab – Citi Bike.

Mục tiêu thực hiện:

- Chuẩn bị 5 file CSV dữ liệu Citi Bike.
- Kiểm tra môi trường Hadoop và trạng thái HDFS.
- Tạo thư mục lưu trữ dữ liệu nguồn trên HDFS.
- Đưa 5 file CSV vào HDFS.
- Kiểm tra kết quả lưu trữ.

## 2. Môi trường thực hiện

| Thành phần     | Phiên bản / cấu hình                      |
| -------------- | ----------------------------------------- |
| Hệ điều hành   | Windows                                   |
| Terminal       | Windows PowerShell                        |
| Container      | Docker                                    |
| Hadoop         | 3.3.6                                     |
| HDFS container | `hadoop-node`                             |
| HDFS NameNode  | `hdfs://localhost:9000` (trong container) |

Lưu ý: Môi trường Hadoop 3.3.6 là môi trường Docker hiện tại của nhóm, tương đương về mục đích thực hành với yêu cầu Hadoop 3.x trong đề bài, không phải HDP 2.6.5 nguyên bản.

## 3. Chuẩn bị dữ liệu

### 3.1. Chuẩn bị 5 file CSV

Dữ liệu được sử dụng gồm:

| STT | Tên file                         |
| --- | -------------------------------- |
| 1   | `202401-citibike-tripdata_1.csv` |
| 2   | `202401-citibike-tripdata_2.csv` |
| 3   | `202402-citibike-tripdata_1.csv` |
| 4   | `202402-citibike-tripdata_2.csv` |
| 5   | `202402-citibike-tripdata_3.csv` |

Các file CSV cần được tải từ nguồn dữ liệu Citi Bike đã thống nhất trong nhóm và giải nén từ các gói ZIP trước khi thực hiện. **Nguồn tải chính xác và tên các gói ZIP cần được bổ sung, kiểm tra trước khi công bố hướng dẫn cho người mới.** Không commit các file dữ liệu lớn vào Git.

### 3.2. Khai báo thư mục dữ liệu

Người dùng có thể lưu dữ liệu ở bất kỳ thư mục nào trên máy cá nhân.

Ví dụ:

```powershell
$CitiBikeDataDir = "F:\DockerData\BigDataLab\datasets\raw"  # Ví dụ trên máy tích hợp; đổi theo máy bạn
```

Kiểm tra các file CSV:

```powershell
Get-ChildItem $CitiBikeDataDir -Filter "*.csv"
```

Kiểm tra đủ 5 file cần thiết:

```powershell
$CsvFiles = @(
    "202401-citibike-tripdata_1.csv",
    "202401-citibike-tripdata_2.csv",
    "202402-citibike-tripdata_1.csv",
    "202402-citibike-tripdata_2.csv",
    "202402-citibike-tripdata_3.csv"
)

foreach ($Name in $CsvFiles) {
    $Path = Join-Path $CitiBikeDataDir $Name

    if (!(Test-Path $Path)) {
        Write-Host "MISSING: $Name" -ForegroundColor Red
    }
    else {
        Write-Host "FOUND: $Name" -ForegroundColor Green
    }
}
```

Chỉ tiếp tục khi cả 5 file đều được tìm thấy. Kiểm tra dung lượng từng file:

```powershell
Get-ChildItem $CitiBikeDataDir -Filter "*.csv" |
    Select-Object Name, @{Name="SizeMiB";Expression={[math]::Round($_.Length / 1MB, 2)}}
```

Các giá trị dung lượng hiển thị ở đây tính theo **MiB** (1 MiB = 1.048.576 byte).

## 4. Kiểm tra và chuẩn bị HDFS

Mở PowerShell tại thư mục gốc repository, nơi chứa `docker-compose.yml`.

### 4.1. Kiểm tra container

```powershell
docker compose ps
```

Đảm bảo container `hadoop-node` đang hoạt động.

### 4.2. Kiểm tra HDFS

```powershell
docker exec hadoop-node hdfs dfsadmin -safemode get

docker exec hadoop-node hdfs dfsadmin -report
```

Yêu cầu:

- Safe mode is OFF.
- Có ít nhất một DataNode hoạt động.

### 4.3. Tạo thư mục lưu trữ

```powershell
docker exec hadoop-node hdfs dfs -mkdir -p /raw/citibike/source_csv
```

Kiểm tra:

```powershell
docker exec hadoop-node hdfs dfs -ls /raw/citibike
```

**Ảnh minh chứng:** `images/hdfs-setup.webp`

![Kiểm tra trạng thái HDFS và thư mục lưu trữ](images/hdfs-setup.webp)

## 5. Đưa dữ liệu vào HDFS

### 5.1. Sao chép CSV vào container

Tạo một thư mục tạm riêng trong container để tránh lẫn các file cũ:

```powershell
docker exec hadoop-node mkdir -p /tmp/citibike-upload
```

Sử dụng vòng lặp PowerShell để đưa cả 5 file vào container:

```powershell
foreach ($Name in $CsvFiles) {
    $Source = Join-Path $CitiBikeDataDir $Name
    if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
        throw "Missing input file: $Source"
    }

    docker cp "$Source" "hadoop-node:/tmp/citibike-upload/$Name"
    if ($LASTEXITCODE -ne 0) {
        throw "Copy failed: $Name"
    }
}
```

Kiểm tra đủ 5 file trong container:

```powershell
docker exec hadoop-node ls -lh /tmp/citibike-upload
```

### 5.2. Lưu dữ liệu vào HDFS

**Cách khuyến nghị:** Upload từng file bằng đường dẫn rõ ràng. Nếu file đã có trong HDFS, bỏ qua để tránh lỗi `File exists` và không vô tình ghi đè dữ liệu đã bàn giao.

```powershell
foreach ($Name in $CsvFiles) {
    $HdfsFile = "/raw/citibike/source_csv/$Name"
    docker exec hadoop-node hdfs dfs -test -e "$HdfsFile"

    if ($LASTEXITCODE -eq 0) {
        Write-Host "SKIPPED (exists): $Name" -ForegroundColor Yellow
        continue
    }

    docker exec hadoop-node hdfs dfs -put "/tmp/citibike-upload/$Name" "$HdfsFile"
    if ($LASTEXITCODE -ne 0) {
        throw "HDFS upload failed: $Name"
    }
    Write-Host "UPLOADED: $Name" -ForegroundColor Green
}
```

Nếu file đã tồn tại, **không tự kết luận nội dung trùng nhau** chỉ từ `SKIPPED`; phải kiểm tra kết quả và dung lượng tại Mục 6. Khi cần thay thế dữ liệu, xác minh phiên bản nguồn trước rồi mới chủ động ghi đè.

**Lưu ý PowerShell:** Không chạy trực tiếp `docker exec hadoop-node hdfs dfs -put /tmp/citibike-upload/*.csv ...` vì wildcard `*.csv` có thể không được shell trong container mở rộng. Nếu chọn lệnh gộp, phải chạy qua `bash -c`; vòng lặp ở trên dễ kiểm soát hơn.

Giải thích:

- `docker cp`: Sao chép file từ Windows vào container Hadoop.
- `hdfs dfs -put`: Đưa file từ container vào HDFS.
- `hdfs dfs -test -e`: Kiểm tra file đích đã tồn tại hay chưa.

## 6. Kiểm tra kết quả lưu trữ

### 6.1. Liệt kê dữ liệu trên HDFS

```powershell
docker exec hadoop-node hdfs dfs -ls -h /raw/citibike/source_csv/
```

Kết quả phải có đủ 5 file CSV.

### 6.2. Kiểm tra số lượng và dung lượng

```powershell
docker exec hadoop-node hdfs dfs -count /raw/citibike/source_csv/
```

Kiểm tra chi tiết từng file:

```powershell
foreach ($Name in $CsvFiles) {
    docker exec hadoop-node hdfs dfs -test -e "/raw/citibike/source_csv/$Name"

    if ($LASTEXITCODE -ne 0) {
        Write-Host "NOT FOUND: $Name" -ForegroundColor Red
    }
    else {
        Write-Host "VERIFIED: $Name" -ForegroundColor Green
    }
}
```

### 6.3. Kiểm tra đọc nội dung HDFS

Đọc hai dòng đầu của một file để xác nhận không chỉ tồn tại tên file mà còn đọc được nội dung:

```powershell
docker exec hadoop-node bash -c 'hdfs dfs -cat /raw/citibike/source_csv/202401-citibike-tripdata_1.csv | head -n 2'
```

Kiểm tra dung lượng và số file bằng `hdfs dfs -ls -h` và `hdfs dfs -count`. Nếu có thể, so sánh kích thước byte từng file HDFS với file nguồn để phát hiện tải lên thiếu dữ liệu.

### 6.4. Kết quả kiểm thử trên máy tích hợp (09/12/2026)

Các kết quả sau được xác nhận từ phiên kiểm thử trên máy người quản lý repo; ảnh mới cần lưu cùng tài liệu:

| File                           | Kích thước theo HDFS (MiB) |
| ------------------------------ | -------------------: |
| 202401-citibike-tripdata_1.csv |             186.3 MiB |
| 202401-citibike-tripdata_2.csv |             165.6 MiB |
| 202402-citibike-tripdata_1.csv |             186.6 MiB |
| 202402-citibike-tripdata_2.csv |             186.4 MiB |
| 202402-citibike-tripdata_3.csv |              22.6 MiB |

Kết quả thực nghiệm trên máy tích hợp: **5 file, 783.746.927 byte (khoảng 747,44 MiB)** trong `/raw/citibike/source_csv/`. Lệnh đọc dòng đầu của file CSV tháng 1 cũng đã trả về nội dung đúng.

Lưu ý: số liệu hiển thị bởi `hdfs dfs -ls -h` được làm tròn; giá trị byte lấy từ `hdfs dfs -count`. Dung lượng lớn hơn 500 MB theo yêu cầu đề bài.

**Ảnh thực nghiệm ban đầu của Quang:** `images/hdfs-sqoop.webp`

![Kết quả lưu trữ dữ liệu Citi Bike trên HDFS](images/hdfs-sqoop.webp)

**Minh chứng bổ sung cần lưu:** ảnh terminal chạy `hdfs dfs -ls -h` và `hdfs dfs -count` trên máy tích hợp. Hiện chưa nhúng ảnh mới cho tới khi file ảnh được chép vào thư mục `images/`.

## 7. Bàn giao dữ liệu cho Phần 3

Thư mục HDFS bàn giao:

```text
/raw/citibike/source_csv/
```

Các lưu ý khi tiếp nhận:

1. Có 5 file CSV thuộc tháng 01 và tháng 02 năm 2024.
2. Mỗi file CSV có dòng tiêu đề riêng.
3. Khi đọc đồng thời nhiều file, cần xử lý dòng tiêu đề để tránh đưa tiêu đề vào dữ liệu phân tích.
4. Thành viên Phần 3 cần kiểm tra schema và kiểu dữ liệu trước khi xử lý bằng Apache Pig và Apache Hive.
5. **Đường dẫn HDFS chỉ tồn tại trong môi trường Hadoop đang chạy**, không đồng bộ tự động sang máy của Thế. Khi Thế dùng máy riêng, cần thực hiện lại bước upload CSV hoặc nhận một file dữ liệu bàn giao riêng và đặt vào HDFS của máy đó. Không giả định clone Git sẽ mang theo dữ liệu HDFS.

## 8. Kết luận

Phần 1 thực hiện việc lưu trữ dữ liệu nguồn Citi Bike trên HDFS bằng Hadoop 3.3.6.

Kết quả mong đợi:

- 5 file CSV được lưu tại `/raw/citibike/source_csv/`.
- Có thể liệt kê và kiểm tra các file bằng lệnh HDFS.
- Dữ liệu sẵn sàng để chuyển giao cho công đoạn xử lý tiếp theo.
