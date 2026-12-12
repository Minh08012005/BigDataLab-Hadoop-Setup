# PHẦN 4 – ĐIỀU PHỐI WORKFLOW BẰNG APACHE AIRFLOW

**Dự án:** BigDataLab – Citi Bike Trip Data 2024  
**Người thực hiện:** Trương Quốc Anh  
**Hỗ trợ môi trường / Review:** Minh; Nhóm trưởng: Trường  
**Nhánh Git thực nghiệm:** `part4-airflow-dag`

---

## 5.2. Thiết kế workflow

### 5.2.1. Sơ đồ workflow

Workflow `citibike_part4_pipeline` được thiết kế để điều phối toàn bộ quy trình kiểm tra dữ liệu đầu vào, làm sạch và phân tích dữ liệu chuyến đi Citi Bike trên cụm Hadoop từ Apache Airflow. Pipeline bắt đầu từ thư mục dữ liệu raw trên HDFS đã được Sqoop import (khai báo qua biến `INPUT_HDFS_PATH` trong `config/part3_paths.properties`, giá trị thực nghiệm hiện tại là `/raw/citibike/sqoop/lan_20261210_181846`), sau đó chia thành hai nhánh làm sạch song song bằng Hive và Pig, và thực thi chuỗi phân tích Hive sau khi quá trình làm sạch Hive hoàn tất.

```text
[config/part3_paths.properties: INPUT_HDFS_PATH]
                      │
                      ▼
        ┌──────────────────────────┐
        │   validate_hdfs_input    │  (Kiểm tra _SUCCESS & danh sách file HDFS)
        └────────────┬─────────────┘
                     │
         ┌───────────┴───────────┐
         ▼                       ▼
┌─────────────────────┐ ┌─────────────────────┐
│  clean_citibike_hive│ │  clean_citibike_pig │  (Chạy song song từ INPUT_HDFS_PATH)
│  (Hive -hivevar)    │ │  (Pig -param)       │
└──────────┬──────────┘ └──────────┬──────────┘
           │                       │
           │                       ▼
           │          /processed/citibike/pig_cleaned
           ▼
┌─────────────────────┐
│ analyze_citibike_hive│  (Chạy scripts/hive/analysis/*.hql sau Hive clean)
└──────────┬──────────┘
           ▼
   Bảng & kết quả phân tích Hive
```

**Phạm vi và ranh giới luồng dữ liệu:**
* **Điểm bắt đầu workflow:** Bắt đầu từ dữ liệu HDFS raw đã được Sqoop import (`INPUT_HDFS_PATH`), không gộp bước Sqoop import từ PostgreSQL vào DAG này.
* **Luồng Flume độc lập:** Thành phần Flume thu thập log/event vào `/raw/citibike/logs/` là luồng độc lập, không phải nguồn dữ liệu trip CSV và không được nối thành dependency bắt buộc của pipeline phân tích.

### 5.2.2. Trình tự thực hiện, phụ thuộc, điều kiện chạy và xử lý lỗi

1. **Trình tự và quan hệ phụ thuộc (`validate_hdfs >> [clean_hive, clean_pig] >> analyze_hive`):**
   * **`validate_hdfs_input`:** Thực thi đầu tiên để xác nhận thư mục `$INPUT_HDFS_PATH` tồn tại, có marker `_SUCCESS` (`hdfs dfs -test -e "$INPUT_HDFS_PATH/_SUCCESS"`) và liệt kê dung lượng/tệp dữ liệu (`hdfs dfs -ls -h "$INPUT_HDFS_PATH"`).
   * **`clean_citibike_hive` và `clean_citibike_pig`:** Vì cả hai script làm sạch đều đọc trực tiếp từ dữ liệu raw và không phụ thuộc lẫn nhau, Airflow kích hoạt hai nhánh này chạy song song ngay sau khi `validate_hdfs_input` thành công.
   * **`analyze_citibike_hive`:** Phụ thuộc vào bước làm sạch Hive (`clean_citibike_hive`), chạy tuần tự 5 script phân tích trong thư mục `/opt/citibike_part4/scripts/hive/analysis/*.hql` (`01_time_analysis.hql` đến `05_station_pairs_analysis.hql`).

2. **Điều kiện thực hiện:**
   * **Chế độ kích hoạt:** DAG sử dụng `schedule=None` và `catchup=False`, chạy theo hình thức kích hoạt thủ công (manual trigger) để kiểm soát thời điểm chạy và tài nguyên cụm Docker.
   * **Khởi tạo môi trường chuẩn hóa (`BASE_ENV`):** Mỗi task đều thiết lập `JAVA_HOME`, `HADOOP_HOME`, `HADOOP_CONF_DIR`, `HIVE_HOME`, `PIG_HOME`, `PATH`, chuẩn hóa ký tự xuống dòng CRLF (`sed -i 's/\r$//'`) cho `/opt/citibike_part4/part3_paths.properties`, nạp biến môi trường và kiểm tra `[ -n "$INPUT_HDFS_PATH" ]` trước khi chạy lệnh chính.

3. **Cơ chế retry, timeout và xử lý lỗi thực tế:**
   * **Cấu hình Airflow:** `default_args` đặt `retries=1`, `retry_delay=timedelta(minutes=2)`; từng `SSHOperator` đặt `cmd_timeout` phù hợp (`120` giây cho bước kiểm tra HDFS, `900` giây cho các bước xử lý MapReduce/Hive/Pig).
   * **Xử lý lỗi khi vận hành & chạy lại (rerun):**
     * *Dịch vụ SSH trên container Hadoop:* Sau khi khởi động lại máy chủ hoặc Docker container `hadoop-node`, tiến trình `sshd` cần được đảm bảo đang chạy (`service ssh start`) để Airflow Worker kết nối SSH thành công.
     * *Ghi đè dữ liệu đầu ra:* Hive sử dụng `INSERT OVERWRITE` nên có thể chạy lại trực tiếp trên dữ liệu cũ. Ngược lại, lệnh `STORE` của Apache Pig sẽ báo lỗi (`ERROR 6000`) nếu thư mục đích `/processed/citibike/pig_cleaned` đã tồn tại, do đó cần dọn thư mục output cũ của Pig trước khi kích hoạt lại pipeline.
     * *Tài nguyên YARN trên một node:* Khi chạy nhiều stage MapReduce nối tiếp trên một container `hadoop-node` duy nhất, các job sau có thể nằm ở trạng thái `ACCEPTED` trên YARN trong lúc chờ giải phóng container trước khi chuyển sang `RUNNING`.

---

## 5.3. Cấu hình Apache Airflow

### 5.3.1. Kiến trúc triển khai và cấu trúc thư mục

Môi trường Apache Airflow `3.1.3` được triển khai bằng Docker Compose với `CeleryExecutor`, sử dụng PostgreSQL `16` làm Metadata Database và Redis `7.2` làm message broker.

```text
BigDataLab-Hadoop-Setup/
├── airflow/
│   ├── config/                 # Cấu hình Airflow và SSH key mount vào worker
│   ├── dags/
│   │   ├── citibike_part4_pipeline.py       # DAG điều phối chính Part 4
│   │   ├── citibike_hadoop_integration.py   # DAG smoke test kết nối SSH/HDFS
│   │   └── test_airflow.py                  # DAG kiểm thử môi trường Airflow
│   ├── logs/                   # Log thực thi của các task
│   ├── plugins/
│   ├── .env                    # Biến môi trường local (không commit lên Git)
│   ├── .env.example            # Mẫu cấu hình biến môi trường
│   ├── docker-compose.yaml
│   └── docker-compose.override.yaml
├── config/
│   ├── part3_paths.properties  # Khai báo INPUT_HDFS_PATH hiện hành
│   ├── hive/hive-site.xml      # Cấu hình Hive Metastore & thực thi
│   └── flume/citibike-flume.conf
└── scripts/
    ├── hive/
    │   ├── citibike_clean.hql
    │   └── analysis/           # 01_time_analysis.hql .. 05_station_pairs_analysis.hql
    └── pig/
        └── citibike_clean.pig
```

Các dịch vụ chính chạy trong cụm Airflow Compose gồm: `postgres`, `redis`, `airflow-apiserver` (giao diện web tại `http://localhost:8080`), `airflow-scheduler`, `airflow-dag-processor`, `airflow-worker`, `airflow-triggerer` và container khởi tạo một lần `airflow-init`.

### 5.3.2. Khai báo DAG, kết nối SSH và truyền tham số

* **Kết nối Airflow – Hadoop (`hadoop_ssh`):**
  * Airflow giao tiếp với container `hadoop-node` thông qua mạng Docker dùng chung `bigdata-net` bằng `SSHOperator` (`airflow.providers.ssh.operators.ssh.SSHOperator`).
  * Thông tin kết nối `hadoop_ssh`: host `hadoop-node`, port `22`, user `airflow-runner`, xác thực bằng SSH private key đặt tại `/opt/airflow/config/ssh/airflow_hadoop_key` trong container worker.
* **Tham số hóa đường dẫn động (`INPUT_HDFS_PATH`):**
  * Đường dẫn dữ liệu đầu vào không hardcode trong DAG mà được đọc từ `part3_paths.properties` và truyền trực tiếp vào từng công cụ:
    * Hive: `hive -hivevar INPUT_HDFS_PATH="$INPUT_HDFS_PATH" -f /opt/citibike_part4/scripts/hive/citibike_clean.hql`
    * Pig: `pig -param INPUT_HDFS_PATH="$INPUT_HDFS_PATH" -f /opt/citibike_part4/scripts/pig/citibike_clean.pig`
  * Airflow chỉ điều phối lệnh và thu nhận trạng thái/log thực thi, không truyền tập dữ liệu lớn qua XCom.
* **Quản lý secrets:**
  * Giá trị `AIRFLOW_FERNET_KEY` được sinh riêng cho từng môi trường cá nhân và lưu trong `airflow/.env`. File `.env`, mật khẩu, Fernet key và SSH private key được loại trừ khỏi Git theo quy tắc bảo mật repository.

---

## 5.4. Triển khai và chạy workflow

Quy trình triển khai và vận hành thực tế gồm 4 bước:

1. **Khởi động và kiểm tra hạ tầng:**
   * Khởi chạy cụm Hadoop (`hadoop-node`) và cụm Airflow (`docker compose --env-file .\airflow\.env -f .\airflow\docker-compose.yaml -f .\airflow\docker-compose.override.yaml up -d`).
   * Xác minh các dịch vụ Airflow ở trạng thái `Up`/`Healthy`, `sshd` hoạt động trên `hadoop-node` và kết nối `hadoop_ssh` thông suốt.
2. **Đưa DAG vào hệ thống và kiểm tra parse:**
   * Đặt `citibike_part4_pipeline.py` vào thư mục `airflow/dags/`.
   * Truy cập giao diện Airflow UI (`http://localhost:8080`), xác nhận DAG `citibike_part4_pipeline` được `airflow-dag-processor` nhận diện đầy đủ 4 task và không phát sinh lỗi cú pháp hay import.
3. **Kích hoạt và theo dõi thực thi:**
   * Bật trạng thái Active cho DAG và bấm **Trigger DAG** chạy thủ công.
   * Theo dõi tiến trình từng task qua giao diện **Grid / Graph** và **Logs** trên Airflow UI, đồng thời giám sát các job MapReduce qua YARN (`yarn application -list` / `http://localhost:8088`).
4. **Kiểm tra dữ liệu đầu ra sau khi hoàn tất:**
   * Xác minh các tệp kết quả trên HDFS (`/processed/citibike/hive_cleaned` và `/processed/citibike/pig_cleaned`) cùng số lượng bản ghi trong các bảng Hive (`citibike.citibike_trips_raw` và `citibike.citibike_trips_cleaned`).

### Hướng dẫn chạy lại (Rerun) an toàn

Khi cần chạy lại DAG `citibike_part4_pipeline` trên cùng dữ liệu hoặc dữ liệu mới:

1. **Kiểm tra `sshd` trên `hadoop-node` (đặc biệt sau khi khởi động lại máy):**
   ```powershell
   docker exec hadoop-node service ssh status
   # Nếu chưa chạy:
   docker exec hadoop-node service ssh start
   ```
2. **Kiểm tra cấu hình `INPUT_HDFS_PATH` và xóa thư mục output cũ của Pig (không xóa `/raw/citibike/...`):**
   ```powershell
   docker exec hadoop-node sh -c 'export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/opt/java/openjdk/bin:/opt/hadoop/bin JAVA_HOME=/opt/java/openjdk HADOOP_HOME=/opt/hadoop; hdfs dfs -rm -r -f /processed/citibike/pig_cleaned'
   ```
3. **Trigger lại DAG `citibike_part4_pipeline` trên Airflow UI (`http://localhost:8080`).**

---

## 5.5. Kết quả thực thi

### 5.5.1. Trạng thái thực thi DAG và các task

Trong lần chạy kiểm chứng hoàn chỉnh ngày `2026-12-12` với đầu vào `INPUT_HDFS_PATH=/raw/citibike/sqoop/lan_20261210_181846`, DAG `citibike_part4_pipeline` đã hoàn tất thành công cả 4/4 task:

| Thứ tự | Task ID | Công cụ thực thi | Trạng thái | Ghi chú thực thi |
|---|---|---|---|---|
| 1 | `validate_hdfs_input` | HDFS CLI qua SSH | `success` | Xác nhận tồn tại `_SUCCESS` và dữ liệu tại `/raw/citibike/sqoop/lan_20261210_181846` |
| 2 | `clean_citibike_hive` | Apache Hive `3.1.3` | `success` | Nạp bảng raw và ghi dữ liệu sạch vào `citibike.citibike_trips_cleaned` |
| 3 | `clean_citibike_pig` | Apache Pig `0.17.0` | `success` | Thực thi `citibike_clean.pig` song song và xuất dữ liệu ra `/processed/citibike/pig_cleaned` |
| 4 | `analyze_citibike_hive` | Apache Hive `3.1.3` | `success` | Chạy tuần tự 5 truy vấn phân tích (`01_time_analysis.hql` đến `05_station_pairs_analysis.hql`) |

### 5.5.2. Kết quả kiểm chứng dữ liệu đầu ra

Sau khi toàn bộ DAG đạt trạng thái `success`, kiểm tra trực tiếp trên HDFS và Hive Metastore ghi nhận kết quả khớp hoàn toàn với số liệu baseline của dự án:

* **Bảng Hive `citibike.citibike_trips_raw`:** `4,009,586` bản ghi.
* **Bảng Hive `citibike.citibike_trips_cleaned`:** `3,998,010` bản ghi (loại bỏ `11,576` bản ghi không đạt điều kiện làm sạch).
* **Đầu ra Hive trên HDFS (`/processed/citibike/hive_cleaned`):** gồm 3 tệp dữ liệu (`000000_0`, `000001_0`, `000002_0`) được cập nhật lúc `2026-12-12 09:03`.
* **Đầu ra Pig trên HDFS (`/processed/citibike/pig_cleaned`):** gồm tệp marker `_SUCCESS` và 6 phân vùng dữ liệu (`part-m-00000` đến `part-m-00005`) được cập nhật lúc `2026-12-12 09:01`.
* **Kết quả phân tích Hive (`01`–`05`):** đầy đủ các chỉ tiêu tổng hợp theo thời gian (61 ngày từ `31/12/2023` đến `29/02/2024`), loại xe (`electric_bike` 64.33%, `classic_bike` 35.67%), nhóm người dùng (`member` 88.54%, `casual` 11.46%), top trạm và các cặp trạm phổ biến.

### 5.5.3. Danh mục ảnh minh chứng đính kèm báo cáo

* **Hình 5.1:** Giao diện danh sách DAG trên Airflow UI (`citibike_part4_pipeline` và `citibike_hadoop_integration`).
* **Hình 5.2:** Sơ đồ DAG Graph / Grid của `citibike_part4_pipeline` hiển thị cả 4 task ở trạng thái `success`.
* **Hình 5.3:** Log thực thi chi tiết của các task `validate_hdfs_input`, `clean_citibike_hive`, `clean_citibike_pig` và `analyze_citibike_hive`.
* **Hình 5.4:** Danh sách tệp đầu ra trên HDFS (`/processed/citibike/hive_cleaned` và `/processed/citibike/pig_cleaned`) cùng kết quả truy vấn đếm số bản ghi trên Hive (`4,009,586` và `3,998,010`).

---

## 5.6. Đánh giá toàn bộ hệ thống

| Thành phần | Mức độ đạt được | Đánh giá ưu điểm và hạn chế trong thực nghiệm |
|---|---|---|
| **HDFS / Hadoop 3.3.6 & YARN** | Đã triển khai, tích hợp trong DAG và chạy end-to-end | Lưu trữ ổn định dữ liệu raw/processed và quản lý thực thi MapReduce tốt. Tuy nhiên, khi triển khai toàn bộ cụm trên một node Docker cá nhân, tài nguyên CPU/RAM bị chia sẻ khiến các job nhiều stage phải chờ cấp container trên YARN. |
| **PostgreSQL & Sqoop 1.4.7** | Đã triển khai, kiểm thử import dữ liệu raw ra HDFS theo timestamp | Chuyển đổi dữ liệu quan hệ sang HDFS chính xác (`4,009,586` bản ghi). Trong kiến trúc Part 4 hiện tại, bước Sqoop chưa đưa vào DAG tự động mà truyền đường dẫn động qua `part3_paths.properties`. |
| **Flume 1.11.0** | Đã triển khai và kiểm thử luồng thu thập log độc lập (`/raw/citibike/logs/`) | Phù hợp cho bài toán thu thập dữ liệu sự kiện/log theo luồng riêng; tách biệt hợp lý khỏi luồng xử lý batch dữ liệu chuyến đi Citi Bike. |
| **Apache Hive 3.1.3** | Đã triển khai, tích hợp trong DAG và chạy end-to-end | Xử lý dữ liệu lớn bằng cú pháp SQL trực quan, hỗ trợ `INSERT OVERWRITE` giúp chạy lại pipeline thuận tiện và thực thi trọn vẹn cả làm sạch lẫn 5 kịch bản phân tích. |
| **Apache Pig 0.17.0** | Đã triển khai, tích hợp nhánh song song trong DAG và chạy end-to-end | Phù hợp cho luồng biến đổi dữ liệu dạng dataflow, cho kết quả làm sạch nhất quán với Hive. Cần lưu ý xóa thư mục đích trước khi chạy lại do lệnh `STORE` không tự ghi đè. |
| **Apache Airflow 3.1.3** | Đã triển khai (`CeleryExecutor`), tích hợp SSH và chạy end-to-end | Quản lý dependency rõ ràng, tập trung hóa log, hỗ trợ retry/timeout và dễ dàng theo dõi trạng thái từng bước thay cho việc chạy thủ công rời rạc từng script. |