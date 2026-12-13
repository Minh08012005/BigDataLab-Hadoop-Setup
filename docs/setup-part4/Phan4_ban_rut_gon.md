# PHẦN 4 – ĐIỀU PHỐI PIPELINE BẰNG APACHE AIRFLOW

## 1. Mục tiêu

Sử dụng Apache Airflow để tự động điều phối các công đoạn xử lý dữ liệu Citi Bike đã được xây dựng ở các phần trước. Trong phạm vi triển khai được giảng viên chấp thuận, nhóm sử dụng Airflow để thực hiện vai trò điều phối workflow.

Pipeline kết nối PostgreSQL với Hadoop, nhập dữ liệu bằng Sqoop, lưu trên HDFS, sau đó xử lý bằng Hive và Pig. Dữ liệu đã làm sạch bằng Hive tiếp tục được sử dụng cho năm truy vấn phân tích.

## 2. Kiến trúc workflow

DAG được triển khai có tên `citibike_hadoop_integration`. Airflow quản lý thứ tự thực hiện và trạng thái các task; các lệnh xử lý dữ liệu được thực thi trên container `hadoop-node` thông qua `SSHOperator` và Airflow Connection `hadoop_ssh`.

### 2.1. Sơ đồ phụ thuộc

```text
check_ssh_connection
        |
    check_hdfs
        |
   sqoop_import
      /      \
 hive_clean  pig_clean
      |
 hive_analysis
```

Hai nhánh `hive_clean` và `pig_clean` được thực hiện song song sau khi `sqoop_import` hoàn tất. `hive_analysis` chỉ phụ thuộc `hive_clean` vì năm truy vấn phân tích sử dụng dữ liệu đã làm sạch bằng Hive; task này không cần chờ nhánh Pig.

### 2.2. Luồng dữ liệu

```text
PostgreSQL
    |
  Sqoop
    |
 HDFS – dữ liệu raw
    |----------------------|
   Hive                   Pig
    |                      |
 HDFS / Hive table      HDFS – dữ liệu Pig đã làm sạch
    |
  Hive Analysis
  (5 truy vấn)
```

## 3. Vai trò của từng task

Các task trong DAG được thiết kế theo nguyên tắc: mỗi task đảm nhiệm một công việc rõ ràng, có đầu vào và kết quả đầu ra để Airflow quản lý.

### 3.1. `check_ssh_connection` – Kiểm tra kết nối SSH

- **Thành phần:** Airflow `SSHOperator`, connection `hadoop_ssh`, SSH Server trên `hadoop-node`.
- **Công việc:** Kết nối từ Airflow đến Hadoop và thực thi `whoami && hostname`.
- **Mục đích:** Xác nhận Airflow đăng nhập được vào đúng máy/container Hadoop bằng tài khoản thực thi.
- **Kết quả mong đợi:** Trả về tài khoản `airflow-runner` và hostname `hadoop-node`.

Task này là bước kiểm tra kết nối ban đầu, giúp phát hiện lỗi SSH trước khi chạy các công đoạn xử lý dữ liệu.

### 3.2. `check_hdfs` – Kiểm tra khả năng truy cập HDFS

- **Thành phần:** `SSHOperator`, Hadoop CLI và HDFS.
- **Công việc:** Thiết lập các biến môi trường cần thiết và thực thi `hdfs dfs -ls /` trên `hadoop-node`.
- **Mục đích:** Xác nhận người dùng thực thi có thể gọi lệnh Hadoop và truy cập HDFS.
- **Kết quả mong đợi:** Lệnh liệt kê thư mục gốc HDFS chạy thành công.

Task này kiểm tra điều kiện cần trước khi Sqoop ghi dữ liệu lên HDFS.

### 3.3. `sqoop_import` – Thu thập dữ liệu từ PostgreSQL vào HDFS

- **Thành phần:** Sqoop, PostgreSQL JDBC Driver, PostgreSQL và HDFS.
- **Nguồn dữ liệu:** Bảng `citibike_trips_lab` trong database `citibike`, tài khoản kết nối `student`.
- **Công việc:** Sqoop kết nối PostgreSQL qua JDBC, import dữ liệu và ghi dưới dạng text phân tách bằng tab vào thư mục HDFS riêng theo từng DAG Run: `/raw/citibike/sqoop/airflow_<RUN_ID>`.
- **Xác thực:** Mật khẩu được đọc từ file cấu hình riêng của tài khoản `airflow-runner`, không ghi trực tiếp trong mã DAG.
- **Kiểm tra đầu ra:** Task kiểm tra file `_SUCCESS`, liệt kê thư mục đích và đếm số dòng dữ liệu được import.

**Vai trò:** Tự động hóa bước thu thập dữ liệu từ hệ quản trị cơ sở dữ liệu quan hệ và đưa dữ liệu vào HDFS để các công cụ xử lý phía sau sử dụng.

Trong lần import đã được kiểm chứng trước đó, Sqoop ghi nhận **4.009.586 bản ghi**; kết quả này khớp với số bản ghi nguồn PostgreSQL đã kiểm tra.

### 3.4. `hive_clean` – Làm sạch dữ liệu bằng Hive

- **Thành phần:** Apache Hive, HiveQL, Hive Metastore và HDFS.
- **Đầu vào:** Thư mục HDFS do `sqoop_import` tạo trong DAG Run hiện tại.
- **Script:** `/opt/hive/scripts/citibike_clean.hql`.
- **Công việc:** Truyền đường dẫn đầu vào qua biến `INPUT_HDFS_PATH`, tạo/cập nhật bảng external chứa dữ liệu raw, kiểm tra các trường cần thiết, chuyển đổi tọa độ sang kiểu số và lọc các bản ghi không hợp lệ.
- **Đầu ra:** Bảng `citibike.citibike_trips_cleaned`, lưu dữ liệu tại `/processed/citibike/hive_cleaned`.

**Vai trò:** Tạo tập dữ liệu sạch bằng các câu lệnh HiveQL, làm đầu vào cho bước phân tích dữ liệu tiếp theo.

### 3.5. `pig_clean` – Làm sạch dữ liệu bằng Pig

- **Thành phần:** Apache Pig, Pig Latin và HDFS.
- **Đầu vào:** Cùng thư mục dữ liệu raw do `sqoop_import` tạo trong DAG Run hiện tại.
- **Script:** `/opt/pig/scripts/citibike_clean.pig`.
- **Công việc:** LOAD dữ liệu TSV, khai báo cấu trúc 13 trường, chuyển đổi tọa độ, lọc các bản ghi không hợp lệ và STORE kết quả lên HDFS.
- **Đầu ra:** `/processed/citibike/pig_cleaned/airflow_<RUN_ID>`.

**Vai trò:** Thực hiện quy trình làm sạch tương ứng bằng Pig Latin, qua đó duy trì nhánh xử lý độc lập với Hive và phục vụ việc đối chiếu kết quả giữa hai công cụ.

Task `pig_clean` chạy song song với `hive_clean` vì cả hai cùng sử dụng dữ liệu raw từ Sqoop nhưng tạo ra hai bộ kết quả riêng.

### 3.6. `hive_analysis` – Phân tích dữ liệu bằng Hive

- **Thành phần:** Apache Hive, HiveQL và năm file truy vấn phân tích.
- **Đầu vào:** Bảng `citibike.citibike_trips_cleaned` do `hive_clean` tạo.
- **Thư mục script:** `/opt/hive/scripts/analysis/`.
- **Công việc:** Task lần lượt kiểm tra và thực thi năm file HQL bằng lệnh `hive -f`.

Năm nội dung phân tích gồm:

| File truy vấn | Nội dung |
|---|---|
| `01_time_analysis.hql` | Thống kê số chuyến theo tháng, ngày và giờ |
| `02_bike_type_analysis.hql` | Phân tích mức độ sử dụng theo loại xe |
| `03_user_type_analysis.hql` | Phân tích nhóm người dùng Member và Casual |
| `04_station_analysis.hql` | Thống kê các trạm bắt đầu và kết thúc phổ biến |
| `05_station_pairs_analysis.hql` | Phân tích các cặp trạm bắt đầu – kết thúc |

**Vai trò:** Tập trung năm truy vấn phân tích vào một task Airflow, giúp workflow gọn hơn thay vì tạo năm task riêng biệt. Airflow theo dõi trạng thái thực thi chung của nhóm truy vấn này thông qua task `hive_analysis`.

Task `hive_analysis` được đặt sau `hive_clean`, không phụ thuộc `pig_clean`, vì các truy vấn này sử dụng bảng kết quả của Hive.

## 4. Kết quả thực nghiệm

DAG đã được kích hoạt trên giao diện Airflow. Ảnh Graph của lần chạy phiên bản v11 cho thấy:

- `check_ssh_connection`: Success.
- `check_hdfs`: Success.
- `sqoop_import`: Success.
- `hive_clean`: Success.
- `pig_clean`: Success.
- `hive_analysis`: đang Running tại thời điểm chụp ảnh.

Như vậy, tại thời điểm ghi nhận, các task kết nối, kiểm tra HDFS, import dữ liệu và hai nhánh làm sạch đã hoàn thành. Task phân tích Hive đang được thực thi; chỉ kết luận DAG Run hoàn tất thành công sau khi `hive_analysis` chuyển sang trạng thái `Success` và DAG Run hiển thị `Success`.

**Minh chứng nên đưa vào báo cáo:**

1. Ảnh Graph DAG phiên bản mới (v11), thể hiện đầy đủ các task và quan hệ phụ thuộc. Nên lưu ảnh này trong thư mục `images/` của tài liệu để chèn vào báo cáo.
2. Ảnh Task Instances cho thấy trạng thái từng task sau khi DAG Run kết thúc.
3. Log `sqoop_import` và kết quả kiểm tra thư mục HDFS có `_SUCCESS` cùng file dữ liệu.
4. Log hoặc kết quả đầu ra của `hive_analysis`, thể hiện năm file HQL được thực thi.

## 5. Nhận xét

Workflow đã tổ chức được các công đoạn chính của pipeline Citi Bike: kiểm tra kết nối, kiểm tra HDFS, thu thập dữ liệu bằng Sqoop, làm sạch song song bằng Hive và Pig, sau đó phân tích dữ liệu sạch bằng Hive.

Việc sử dụng Airflow giúp quản lý thứ tự thực hiện, quan hệ phụ thuộc và trạng thái của từng công đoạn trên cùng một giao diện. Mỗi task có nhiệm vụ riêng, thuận tiện cho việc theo dõi, phát hiện và xử lý lỗi.

Nhóm không tạo thêm task `compare_hive_pig` trong DAG hiện tại. Việc đối chiếu kết quả Hive và Pig đã được trình bày trong Phần 3; do đó, task so sánh tự động không phải thành phần bắt buộc để thể hiện luồng thu thập – lưu trữ – xử lý – phân tích của workflow này.

## 6. Kết luận

Nhóm đã xây dựng DAG `citibike_hadoop_integration` bằng Apache Airflow để điều phối các công đoạn từ PostgreSQL đến HDFS, xử lý dữ liệu bằng Hive và Pig, đồng thời thực hiện năm truy vấn phân tích bằng Hive. Workflow thể hiện rõ vai trò của từng task và quan hệ phụ thuộc giữa các công đoạn. Kết quả cuối cùng của DAG cần được xác nhận bằng trạng thái `Success` của `hive_analysis` và toàn bộ DAG Run.
