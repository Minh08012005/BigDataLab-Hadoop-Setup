# Phần 1 – Lưu trữ dữ liệu Citi Bike trên HDFS

Người thực hiện: Đào Duy Quang. Phạm vi dữ liệu: tháng 1 và tháng 2 năm 2024.

## Mục đích và môi trường

Lưu nguyên các CSV để có thể đọc lại dữ liệu nguồn khi xử lý. Theo setup của nhóm, bài thực nghiệm dùng Hadoop 3.3.6 trong container `hadoop-node`, HDFS tại `hdfs://localhost:9000` khi truy cập từ trong container. Tên môi trường trong đề là HDP 2.6.5. Kết quả dưới đây được thu trên môi trường Docker của nhóm.

## Thực hiện tại Windows PowerShell

Năm CSV đã được chép ra khỏi các gói ZIP vào thư mục E:\CitiBike. Trong thư mục repo chứa docker-compose.yml, kiểm tra:

```powershell
docker compose ps
docker exec hadoop-node hdfs dfsadmin -safemode get
docker exec hadoop-node hdfs dfsadmin -report
docker exec hadoop-node hdfs dfs -mkdir -p /raw/citibike/source_csv
```

Kết quả: Safe mode is OFF, HDFS có 1 DataNode hoạt động. Trong lần đầu khởi động, script shell trên Windows có ký tự CRLF và container khởi động lại liên tục. Sau khi đổi file sang LF, container chạy được. Quy tắc dành cho scripts/start-hadoop.sh nằm trong .gitattributes.

![Safe mode và thư mục đích](images/hdfs-setup.webp)

Ví dụ hai lệnh đã dùng cho file tháng 2 phần 3:

```powershell
docker cp "E:\CitiBike\202402-citibike-tripdata_3.csv" hadoop-node:/tmp/
docker exec hadoop-node hdfs dfs -put /tmp/202402-citibike-tripdata_3.csv /raw/citibike/source_csv/
```

Lệnh đầu đưa file vào container. Lệnh thứ hai ghi file vào HDFS. Lặp lại với bốn file còn thiếu, sau đó liệt kê:

```powershell
docker exec hadoop-node hdfs dfs -ls -h /raw/citibike/source_csv/
```

## Kết quả và bàn giao

| File trong /raw/citibike/source_csv/ | Kích thước theo HDFS |
|---|---:|
| 202401-citibike-tripdata_1.csv | 186.3 M |
| 202401-citibike-tripdata_2.csv | 165.6 M |
| 202402-citibike-tripdata_1.csv | 186.5 M |
| 202402-citibike-tripdata_2.csv | 186.4 M |
| 202402-citibike-tripdata_3.csv | 22.6 M |

![Danh sách năm CSV và kết quả Sqoop trên HDFS](images/hdfs-sqoop.webp)

Kết quả Found 5 items xác nhận đủ 2 file tháng 1 và 3 file tháng 2. Mỗi CSV có dòng tiêu đề riêng. Khi đọc nhiều file ở Phần 3, cần xử lý tiêu đề của từng file. Đường dẫn thực nghiệm này cần được người quản lý xác nhận với thành viên Phần 3.
