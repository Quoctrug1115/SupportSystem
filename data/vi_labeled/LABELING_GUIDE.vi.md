# Thu thập và gán nhãn tin nhắn tiếng Việt

*English version: [LABELING_GUIDE.md](LABELING_GUIDE.md)*

Nhóm cần một tập tin nhắn tiếng Việt để đo xem bộ quy tắc cảnh báo bắt được bao nhiêu tin đáng ngờ
và báo nhầm bao nhiêu tin bình thường. Không cần biết code, chỉ cần Excel hoặc Google Sheets.

**Cần có:** ít nhất 100 tin, một nửa bình thường, một nửa đáng ngờ, mỗi kiểu lừa đảo từ 5 tin.
**Hạn:** tối Chủ nhật 03/01.

## Bước 1. Thu thập

Điền vào bản sao của `messages_template.csv`. Ba dòng có sẵn là ví dụ, hãy xóa đi.

| Cột | Ghi gì |
|---|---|
| `id` | VN-001, VN-002, ... |
| `text` | Nội dung tin, giữ nguyên lỗi chính tả, viết tắt, không dấu |
| `source` | `member phone` nếu lấy từ điện thoại thành viên, hoặc link bài cảnh báo công khai có trích tin đó |

Đừng tự nghĩ ra tin. Tin tự viết không phản ánh thực tế nên không dùng để đo được.

Nhớ lấy cả các tin bình thường dễ bị nhầm: mã OTP thật, biến động số dư, tin giao hàng, tin của nhà trường.
Đây là chỗ hệ thống dễ báo nhầm nhất.

## Bước 2. Che thông tin cá nhân

Làm trước khi gửi file cho bất kỳ ai. Thay bằng giá trị giả, đừng xóa, để câu vẫn tự nhiên.

| Thông tin thật | Thay bằng |
|---|---|
| Tên người | Nguyễn Văn A |
| Số điện thoại | 0900 000 000 |
| Số tài khoản, số thẻ, CCCD | 0000000000 |
| Mã OTP | 123456 |
| Địa chỉ nhà | 1 Đường ABC |
| Link | http://example.com/abc |

Không bấm vào link và không gọi số trong các tin đáng ngờ.

## Bước 3. Gán nhãn

Hai người làm riêng, mỗi người một bản sao của `labels_template.csv`, không xem bài của nhau. Mức độ đồng ý
giữa hai người sẽ được đưa vào báo cáo, nên khác nhau là bình thường, đừng sửa cho giống.

Cột `label`:

- `suspicious`: tin muốn người nhận đưa mã OTP, mật khẩu hoặc tiền, bấm link lạ, hoặc giả danh người khác.
- `normal`: mọi tin còn lại, kể cả quảng cáo của nhà mạng và cửa hàng. Tập này đo lừa đảo, không đo tin rác.

Cột `scam_type`, chỉ điền khi là `suspicious`. Nếu tin có nhiều kiểu, chọn kiểu rõ nhất.

| Giá trị | Nghĩa |
|---|---|
| `otp_request` | Xin mã OTP, mật khẩu, mã PIN, số thẻ |
| `account_threat` | Dọa khóa tài khoản, phạt, khởi tố; giả ngân hàng hoặc công an |
| `money_transfer` | Yêu cầu chuyển tiền, nộp phí, đặt cọc |
| `prize` | Báo trúng thưởng, tặng quà |
| `job_loan` | Việc nhẹ lương cao, vay nhanh |
| `link_app` | Dụ bấm link lạ hoặc cài ứng dụng |
| `family_emergency` | Giả người thân, bạn bè cần tiền gấp |
| `other` | Kiểu khác |

## Nộp lại

Ba file: `messages.csv`, `labels_1.csv`, `labels_2.csv`. Lưu dạng CSV UTF-8 rồi gửi cho bạn phụ trách code.

## Nguồn tham khảo

Tất cả các trang được mở ngày 02/01/2027.

| Nguồn | Dùng cho |
|---|---|
| [Kỹ năng nhận diện và phòng chống lừa đảo trực tuyến](https://tuphap.hatinh.gov.vn/storage/files/1/5KYNANGPHONGTRANHLDTT_FN-600%20%281%29.pdf), Cục An toàn thông tin, 2024 | Bước 3: mô tả các kiểu lừa đảo thường gặp. Hãy đọc khi bạn phân vân về một tin |
| [Example domains](https://www.iana.org/help/example-domains), IANA | Bước 2: `example.com` được dành riêng để làm ví dụ, nên không ai mua được địa chỉ này để lừa đảo |
| [cohen_kappa_score](https://scikit-learn.org/stable/modules/generated/sklearn.metrics.cohen_kappa_score.html), scikit-learn | Bước 3: cách đo mức độ đồng ý giữa hai người |
