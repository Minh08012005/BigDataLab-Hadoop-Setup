# BigDataLab – Citi Bike

Repository cung cấp môi trường Apache Hadoop 3.3.6 bằng Docker Compose cho bài tập lớn môn **Lưu trữ và xử lý dữ liệu lớn**, sử dụng bộ dữ liệu **Citi Bike Trip Data 2024**.

> **Cập nhật tài liệu:** 06/12/2026  
> **Trạng thái:** Môi trường Hadoop, Hive và Airflow đã được triển khai và kiểm thử cơ bản trên máy phát triển của nhóm. Khả năng triển khai từ đầu trên máy mới và pipeline hoàn chỉnh vẫn cần được kiểm chứng.

## 1. Mục tiêu và kiến trúc

- Chuẩn hóa môi trường để các thành viên không phải cài Hadoop và các công cụ liên quan từ đầu.
- Phát triển, kiểm thử từng công đoạn trên máy cá nhân, quản lý mã nguồn bằng GitHub và tích hợp thành pipeline thống nhất.
- Bảo toàn dữ liệu HDFS khi khởi động lại container.

Kiến trúc mục tiêu:

```mermaid
flowchart TD
    A[Citi Bike CSV 2024] --> B[PostgreSQL nguồn]
    B -->|Sqoop| C[HDFS /raw]
    C --> D[Pig: làm sạch và biến đổi]
    D --> E[HDFS /processed]
    E --> F[Hive: truy vấn và phân tích]
    F --> G[Kết quả và báo cáo]
    H[Flume: log/event] --> C
    I[Airflow] -. Điều phối .-> C
    I -. Điều phối .-> D
    I -. Điều phối .-> F
```

Đây là kiến trúc mục tiêu, không phải xác nhận toàn bộ pipeline đã chạy thành công. Airflow là phương án điều phối thay Oozie của nhóm; cần xác nhận với giảng viên về yêu cầu minh chứng thay thế.

## 2. Các thành phần môi trường

| Thành phần | Vai trò |
| --- | --- |
| Docker Desktop / Docker Compose | Đóng gói và khởi chạy các dịch vụ |
| Hadoop 3.3.6 | Nền tảng lưu trữ và xử lý dữ liệu lớn |
| HDFS | Lưu trữ dữ liệu phân tán |
| YARN | Quản lý tài nguyên thực thi job |
| PostgreSQL | Lưu dữ liệu nguồn hoặc metadata, tùy database |
| Sqoop 1.4.7 | Trao đổi dữ liệu giữa RDBMS và Hadoop |
| Flume 1.11.0 | Thu thập log/event vào HDFS |
| Pig 0.17.0 | Làm sạch và biến đổi dữ liệu |
| Hive 3.1.3 | Truy vấn và phân tích dữ liệu bằng HiveQL |
| Airflow 3.1.3 | Điều phối workflow |
| Redis 7.2 | Message broker cho CeleryExecutor của Airflow |

Hadoop hiện chạy trong một container `hadoop-node`, không phải cụm nhiều máy độc lập. Các công cụ Hadoop, Sqoop, Flume, Hive và Pig đã được tích hợp trong image theo cấu hình của nhóm; không tự cài lại trước khi kiểm tra.

PostgreSQL nguồn Citi Bike, Hive Metastore và Airflow Metadata Database là các vai trò khác nhau. Không mặc định chúng dùng chung database, tài khoản hoặc service.

## 3. Cấu trúc repository

Các thành phần chính hiện có:

```text
BigDataLab-Hadoop-Setup/
├── airflow/                    # Môi trường Airflow và DAG
├── config/
│   └── hive/hive-site.xml       # Cấu hình Hive Metastore
├── drivers/
│   └── postgresql-42.2.27.jar   # PostgreSQL JDBC Driver
├── scripts/
│   ├── postgres/               # Script PostgreSQL
│   └── start-hadoop.sh         # Khởi động Hadoop
├── Dockerfile                  # Mở rộng Hadoop image
├── docker-compose.yml          # Triển khai Hadoop
├── .gitignore
├── README.md
├── PROJECT_CONTEXT.md
└── TEAM_WORKFLOW.md
```

`start-hadoop.sh` có cơ chế bảo vệ NameNode: bỏ qua format nếu đã khởi tạo; chỉ format lần đầu khi thư mục dữ liệu trống; dừng nếu phát hiện dữ liệu nhưng thiếu metadata cần thiết.

## 4. Chuẩn bị trước khi setup

Hướng dẫn dưới đây dành cho Windows 10/11, sử dụng PowerShell hoặc Terminal PowerShell trong VS Code.

- Cài Docker Desktop (WSL 2 nếu được yêu cầu) và Git.
- Mở Docker Desktop, đảm bảo Docker Engine đang chạy.
- Chuẩn bị đủ RAM, dung lượng đĩa và kết nối Internet để tải image lần đầu.

Kiểm tra:

```powershell
git --version
docker --version
docker compose version
docker info --format "Docker Engine: {{.ServerVersion}}"
```

**Kết quả mong đợi:** Các lệnh hiển thị phiên bản, không báo lỗi kết nối Docker Engine.

## 5. Setup môi trường Hadoop chung

Tất cả thành viên thực hiện mục này trước khi setup theo nhiệm vụ. Trừ khi có ghi chú khác, các lệnh Docker Compose chạy tại thư mục gốc repository.

### Bước 1 – Clone repository

```powershell
git clone https://github.com/Minh08012005/BigDataLab-Hadoop-Setup.git
cd BigDataLab-Hadoop-Setup
Get-ChildItem -Force
```

Nếu đã clone repository, không cần clone lại. Kiểm tra branch và trạng thái Git trước khi đồng bộ phiên bản `main`; không ghi đè công việc chưa commit.

### Bước 2 – Chuẩn bị Docker Network

```powershell
docker network ls
```

Nếu chưa có network `bigdata-net`, tạo bằng:

```powershell
docker network create bigdata-net
```

**Giải thích:** Network dùng chung cho phép Hadoop giao tiếp với các service khác qua Docker. Compose khai báo network này là `external: true`, nên phải tồn tại trước khi khởi chạy.

### Bước 3 – Kiểm tra cấu hình và build image

```powershell
docker compose config --quiet
docker compose build hadoop
```

Image nền: `minh119962/bigdatalab-hadoop:3.3.6`.

Image được build từ Dockerfile theo Compose: `bigdatalab-hadoop:3.3.6-postgres`. Dockerfile bổ sung PostgreSQL JDBC Driver cho Hive. Không cần tự cài Hadoop hay tải lại driver nếu build thành công.

**Kết quả mong đợi:** Cấu hình hợp lệ và build hoàn tất không lỗi.

### Bước 4 – Khởi chạy Hadoop

```powershell
docker compose up -d hadoop
docker compose ps
```

**Kết quả mong đợi:** Container `hadoop-node` ở trạng thái `Up`. Container chạy không đồng nghĩa mọi tiến trình Hadoop đã sẵn sàng, cần kiểm tra bước tiếp theo.

### Bước 5 – Kiểm tra HDFS và YARN

```powershell
docker exec hadoop-node jps
```

| Tiến trình cần có | Chức năng |
| --- | --- |
| NameNode | Quản lý metadata HDFS |
| DataNode | Lưu các block dữ liệu |
| ResourceManager | Quản lý tài nguyên YARN |
| NodeManager | Quản lý thực thi tác vụ trên node |

`Jps` là tiến trình của chính lệnh kiểm tra.

```powershell
docker exec hadoop-node hdfs dfsadmin -safemode get
docker exec hadoop-node hdfs dfs -ls /
```

**Kết quả mong đợi:** `Safe mode is OFF` và lệnh liệt kê thư mục gốc HDFS không báo lỗi. Nếu dịch vụ đang khởi động, kiểm tra lại sau khi sẵn sàng.

### Bước 6 – Kiểm tra giao diện quản lý

| Giao diện | Địa chỉ |
| --- | --- |
| HDFS NameNode | http://localhost:9870 |
| YARN ResourceManager | http://localhost:8088 |

Mở trên trình duyệt của máy đang chạy Docker. NameNode UI cho phép xem trạng thái lưu trữ; ResourceManager UI cho phép xem tài nguyên và các ứng dụng YARN.

**Điều kiện hoàn thành setup chung:** Hadoop container hoạt động, bốn tiến trình chính xuất hiện, HDFS không ở Safe Mode và truy cập được hai giao diện. Đây chưa phải kiểm thử Sqoop, Flume, Hive, Pig hay Airflow.

## 6. Setup theo nhiệm vụ

Sau khi hoàn thành mục 5, thành viên chỉ khởi chạy và kiểm tra thêm các thành phần cần cho phần việc của mình.

| Phần | Người thực hiện | Môi trường bổ sung | Tài liệu setup dự kiến |
| --- | --- | --- | --- |
| Phần 1 + 2 – Lưu trữ và thu thập | Đào Duy Quang | PostgreSQL nguồn, Sqoop, Flume; HDFS đọc/ghi | `docs/setup-part1-part2/SETUP.md` |
| Phần 3 – Xử lý dữ liệu | Nguyễn Mạnh Thế | Hive, PostgreSQL Metastore, Pig; phụ thuộc phần trước | `docs/setup-part3/SETUP.md` |
| Phần 4 – Điều phối workflow | Trương Quốc Anh | Airflow, PostgreSQL metadata, Redis, SSH và các công đoạn được điều phối | `docs/setup-part4/SETUP.md` |

> Các đường dẫn trên là cấu trúc tài liệu dự kiến, chưa phải xác nhận các file đã tồn tại. Minh sẽ bổ sung sau khi kiểm thử từng môi trường.

Minh phụ trách môi trường, hỗ trợ kỹ thuật, quản lý repository, review và tích hợp. Nguyễn Xuân Trường phụ trách điều phối nhóm và báo cáo. Người làm phần sau cần tái tạo hoặc kiểm chứng đầu ra của phần trước theo hướng dẫn bàn giao.

**Lưu ý:** Compose Hadoop chỉ khởi chạy Hadoop; PostgreSQL và Airflow không tự khởi chạy theo mục 5. PostgreSQL trong Compose Airflow được nối vào network chung qua file override. Cần kiểm tra việc tạo database, tài khoản và kết nối đúng mục đích trước khi sử dụng Hive hoặc Sqoop. Không khởi tạo lại schema Hive nếu đã tồn tại. Không bắt buộc khởi chạy toàn bộ Airflow khi chỉ làm phần 1–3.

## 7. Kiểm thử bổ sung – HDFS persistence

Mục này dành cho người phụ trách môi trường hoặc khi cần kiểm chứng khả năng bảo toàn dữ liệu, không bắt buộc mọi thành viên thực hiện lại nếu không cần thiết. Chỉ thực hiện khi không có job đang chạy.

```powershell
$testPath = "/setup-test-" + [guid]::NewGuid().ToString("N")
docker exec hadoop-node hdfs dfs -mkdir -p $testPath
docker exec hadoop-node hdfs dfs -touchz "$testPath/persistence-check.txt"
docker exec hadoop-node hdfs dfs -ls $testPath
```

Khởi động lại container:

```powershell
docker restart hadoop-node
```

Sau khi Hadoop sẵn sàng, trong cùng phiên PowerShell:

```powershell
docker exec hadoop-node jps
docker exec hadoop-node hdfs dfsadmin -safemode get
docker exec hadoop-node hdfs dfs -ls $testPath
```

**Kết quả mong đợi:** Các tiến trình hoạt động trở lại, Safe Mode OFF, file thử nghiệm vẫn tồn tại. Chỉ dọn thư mục thử nghiệm vừa tạo sau khi xác nhận kết quả:

```powershell
docker exec hadoop-node hdfs dfs -rm -r $testPath
```

## 8. Quản lý môi trường và xử lý lỗi

| Công việc | Lệnh |
| --- | --- |
| Khởi chạy Hadoop | `docker compose up -d hadoop` |
| Kiểm tra container | `docker compose ps` |
| Xem log | `docker logs --tail 60 hadoop-node` |
| Kiểm tra tiến trình | `docker exec hadoop-node jps` |
| Tạm dừng Hadoop | `docker compose stop hadoop` |
| Khởi động lại Hadoop | `docker restart hadoop-node` |
| Dừng và gỡ container của Compose Hadoop | `docker compose down` |

| Hiện tượng | Cách kiểm tra |
| --- | --- |
| Không kết nối được Docker Engine | Mở Docker Desktop, kiểm tra `docker info` |
| Thiếu external network | Kiểm tra `docker network ls` và thực hiện bước 2 |
| Build thất bại | Kiểm tra Internet, dung lượng đĩa, Dockerfile và JDBC Driver |
| Hadoop thiếu tiến trình | Kiểm tra `docker logs --tail 60 hadoop-node` |
| HDFS vẫn ở Safe Mode | Kiểm tra tiến trình và log; không ép thoát Safe Mode khi chưa hiểu nguyên nhân |
| Không mở được Web UI | Kiểm tra container, log và xung đột cổng 9870/8088 |
| Hive/Sqoop không kết nối được PostgreSQL | Kiểm tra service, database, tài khoản, JDBC và network theo hướng dẫn chuyên biệt |

### Bảo toàn dữ liệu và cấu hình

- Named volumes `hadoop_data` và `hive_metastore` được khai báo trong Compose Hadoop; metadata Hive đang được cấu hình sử dụng PostgreSQL, không mặc định volume Hive cũ chứa metadata hiện tại.
- `docker compose down` thông thường giữ named volumes và không xóa external network `bigdata-net`.
- Không chạy `docker compose down -v`, xóa volume hoặc format NameNode để xử lý lỗi thông thường.
- Không commit `.env`, mật khẩu, token, SSH private key, logs, file sinh tự động hay dữ liệu nguồn lớn lên GitHub.
- HDFS của mỗi máy là độc lập; GitHub không tự đồng bộ dữ liệu HDFS giữa các thành viên.

## 9. Quy trình làm việc và bàn giao

Đọc [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md) để hiểu kiến trúc kỹ thuật và [TEAM_WORKFLOW.md](TEAM_WORKFLOW.md) để nắm quy trình của nhóm.

Sau khi setup thành công:

1. Đồng bộ `main` và tạo branch riêng theo nhiệm vụ (`feature/*`, `fix/*` hoặc `docs/*`).
2. Phát triển và kiểm thử công đoạn trên máy cá nhân.
3. Chuẩn bị source code, cấu hình và file `Phan1.md`, `Phan2.md`, `Phan3.md` hoặc `Phan4.md` tương ứng.
4. Ghi rõ lệnh chạy, dữ liệu đầu vào/đầu ra, dependencies, kết quả thực tế và ảnh/log minh chứng.
5. Commit, push và tạo Pull Request về `main` để review.
6. Chỉnh sửa nếu được yêu cầu; chỉ merge khi đạt tiêu chí Functional, Reproducible, Compatible và Documented.

File setup do Minh chuẩn bị chỉ hướng dẫn môi trường; các file `PhanX.md` do thành viên viết để hướng dẫn tái tạo công đoạn nghiệp vụ. Không đưa kết quả chưa kiểm thử vào tài liệu như một kết quả đã thành công.

## 10. Trạng thái kiểm thử và tài liệu tham khảo

| Thành phần | Trạng thái theo tài liệu dự án |
| --- | --- |
| Hadoop, HDFS, YARN và persistence | Đã kiểm thử trên máy phát triển |
| Hive Metastore, Hive table/query | Đã kiểm thử cơ bản |
| Airflow | Đã triển khai, truy cập Web UI |
| Airflow – Hadoop | Có DAG kiểm thử tích hợp; cần xác nhận kết quả chạy lại |
| Sqoop với dữ liệu thực tế | Cần kiểm thử |
| Flume ingestion và Pig processing | Cần triển khai/kiểm thử công đoạn |
| Triển khai trên máy mới | Cần xác nhận |
| Pipeline end-to-end | Chưa nghiệm thu |

Tài liệu liên quan:

- [PROJECT_CONTEXT.md](PROJECT_CONTEXT.md): Kiến trúc, thành phần, trạng thái và nguyên tắc sử dụng AI.
- [TEAM_WORKFLOW.md](TEAM_WORKFLOW.md): Quy trình phân công, Git, review và tích hợp. Bảng phân công mới nhất của nhóm được ưu tiên nếu có khác biệt về người thực hiện.
- **BigDataLab Environment Setup Guide Rev2** (Word, do nhóm cung cấp): Hướng dẫn chi tiết, giải thích và minh chứng triển khai trên máy phát triển.

---

**BigDataLab – Individual Development, Collaborative Review, Integrated Pipeline.**
