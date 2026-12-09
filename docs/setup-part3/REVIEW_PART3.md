# REVIEW PART 3 – DATA PROCESSING: HIVE VÀ PIG

> **Mục đích:** Tài liệu review của người quản lý repository đối với sản phẩm Part 3 do thành viên Thế phụ trách. Tài liệu này ghi nhận phần đã hoàn thành, xác định khoảng trống so với báo cáo nhóm và giao các yêu cầu cải thiện cho người phụ trách. Đây không phải tài liệu thay thế `Phan3.md`, `citibike_clean.hql` hoặc `citibike_clean.pig`.

## 1. Phạm vi và nguyên tắc review

- Giữ lại các phần Thế đã triển khai đúng và có minh chứng.
- Không tự ý viết lại hoặc thay đổi logic của Thế khi chưa trao đổi.
- Các điểm chưa rõ cần được Thế giải thích hoặc bổ sung kiểm chứng.
- Thế là người chịu trách nhiệm phát triển, chạy thử nghiệm và giải thích các nội dung được giao; reviewer chịu trách nhiệm đánh giá, phản hồi và xác nhận chất lượng.
- Các nhận xét về kết quả trong tài liệu hiện tại được xem là **kết quả Thế đã báo cáo**, chưa mặc nhiên được xem là đã tái thực nghiệm độc lập trong vòng review này.

## 2. Cơ sở đối chiếu

Review dựa trên:

1. `Phan3.md` – tài liệu hướng dẫn Part 3 của Thế.
2. `scripts/hive/citibike_clean.hql` – script làm sạch bằng Hive.
3. `scripts/pig/citibike_clean.pig` – script làm sạch bằng Pig.
4. `BIGDATA_NHOM06.docx` – phần “Phạm vi và nội dung phân tích”, đặc biệt mục “Các vấn đề cần phân tích”.

Báo cáo nhóm xác định năm vấn đề cần phân tích:

1. Thống kê số lượng chuyến đi theo ngày, tháng và khung giờ.
2. Phân tích mức độ sử dụng các loại xe.
3. So sánh đặc điểm sử dụng giữa hai nhóm `member` và `casual`.
4. Xác định các trạm có số lượng chuyến đi bắt đầu hoặc kết thúc cao.
5. Phân tích mối liên hệ giữa địa điểm bắt đầu và địa điểm kết thúc.

## 3. Ghi nhận phần Thế đã hoàn thành – giữ nguyên

| Nội dung | Ghi nhận từ tài liệu/script | Đánh giá review |
|---|---|---|
| Bảng raw Hive | External table gồm 13 trường, đọc TSV từ HDFS | Đã triển khai; cần làm rõ cách cấu hình LOCATION theo môi trường/lần import |
| Kiểm tra dữ liệu | Có điều kiện về trường định danh, loại xe, timestamp, thứ tự thời gian, nhóm người dùng và tọa độ | Giữ lại; cần làm rõ phạm vi “trường bắt buộc” |
| Làm sạch bằng Hive | CAST tọa độ sang DOUBLE, lọc bản ghi, ghi vào `hive_cleaned` | Đã có logic và kết quả được báo cáo |
| Làm sạch bằng Pig | LOAD bằng `PigStorage('\t')`, chuyển tọa độ, lọc và STORE | Đã có pipeline xử lý tương ứng |
| Đối chiếu số lượng | Tài liệu ghi nhận đầu vào 4.009.586; đầu ra Hive và Pig cùng 3.998.010 | Kết quả số lượng thống nhất theo báo cáo; chưa chứng minh hai tập đầu ra giống hệt từng bản ghi |
| Minh chứng | Tài liệu liệt kê ảnh Hive, Pig và kết quả HDFS | Giữ lại; cần kiểm tra ảnh có thể hiện đủ lệnh, kết quả và ngữ cảnh chạy |

**Số liệu Thế báo cáo:** 11.576 bản ghi bị loại; tỷ lệ giữ lại khoảng 99,71%. Reviewer chưa xác nhận độc lập lại toàn bộ số liệu này trong vòng review hiện tại.

## 4. Khoảng trống so với năm vấn đề phân tích của báo cáo nhóm

| STT | Hướng phân tích theo báo cáo nhóm | Hiện trạng trong ba file Part 3 | Yêu cầu gửi Thế |
|---:|---|---|---|
| 1 | Số chuyến đi theo ngày, tháng và khung giờ | Chưa thấy truy vấn thống kê theo các chiều thời gian trong HQL/Pig; tài liệu hiện tập trung làm sạch | Bổ sung truy vấn thống kê theo ngày/tháng/giờ hoặc khung giờ; giải thích cách nhóm thời gian và đưa ra nhận xét từ kết quả |
| 2 | Mức độ sử dụng các loại xe | Có trường `rideable_type` và lọc giá trị rỗng, nhưng chưa có thống kê phân bố/số chuyến theo loại xe | Bổ sung thống kê số chuyến và tỷ trọng theo từng loại xe; nhận xét loại xe được sử dụng nhiều hơn |
| 3 | So sánh `member` và `casual` | Có lọc hai giá trị hợp lệ, nhưng chưa có truy vấn so sánh hành vi sử dụng | Bổ sung so sánh số chuyến; cân nhắc thời lượng chuyến đi theo nhóm người dùng. Giải thích kết quả, không chỉ đưa bảng số liệu |
| 4 | Trạm có lượt bắt đầu hoặc kết thúc cao | Script giữ `start_station_name/id`, `end_station_name/id`, nhưng chưa có truy vấn xếp hạng trạm | Bổ sung top trạm bắt đầu và top trạm kết thúc; nêu cách xử lý giá trị station NULL/rỗng và trường hợp tên trạm không có ID |
| 5 | Mối liên hệ giữa địa điểm bắt đầu và kết thúc | Chưa thấy truy vấn nhóm cặp điểm đi–đến hoặc thống kê luồng di chuyển | Bổ sung thống kê cặp start–end phổ biến; xác định rõ khóa nhóm (ID hay tên trạm), xử lý giá trị thiếu và giải thích giới hạn của dữ liệu |

**Kết luận:** Trong phiên bản hiện tại, Part 3 đã thể hiện phần xử lý/làm sạch dữ liệu bằng Hive và Pig, nhưng chưa thể hiện các truy vấn phân tích tương ứng với năm vấn đề trong báo cáo nhóm. Đây là phần cần Thế tiếp tục thực hiện.

## 5. Các điểm kỹ thuật cần Thế giải trình hoặc cải thiện

### 5.1. Cấu hình đường dẫn dữ liệu đầu vào HDFS – cần làm rõ, chưa kết luận là lỗi

`Phan3.md`, HQL và Pig của Thế đang tham chiếu:

```text
/raw/citibike/sqoop/lan_20261209_175245/
```

Trong lần kiểm tra HDFS trên máy reviewer, lệnh `hdfs dfs -ls -h /raw/citibike/sqoop/` chỉ hiển thị:

```text
/raw/citibike/sqoop/lan_20261209_095849/
```

Hai đường dẫn khác nhau **chưa đủ chứng minh script của Thế sai**. Mỗi thành viên có thể chạy Sqoop trên HDFS riêng của máy mình; mỗi lần import cũng có thể tạo thư mục timestamp khác nhau. Hiện nhóm chưa xác nhận một HDFS dùng chung hoặc một thư mục import cố định áp dụng cho mọi thành viên.

**Yêu cầu review đối với Thế:**

- Xác nhận đường dẫn `lan_20261209_175245` có tồn tại trên HDFS mà Thế đã dùng để chạy Hive/Pig hay không.
- Xác nhận Hive và Pig đã chạy thành công trên chính dữ liệu ở đường dẫn đó; cung cấp kết quả/log tương ứng.
- Ghi rõ cách người khác xác định và thay `INPUT_PATH` khi chạy trên HDFS của họ. Nên gom đường dẫn thành một tham số/cấu hình dễ thay, thay vì phải sửa nhiều chỗ trong script.
- Nêu điều kiện để bảo đảm dữ liệu đầu vào giữa các thành viên tương đương: cùng nguồn/dataset, cấu trúc cột, định dạng, phạm vi dữ liệu và quy tắc import; không chỉ dựa vào tên thư mục.

Không yêu cầu Thế đổi tên thư mục thành `lan_20261209_095849` và không đánh dấu đây là lỗi P0 nếu chưa xác minh được môi trường chạy của Thế.

Lưu ý kỹ thuật: HQL dùng `CREATE EXTERNAL TABLE IF NOT EXISTS`. Nếu bảng đã tồn tại với LOCATION cũ, chạy lại câu lệnh này không tự động cập nhật LOCATION. Tài liệu cần hướng dẫn rõ cách cập nhật LOCATION hoặc tạo lại metadata bảng an toàn khi đổi input path.

### 5.2. Tiêu chí “trường bắt buộc” chưa được mô tả nhất quán

Tài liệu nói kiểm tra các trường bắt buộc, nhưng điều kiện WHERE hiện tại chủ yếu kiểm tra `ride_id`, `rideable_type`, timestamp, `member_casual` và tọa độ. Script không lọc `start_station_name`, `start_station_id`, `end_station_name`, `end_station_id`.

**Yêu cầu:** Thế cần xác định các trường trạm có bắt buộc đối với mục tiêu làm sạch hay không. Nếu được phép thiếu, giải thích lý do và nêu ảnh hưởng đến phân tích trạm ở hướng 4 và 5. Không tự động loại các chuyến thiếu thông tin trạm nếu chưa có cơ sở nghiệp vụ.

### 5.3. Chưa kiểm tra trùng lặp `ride_id`

Trong tài liệu hiện tại chưa thấy thống kê hoặc xử lý mã chuyến đi trùng lặp.

**Yêu cầu:** Thế bổ sung bước kiểm tra số lượng `ride_id` trùng và giải thích quyết định xử lý. Nếu không phát hiện trùng, ghi rõ số liệu thực nghiệm; nếu có, nêu cách xử lý và ảnh hưởng đến tổng số bản ghi.

### 5.4. Kiểm tra thời lượng chuyến đi còn ở mức điều kiện tối thiểu

Hiện tại logic kiểm tra `ended_at > started_at`, nhưng chưa có thống kê thời lượng để nhận diện giá trị bất thường.

**Yêu cầu:** Bổ sung thống kê thời lượng (ít nhất min, max, trung bình; có thể thêm median/percentile nếu công cụ và thời gian cho phép). Không tự đặt ngưỡng loại chuyến đi dài/ngắn khi chưa giải thích cơ sở.

### 5.5. Đối chiếu Hive và Pig mới dựa trên COUNT

Hai đầu ra có cùng số bản ghi theo tài liệu, nhưng cùng COUNT không đảm bảo nội dung hai tập dữ liệu giống hệt nhau.

**Yêu cầu:** Thế đề xuất một cách kiểm tra sâu hơn, tối thiểu đối chiếu số `ride_id` khác biệt giữa hai đầu ra hoặc kiểm tra một số trường/nhóm dữ liệu đại diện. Nếu giới hạn thời gian/tài nguyên không cho phép so sánh toàn bộ, cần ghi rõ phạm vi kiểm chứng.

### 5.6. Khả năng chạy lại Pig script

Pig dùng `STORE` vào `/processed/citibike/pig_cleaned`. Nếu thư mục output đã tồn tại, lần chạy tiếp theo có thể thất bại do đích đã tồn tại.

**Yêu cầu:** Bổ sung hướng dẫn kiểm tra/xóa output cũ trước khi chạy lại hoặc thiết kế cơ chế output theo từng lần chạy. Phải cảnh báo rõ trước khi xóa dữ liệu HDFS.

### 5.7. Kiểm chứng chuyển kiểu tọa độ trong Pig

Pig CAST các trường tọa độ từ `chararray` sang `double` trước khi FILTER.

**Yêu cầu:** Thế xác nhận bằng thực nghiệm cách Pig xử lý giá trị tọa độ rỗng/không chuyển đổi được trong phiên bản đang dùng; bảo đảm các bản ghi lỗi không làm job dừng ngoài dự kiến và kết quả lọc nhất quán với Hive.

## 6. Yêu cầu bổ sung về truy vấn và kết quả phân tích

Thế cần đề xuất cách phân chia công việc giữa Hive và Pig. Không bắt buộc viết lại cùng một truy vấn năm lần ở cả hai công cụ nếu việc đó không đem lại giá trị; tuy nhiên, báo cáo phải thể hiện rõ Hive và Pig được sử dụng như thế nào trong nhiệm vụ xử lý/truy vấn/phân tích của nhóm.

Với mỗi hướng phân tích, sản phẩm bàn giao cần có:

1. Câu hỏi phân tích và mục tiêu.
2. Truy vấn/script thực hiện và giải thích các trường, phép nhóm, bộ lọc.
3. Kết quả thực nghiệm trên dữ liệu đã làm sạch.
4. Ảnh minh chứng hoặc log đủ đọc, có lệnh và kết quả.
5. Nhận xét ngắn: kết quả cho thấy điều gì, có giới hạn nào cần lưu ý.

Không chấp nhận chỉ thêm câu SQL mà không có kết quả và nhận xét. Không suy diễn nguyên nhân xã hội/hành vi vượt quá những gì bộ dữ liệu hỗ trợ.

## 7. Mức độ ưu tiên

| Ưu tiên | Nội dung | Lý do |
|---|---|---|
| P1 – Cần làm rõ trước khi tích hợp | Xác minh input path trên môi trường của Thế và hướng dẫn cấu hình path theo từng môi trường/lần import | HDFS có thể độc lập theo máy; hiện chưa xác định một đường dẫn dùng chung |
| P1 – Cần hoàn thành để đáp ứng báo cáo | Bổ sung năm hướng truy vấn phân tích; kết quả và nhận xét | Đây là khoảng trống chính so với phạm vi phân tích đã nêu trong báo cáo nhóm |
| P1 – Cần xác minh chất lượng | Làm rõ trường trạm bắt buộc/không bắt buộc; kiểm tra duplicate ride_id; kiểm chứng Hive/Pig sâu hơn COUNT | Tăng độ tin cậy của dữ liệu sạch và kết luận |
| P2 – Nên bổ sung | Thống kê thời lượng; cải thiện hướng dẫn chạy lại Pig; hoàn thiện ảnh minh chứng | Tăng chất lượng bàn giao và khả năng tái thực nghiệm |

## 8. Tiêu chí chấp nhận sau khi Thế cập nhật

- [ ] Có cách cấu hình input path rõ ràng; xác nhận path tồn tại trên môi trường thực thi và hướng dẫn người khác thay path khi cần. Không yêu cầu các máy phải có cùng tên thư mục HDFS.
- [ ] Hướng dẫn tạo/cập nhật bảng Hive hoạt động đúng cả khi metadata bảng đã tồn tại.
- [ ] Hive và Pig chạy lại được theo hướng dẫn, có nêu cách xử lý output cũ.
- [ ] Tiêu chí làm sạch được giải thích rõ, đặc biệt với trường thông tin trạm và tọa độ.
- [ ] Có kết quả kiểm tra `ride_id` trùng lặp hoặc giải thích rõ phạm vi kiểm tra.
- [ ] Có truy vấn/kết quả cho đủ năm vấn đề phân tích trong báo cáo nhóm.
- [ ] Có nhận xét cho từng hướng, dựa trên số liệu thực nghiệm.
- [ ] Có kiểm tra tính nhất quán Hive/Pig sâu hơn việc chỉ so sánh COUNT, hoặc nêu rõ giới hạn kiểm chứng.
- [ ] Ảnh minh chứng tương ứng với phiên bản script và kết quả mới nhất.
- [ ] Thế có thể giải thích mục tiêu, logic, kết quả và các quyết định xử lý của phần mình phụ trách.

## 9. Phân định trách nhiệm

**Thế – người phụ trách Part 3:**

- Phân tích các nhận xét review và phản hồi nếu có điểm chưa thống nhất.
- Tự đề xuất, triển khai và kiểm thử các truy vấn/script cần bổ sung.
- Cập nhật `Phan3.md`, HiveQL, Pig Script và minh chứng.
- Giải thích được các tiêu chí làm sạch, phương pháp phân tích và kết quả.

**Reviewer / quản lý repository:**

- Giữ nguyên các phần đã đạt; không viết thay phần việc của Thế.
- Kiểm tra lại các thay đổi và kết quả thực nghiệm.
- Đưa ra phản hồi theo từng tiêu chí, xác nhận hoặc yêu cầu sửa tiếp.
- Chỉ xác nhận Part 3 sẵn sàng bàn giao khi các tiêu chí chấp nhận phù hợp đã được đáp ứng.

**Quốc Anh – người phụ trách Part 4:**

- Có thể chuẩn bị môi trường và thiết kế Airflow song song.
- Chỉ tích hợp các đầu vào/đầu ra Hive, Pig đã được thống nhất và kiểm chứng; không mặc định rằng các đường dẫn hoặc tên bảng trong tài liệu cũ đã là giao diện bàn giao cuối cùng.

## 10. Trạng thái review

**Trạng thái hiện tại: Cần Thế cập nhật và cung cấp minh chứng bổ sung.**

Phần làm sạch Hive/Pig được ghi nhận và giữ lại. Các yêu cầu phân tích theo năm vấn đề của báo cáo nhóm chưa được thể hiện trong ba file đã review. Reviewer chưa xác nhận Part 3 hoàn tất toàn bộ phạm vi phân tích cho đến khi Thế bổ sung và các kết quả được kiểm chứng.
