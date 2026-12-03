# PROJECT_CONTEXT.md

> Tài liệu ngữ cảnh kỹ thuật chung của dự án BigDataLab -- Citi Bike.\
> Mục đích: giúp thành viên và AI hiểu kiến trúc, môi trường hiện có,
> quy ước làm việc và những phần chưa được chốt.\
> **Nguyên tắc:** Phân biệt nội dung đã triển khai/kiểm thử với nội dung
> mới là định hướng. Không tự giả định một thành phần đã được cài đặt
> chỉ vì nó nằm trong kế hoạch.

## 1. Tổng quan dự án

Nhóm xây dựng pipeline Big Data sử dụng bộ dữ liệu Citi Bike Trip. Mục
tiêu là thu thập, lưu trữ, xử lý dữ liệu và điều phối các công đoạn
thành một quy trình có thể kiểm thử, tích hợp và trình bày.

Nhóm sử dụng công nghệ tương đương với ví dụ trong đề bài. Cụ thể, nhóm
định hướng dùng **Apache Airflow thay Oozie** để điều phối workflow.

### Pipeline khái quát

1.  Dữ liệu Citi Bike dạng CSV được chuẩn bị và nạp vào PostgreSQL làm
    nguồn dữ liệu quan hệ.
2.  Sqoop nhập dữ liệu từ PostgreSQL vào HDFS.
3.  Flume thu thập dữ liệu log từ nguồn file/streaming phù hợp và chuyển
    vào HDFS.
4.  Hive và Pig thực hiện truy vấn, làm sạch hoặc xử lý dữ liệu.
5.  Airflow điều phối thứ tự và quan hệ phụ thuộc giữa các công đoạn.
6.  Kết quả xử lý được tổng hợp để phục vụ phân tích và báo cáo.

Đây là pipeline ở mức định hướng. Nguồn log, bảng dữ liệu, định dạng lưu
trữ, lịch chạy và DAG cụ thể do nhóm thống nhất trong quá trình triển
khai.

## 2. Môi trường Hadoop hiện có

### 2.1 Docker Image

Image Hadoop nhóm đã xây dựng và sử dụng:

``` text
minh119962/bigdatalab-hadoop:3.3.6
```

Theo thông tin nhóm đã xác nhận, Image tích hợp:

  Thành phần               Phiên bản/thông tin
  ------------------------ ---------------------
  Hadoop                   3.3.6
  Flume                    1.11.0
  Sqoop                    1.4.7
  Hive                     3.1.3
  Pig                      0.17.0
  PostgreSQL JDBC Driver   Đã tích hợp

**Lưu ý:** PostgreSQL JDBC Driver là thư viện kết nối, không phải
PostgreSQL Server. Image Hadoop hiện tại không đồng nghĩa PostgreSQL
Server đã được cài hoặc khởi chạy.

### 2.2 Những nội dung đã kiểm thử

Môi trường Hadoop đã được khởi chạy bằng Docker Compose. Các kiểm tra đã
thực hiện và cho kết quả đạt:

-   Container `hadoop-node` khởi chạy.
-   `jps` hiển thị NameNode, DataNode, ResourceManager và NodeManager.
-   HDFS thoát Safe Mode (`Safe mode is OFF`).
-   Đã tạo file kiểm thử trong HDFS.
-   File kiểm thử vẫn tồn tại sau khi restart container, xác nhận dữ
    liệu được giữ bằng Docker volume.

Các kết quả này xác nhận môi trường Hadoop/HDFS cơ bản và cơ chế lưu trữ
bền vững đã được kiểm thử. Không hiểu điều này là toàn bộ Sqoop, Flume,
Hive, Pig hay pipeline end-to-end đã được nghiệm thu.

### 2.3 Cổng truy cập hiện tại

Theo cấu hình Compose đã chia sẻ:

  Dịch vụ                     Cổng host:container Mục đích
  ------------------------- --------------------- ------------------------
  HDFS NameNode UI                    `9870:9870` Giao diện quản lý HDFS
  YARN ResourceManager UI             `8088:8088` Giao diện quản lý YARN

## 3. Repository và vai trò từng file

Cấu trúc repository hiện được ghi nhận:

``` text
BigDataLab-Hadoop-Setup/
├── scripts/
│   └── start-hadoop.sh
├── .gitignore
├── docker-compose.yml
├── README.md
└── PROJECT_CONTEXT.md
```

  -----------------------------------------------------------------------
  File/thư mục                        Vai trò
  ----------------------------------- -----------------------------------
  `docker-compose.yml`                Khai báo service Hadoop, image,
                                      container name, port mapping,
                                      volume và mount script khởi động

  `scripts/start-hadoop.sh`           Script khởi động Hadoop; kiểm tra
                                      trạng thái NameNode trước khi
                                      format để tránh format lại dữ liệu
                                      đã khởi tạo

  `.gitignore`                        Loại trừ file/thư mục không nên đưa
                                      lên Git

  `README.md`                         Hướng dẫn người mới setup, khởi
                                      chạy và kiểm tra môi trường

  `PROJECT_CONTEXT.md`                Tóm tắt bối cảnh kỹ thuật, kiến
                                      trúc, trạng thái và quy ước để
                                      thành viên/AI tham khảo
  -----------------------------------------------------------------------

Script `start-hadoop.sh` được mount vào container tại
`/usr/local/bin/start-hadoop.sh` ở chế độ chỉ đọc (`read-only`) theo cấu
hình đã kiểm tra. Không tùy tiện bỏ cơ chế bảo vệ hoặc format lại
NameNode khi đã có dữ liệu.

## 4. Compose và dữ liệu bền vững

Compose hiện tại đã được kiểm tra bằng:

``` powershell
docker compose config
```

Các volume đã được khai báo:

  ------------------------------------------------------------------------
  Volume                  Mount point trong        Vai trò
                          container                
  ----------------------- ------------------------ -----------------------
  `hadoop_data`           `/data/hdfs`             Lưu dữ liệu HDFS

  `hive_metastore`        `/data/hive-metastore`   Vùng lưu trữ được khai
                                                   báo cho Hive Metastore
                                                   trong cấu hình hiện tại
  ------------------------------------------------------------------------

**Điểm cần xác minh:** Việc khai báo volume `hive_metastore` tại
`/data/hive-metastore` chưa đủ để kết luận Hive đang sử dụng PostgreSQL
làm Metastore backend. Cần kiểm tra `hive-site.xml`, cấu hình Hive và
dịch vụ Metastore thực tế trước khi thay đổi.

Không xóa volume Hadoop hoặc chạy lệnh xóa volume khi chưa sao lưu và
chưa hiểu ảnh hưởng đến dữ liệu.

## 5. PostgreSQL -- trạng thái cần thống nhất

Nhóm đang xem xét bổ sung PostgreSQL Server thành container riêng, không
cài nhồi vào Hadoop Image.

Hai mục đích đang được cân nhắc:

1.  **Database nguồn Citi Bike:** lưu dữ liệu quan hệ để Sqoop kết nối
    và import vào HDFS.
2.  **Hive Metastore backend:** lưu metadata mà Hive Metastore quản lý.

Một phương án đang được đề xuất là một PostgreSQL Server với các
database tách biệt, ví dụ:

-   `citibike_db`: dữ liệu nguồn cho Sqoop.
-   `hive_metastore`: metadata của Hive.

Đây mới là phương án đề xuất, cần nhóm trưởng và nhóm xác nhận. Trước
khi triển khai Hive Metastore trên PostgreSQL, phải kiểm tra cấu hình
Hive 3.1.3 hiện tại và xác định có cần triển khai Hive Metastore Service
riêng hay không.

Không nhầm lẫn: - PostgreSQL JDBC Driver: thư viện kết nối. - PostgreSQL
Server: dịch vụ cơ sở dữ liệu. - Hive Metastore: dịch vụ quản lý
metadata. - Hive Metastore database: nơi lưu metadata của Hive
Metastore.

Nếu PostgreSQL được bổ sung, nên khai báo thành service riêng trong
Docker Compose, dùng volume riêng và kết nối qua Docker network khi cần.
Không cần thay thế hoặc build lại Hadoop Image chỉ để bổ sung PostgreSQL
Server.

## 6. Apache Airflow -- định hướng triển khai

Nhóm chọn Apache Airflow thay Oozie để điều phối workflow theo công nghệ
tương đương được phép sử dụng trong đề bài.

Phạm vi dự kiến:

-   Xây dựng Airflow image hoặc cấu hình triển khai riêng.
-   Khởi chạy các thành phần Airflow cần thiết.
-   Thiết kế DAG bằng Python.
-   Khai báo task, dependencies và thứ tự thực hiện.
-   Điều phối các công đoạn ingestion, storage và processing do thành
    viên phát triển.
-   Ghi nhận trạng thái và log thực thi.
-   Kiểm thử workflow và bàn giao DAG cùng cấu hình.

**Nguyên tắc kiến trúc:** Không cài Airflow trực tiếp vào Hadoop Image
hiện tại. Airflow nên là service/image độc lập và kết nối với
Hadoop/PostgreSQL qua Docker network khi cần.

Airflow chưa được xem là đã triển khai chỉ vì đã được chọn. Phiên bản,
executor, metadata database, cấu hình kết nối và cách chạy task phải
được thiết kế, kiểm thử và cập nhật sau khi chốt.

## 7. Quy ước phát triển và bàn giao

1.  Mỗi thành viên nhận một phần công việc cụ thể và phát triển độc lập.
2.  Thành viên tự kiểm thử phần mình trước khi bàn giao.
3.  Sản phẩm được đưa lên GitHub theo cấu trúc repository nhóm thống
    nhất.
4.  Người review kiểm tra code, cấu hình, kết quả chạy và bằng chứng.
5.  Trường là nhóm trưởng, theo dõi tiến độ và review tổng thể.
6.  Người phụ trách kỹ thuật môi trường hỗ trợ kiểm tra tương thích và
    tích hợp.
7.  Chỉ tích hợp vào pipeline cuối khi đầu vào, đầu ra và cách chạy đã
    rõ ràng.

### Nội dung bàn giao tối thiểu cho mỗi công đoạn

-   Mã nguồn/script/configuration cần thiết.
-   File Markdown mô tả mục đích và cách chạy.
-   Yêu cầu và định dạng đầu vào.
-   Đầu ra tạo ra, vị trí lưu và định dạng.
-   Lệnh chạy hoặc cách kích hoạt.
-   Log, ảnh chụp hoặc kết quả chứng minh chạy thành công.
-   Lỗi đã biết và cách xử lý (nếu có).

Không chỉ bàn giao ảnh chụp hoặc mô tả mà thiếu mã nguồn/cấu hình có thể
chạy lại.

## 8. Hướng dẫn AI khi hỗ trợ thành viên

Khi sử dụng AI cho dự án, thành viên nên cung cấp `PROJECT_CONTEXT.md`
và các file liên quan đến nhiệm vụ đang làm.

AI cần tuân thủ:

1.  Đọc bối cảnh dự án và repository trước khi đề xuất cài đặt hoặc viết
    code.
2.  Ưu tiên đúng phiên bản công nghệ đã ghi nhận.
3.  Không đề xuất cài lại thành phần đã có trong Hadoop Image nếu chưa
    có lý do kỹ thuật.
4.  Không giả định PostgreSQL Server, Hive Metastore trên PostgreSQL
    hoặc Airflow đã triển khai khi trạng thái chưa xác nhận.
5.  Không tự ý thay đổi Hadoop Image, script khởi động, volume hoặc cấu
    hình HDFS đã kiểm thử.
6.  Khi đề xuất thay đổi Compose, chỉ rõ service, port, volume, network
    và biến môi trường bị ảnh hưởng.
7.  Phân biệt lệnh chạy trên Windows PowerShell/host với lệnh chạy bên
    trong container.
8.  Đưa ra lệnh kiểm tra sau mỗi thay đổi và kết quả mong đợi.
9.  Không yêu cầu format lại NameNode, xóa volume hoặc xóa dữ liệu nếu
    chưa đánh giá rủi ro và có xác nhận.
10. Nếu thiếu thông tin, hỏi hoặc đề xuất lệnh kiểm tra trước khi kết
    luận; không tự bịa cấu hình.

### Mẫu yêu cầu AI

``` text
Đây là PROJECT_CONTEXT.md và các file liên quan đến nhiệm vụ của tôi.
Hãy đọc bối cảnh dự án trước khi hỗ trợ.

Nhiệm vụ của tôi là: [mô tả nhiệm vụ].

Hãy:
1. Xác định thành phần hiện có có thể sử dụng lại.
2. Chỉ ra file cần tạo hoặc chỉnh sửa.
3. Đề xuất các bước triển khai theo thứ tự.
4. Phân biệt lệnh chạy trên PowerShell và trong container.
5. Đưa ra cách kiểm thử và kết quả mong đợi.
6. Không thay đổi các thành phần đã kiểm thử nếu không cần thiết.
7. Nêu rõ mọi giả định hoặc thông tin cần xác minh.
```

## 9. Trạng thái dự án và các việc cần xác minh

  -----------------------------------------------------------------------
  Hạng mục                            Trạng thái hiện ghi nhận
  ----------------------------------- -----------------------------------
  Hadoop Image 3.3.6                  Đã xây dựng và sử dụng

  HDFS/YARN khởi động                 Đã kiểm thử cơ bản

  HDFS persistence qua restart        Đã kiểm thử

  README và hướng dẫn setup           Đã có; cập nhật khi môi trường thay
                                      đổi

  Sqoop import thực tế từ PostgreSQL  Cần kiểm thử theo pipeline

  Flume ingestion thực tế             Cần triển khai/kiểm thử theo nguồn
                                      log đã chọn

  Hive/Pig processing                 Cần kiểm thử theo phần việc và
                                      dataset

  PostgreSQL Server container         Đang cần bổ sung/chốt cấu hình

  Hive Metastore dùng PostgreSQL      Chưa xác minh/chưa chốt

  Airflow                             Đã chọn về định hướng; cần triển
                                      khai

  DAG end-to-end                      Chưa nghiệm thu
  -----------------------------------------------------------------------

## 10. Quy tắc cập nhật tài liệu

-   Khi một thành phần được triển khai thành công, cập nhật trạng thái
    và ghi phiên bản/cách kiểm thử.
-   Khi đề xuất được nhóm trưởng xác nhận, chuyển nội dung từ "đang đề
    xuất" sang cấu hình đã thống nhất.
-   Không giữ thông tin cũ nếu cấu hình thực tế đã thay đổi.
-   Không ghi "hoàn thành" nếu mới chỉ tải image hoặc khai báo service
    mà chưa kiểm thử.
-   README là hướng dẫn setup cho người sử dụng repository;
    `PROJECT_CONTEXT.md` là tài liệu bối cảnh kỹ thuật cho thành viên và
    AI. Hai file bổ trợ nhau, không thay thế nhau.

**Tài liệu này là bản tóm tắt bối cảnh dự án, không thay thế cấu hình
thực tế, README, đề bài của giảng viên hoặc quyết định kiến trúc mới
nhất của nhóm.**
