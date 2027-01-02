# Tài liệu dữ liệu

*English version: [DATA.md](DATA.md)*

Tài liệu này mô tả dữ liệu của MessageSafe: tin nhắn lấy từ đâu, file gốc có lỗi gì, được xử lý thế nào, nằm trong những
file và bảng nào, và những gì dữ liệu này không cho biết.

**Tóm tắt:** mô hình spam học từ bộ 5.574 tin nhắn tiếng Anh công khai. Bỏ tin trùng còn 5.096 tin. Các tin này được chia
thành ba tập, sao cho không tập nào chứa bản gần giống của một tin ở tập khác. Phần cảnh báo lừa đảo không học từ dữ liệu.
Đó là các quy tắc viết tay, vì dữ liệu công khai này không có nhãn lừa đảo.

1. [Nguồn dữ liệu](#1-nguồn-dữ-liệu)
2. [Những gì phát hiện trong file gốc](#2-những-gì-phát-hiện-trong-file-gốc)
3. [Các bước xử lý](#3-các-bước-xử-lý)
4. [Token và cách che thông tin](#4-token-và-cách-che-thông-tin)
5. [Tập huấn luyện, validation và test](#5-tập-huấn-luyện-validation-và-test)
6. [Các file](#6-các-file)
7. [Tin mẫu cho demo](#7-tin-mẫu-cho-demo)
8. [Tin nhắn tiếng Việt](#8-tin-nhắn-tiếng-việt)
9. [Database](#9-database)
10. [Phiên bản và cách tạo lại dữ liệu](#10-phiên-bản-và-cách-tạo-lại-dữ-liệu)
11. [Giới hạn](#11-giới-hạn)
12. [Nguồn tham khảo](#12-nguồn-tham-khảo)

## 1. Nguồn dữ liệu

| | |
|---|---|
| Tên | UCI SMS Spam Collection |
| Trang web | <https://archive.ics.uci.edu/dataset/228/sms+spam+collection> |
| Tác giả | Tiago A. Almeida và José María Gómez Hidalgo |
| Giấy phép | CC BY 4.0: được dùng và chỉnh sửa nếu ghi tên tác giả |
| Cách trích dẫn | Almeida, T. & Hidalgo, J. (2011). SMS Spam Collection [Dataset]. UCI Machine Learning Repository. <https://doi.org/10.24432/C5CC84> |
| Ngôn ngữ | Tiếng Anh, chủ yếu từ Vương quốc Anh và Singapore |
| Kích thước | 5.574 tin: 4.827 ham (86,6%) và 747 spam (13,4%) |
| Định dạng | Mỗi dòng một tin: nhãn, dấu tab, nội dung. Không có dòng tiêu đề |

Các tác giả thu thập tin từ bốn nơi:

| Nơi | Ham | Spam |
|---|---|---|
| Grumbletext, một trang web ở Anh để người dùng báo tin spam | | 425 |
| Luận án tiến sĩ của Caroline Tagg | 450 | |
| NUS SMS Corpus, tin của các tình nguyện viên ở Singapore, phần lớn là sinh viên | 3.375 | |
| SMS Spam Corpus v.0.1 Big | 1.002 | 322 |

**Ý nghĩa của nhãn:** `ham` là tin bình thường, `spam` là tin không mong muốn. Đây **không** phải nhãn lừa đảo. Nhiều tin
spam chỉ là quảng cáo, và không ai đánh dấu tin nào là lừa đảo. Vì vậy MessageSafe không bao giờ dùng các nhãn này để nói
mình bắt được bao nhiêu tin lừa đảo.

## 2. Những gì phát hiện trong file gốc

`make data` chạy các bước kiểm tra này mỗi lần, và dừng lại nếu file không đúng như mong đợi.

| Kiểm tra | Kết quả | Cách xử lý |
|---|---|---|
| File có đủ không? | 5.574 dòng | Cách đọc thông thường, `pandas.read_csv`, làm mất 2 dòng vì có dấu nháy kép đứng lẻ. Nhóm tắt phần xử lý dấu nháy |
| Tin bị lặp | 403 bản giống hệt, 477 bản nếu bỏ qua chữ hoa, dấu câu và con số | Chỉ giữ bản đầu tiên. Nếu các bản giống nhau nằm ở hai tập thì bài test sẽ quá dễ |
| Cùng nội dung nhưng có cả hai nhãn | 0 | Không cần làm gì |
| Tin không có chữ nào | 2, cả hai chỉ có ký hiệu mặt cười | Bỏ ra |
| Ký tự sai | 50 dấu nháy và dấu gạch ngang được lưu bằng bảng mã Windows cũ, và còn sót các mã HTML như `&amp;` | Đã sửa |
| Chi tiết đã bị các tác giả xóa | 236 tin ham có ký hiệu như `<#>` hoặc `<TIME>` thay cho một con số, không tin spam nào có | Coi như một con số thật. Nếu không, mô hình sẽ học rằng các ký hiệu này nghĩa là ham |
| Ít tin spam | 13,4% | Logistic Regression và Linear SVM tính tin spam nặng hơn khi huấn luyện. Nhóm đánh giá mô hình bằng Macro-F1, không bằng accuracy |

Ham và spam trông khác nhau, nên một mô hình đơn giản vẫn phân loại tốt:

| | Ham | Spam |
|---|---|---|
| Độ dài trung vị | 52 ký tự | 149 ký tự |
| Có số điện thoại | 0,1% | 55,4% |
| Có số tiền | 0,3% | 53,3% |
| Có một số gồm năm hoặc sáu chữ số, như trong "text WIN to 87121" | 0,0% | 33,5% |
| Có đường link | 0,3% | 18,2% |
| Có địa chỉ email | 0,0% | 0,8% |

**Không tin nào chứa "OTP", "one time password" hay "verification code".** Mô hình huấn luyện trên dữ liệu này không thể học
được các kiểu lừa đảo phổ biến ngày nay. Đây là lý do chính để phần cảnh báo lừa đảo là một bộ quy tắc riêng.

## 3. Các bước xử lý

| Bước | Việc làm | Số tin còn lại |
|---|---|---|
| 1. Tải về | File phải đúng mã kiểm tra SHA-256 | 5.574 |
| 2. Làm sạch | Sửa bảng mã, bỏ ký tự ẩn và khoảng trắng thừa. Đây là nội dung mà người dùng nhìn thấy | 5.574 |
| 3. Chuẩn hóa | Đổi sang chữ thường, bỏ dấu câu. Số điện thoại, link, số tiền và các số khác được thay bằng token. Mô hình chỉ thấy bản này | 5.574 |
| 4. Bỏ tin trùng | Mỗi nội dung đã chuẩn hóa chỉ giữ một tin, bỏ tin không có chữ | 5.096 |
| 5. Gom cụm | Các tin có nội dung gần giống nhau nhận cùng một số cụm | 5.096 trong 4.548 cụm |
| 6. Chia tập | Cả cụm cùng vào tập huấn luyện, validation hoặc test | 3.058 + 1.019 + 1.019 |

Code nằm ở [dataset.py](../backend/messagesafe/dataset.py), [textnorm.py](../backend/messagesafe/textnorm.py) và
[split.py](../backend/messagesafe/split.py).

**Vì sao phải gom cụm.** Người gửi spam dùng lại một mẫu tin nhiều lần, chỉ đổi con số hoặc giải thưởng. Sau khi bỏ các bản
giống hệt, 300 trong 597 tin spam vẫn còn một bản gần giống, và cụm lớn nhất gồm 26 phiên bản của cùng một tin trúng
thưởng. Nếu chia ngẫu nhiên, khi test mô hình sẽ gặp các bản gần giống với tin đã học. Nhóm so sánh hai cách chia với 10
seed khác nhau:

| Cách chia | Macro-F1 | Tin thường bị gọi nhầm là spam |
|---|---|---|
| Ngẫu nhiên | 0,980 | 0,32% |
| Theo cụm, như trong MessageSafe | 0,976 | 0,48% |

Chia ngẫu nhiên làm mô hình trông tốt hơn thực tế, nên mọi kết quả của nhóm đều dùng cách chia theo cụm.

Hai tin thuộc cùng một cụm nếu độ giống nhau từ 0,6 trở lên, đo bằng TF-IDF trên các đoạn từ 3 đến 5 ký tự. Các tin được
nối thành chuỗi: nếu A giống B và B giống C thì cả ba thuộc cùng một cụm. Với mức 0,5 hoặc 0,7, Macro-F1 thay đổi chưa tới
0,002, nên kết quả không phụ thuộc vào lựa chọn này.

## 4. Token và cách che thông tin

Có hai kiểu thay thế, vì hai lý do khác nhau.

**Token, dành cho mô hình.** Mô hình cần học "có số điện thoại", không phải học một số cụ thể.

| Trong tin nhắn | Mô hình thấy | App hiện |
|---|---|---|
| `Call 08001234567 now` | `call xxphone now` | [phone] |
| `Visit http://win.example.com/abc` | `visit xxurl` | [link] |
| `Write to bob@example.com` | `write to xxemail` | [email] |
| `Win £1,000 cash` | `win xxmoney cash` | [money] |
| `Send STOP to 87121` | `send stop to xxcode` | [code] |
| `See you at 7` | `see you at xxnum` | [number] |

**Che thông tin, để giữ riêng tư.** Trong mọi nội dung được lưu vào database hoặc Git, thông tin cá nhân được thay bằng các
ký hiệu sau.

| Ký hiệu | Thay cho |
|---|---|
| `[PHONE]` | Số điện thoại |
| `[LINK]`, `[EMAIL]` | Đường link và địa chỉ email |
| `[CODE]` | Mã như `839-201`, hoặc con số đứng sau "the code is" |
| `[PASSWORD]` | Từ đứng sau "password is" và các cách nói tương tự |
| `[NUMBER]` | Các số khác có từ bốn chữ số trở lên |

Số tiền được giữ lại, vì giúp đánh giá tin nhắn. **Tên người và địa chỉ nhà không được nhận ra.** App nói rõ điều này ở
trang **Privacy** và trước khi lưu một hồ sơ.

Việc che không làm đổi kết quả: hệ thống đánh giá tin trước, che sau, rồi tính lại vị trí của các chữ được đánh dấu.

## 5. Tập huấn luyện, validation và test

| Tập | Số tin | Ham | Spam | Số cụm | Dùng để |
|---|---|---|---|---|---|
| Huấn luyện | 3.058 | 2.699 | 359 | 2.729 | Chọn cài đặt của từng mô hình bằng kiểm định chéo, rồi huấn luyện và hiệu chỉnh mô hình. Viết các quy tắc cảnh báo lừa đảo |
| Validation | 1.019 | 900 | 119 | 910 | Kiểm tra các ngưỡng và các quy tắc cảnh báo, và chạy mọi mô phỏng trong app |
| Test | 1.019 | 900 | 119 | 909 | Các kết quả được báo cáo. Cũng là nguồn của 8 tin mẫu |

- Cách chia dùng `StratifiedGroupKFold` của scikit-learn với seed 42. Cách này giữ nguyên các cụm và giữ tỉ lệ spam đều
  nhau, 11,7% ở mỗi tập.
- Các mô phỏng cố ý dùng tập validation. Nếu người dùng chỉnh được ngưỡng trên tập test thì kết quả được báo cáo không còn
  trung thực.
- Không cụm nào nằm ở hai tập. Các test tự động kiểm tra điều này, và kiểm tra cả việc không tin nào trong tập huấn luyện
  giống một tin trong tập validation hoặc test.

## 6. Các file

| File | Nội dung | Có trong Git |
|---|---|---|
| `data/raw/uci_sms/sms_spam_collection.zip` | File gốc từ UCI, không thay đổi, 203.415 byte | Không, `make data` tải về |
| `data/processed/uci-sms-v1.parquet` | Cả 5.096 tin kèm tên tập. Nội dung chưa che | Không, `make data` tạo ra |
| `data/processed/uci-sms-v1.manifest.json` | Thông tin phiên bản: nguồn, mã kiểm tra, giấy phép, mọi kết quả kiểm tra và số lượng ở mục 2, 3 và 5 | Có |
| `data/processed/simulation_pool.json` | 1.019 tin của tập validation, đã che. Các mô phỏng dùng file này | Có |
| `data/samples/samples.toml` | 16 tin mẫu cho demo | Có |
| `data/vi_labeled/` | Biểu mẫu và hướng dẫn thu thập tin tiếng Việt | Có, trừ các tin đã thu thập |
| `artifacts/v1/nb.json`, `logreg.json`, `svm.json` | Ba mô hình: mỗi mô hình có trọng số cho 8.349 từ và cặp từ | Có |
| `artifacts/v1/metrics.json` | Mọi kết quả đo của ba mô hình | Có |
| `artifacts/v1/timing.json` | Thời gian huấn luyện và thời gian xử lý mỗi tin | Có |
| `artifacts/v1/predictions.parquet` | Xác suất từ mỗi mô hình cho từng tin validation và test, không có nội dung tin | Có |
| `artifacts/v1/rules_report.json` | Mỗi quy tắc cảnh báo khớp bao nhiêu lần trên tập validation và test | Có |
| `artifacts/studies/phase1.json` | Các so sánh ở mục 3, và so sánh dùng từ với dùng từ kèm ký tự | Có |
| `artifacts/measurements/measurements.json` | Thời gian phản hồi, và mã kết quả của từng seed đã đo | Có |

Các cột của `uci-sms-v1.parquet`:

| Cột | Kiểu | Ý nghĩa |
|---|---|---|
| `msg_id` | chữ | `UCI-0001` đến `UCI-5574`, số dòng trong file gốc |
| `label` | chữ | `ham` hoặc `spam` |
| `text` | chữ | Nội dung tin sau bước 2 |
| `norm` | chữ | Nội dung tin sau bước 3 |
| `cluster_id` | số nguyên | Cụm các tin gần giống nhau |
| `split` | chữ | `train`, `validation` hoặc `test` |

Các cột của `predictions.parquet`: `msg_id`, `label`, `cluster_id`, `split`, và xác suất spam đã hiệu chỉnh của từng mô hình
ở `p_nb`, `p_logreg` và `p_svm`, từ 0 đến 1.

## 7. Tin mẫu cho demo

App có sẵn 16 tin mẫu. Tám tin là tin thật lấy từ tập test của UCI, đã che thông tin. Tám tin do nhóm tự soạn, được ghi
**DEMO** trong app và **không bao giờ dùng để đo kết quả**.

| ID | Tên trên màn hình | Nguồn | Nhãn UCI |
|---|---|---|---|
| S01 | Everyday English message (kịch bản A) | UCI-1967 | ham |
| S02 | English prize spam (kịch bản B1) | UCI-2955 | spam |
| S03 | Too short to judge (kịch bản B2) | UCI-4701 | ham |
| S04 | Fake bank asking for an OTP, in Vietnamese (kịch bản B3) | Tự soạn | |
| S05 | Spam without any scam sign | UCI-1197 | spam |
| S06 | A miss: labelled spam, but the model scores it low | UCI-3420 | spam |
| S07 | The model is not sure about this spam | UCI-4214 | spam |
| S08 | A normal message that looks like an ad | UCI-1291 | ham |
| S09 | A language the model does not know | UCI-2571 | ham |
| S10 | Fake bank asking for a code, in English | Tự soạn | |
| S11 | Genuine OTP notice, in English | Tự soạn | |
| S12 | Genuine OTP notice, in Vietnamese | Tự soạn | |
| S13 | Child with a new phone number, in Vietnamese | Tự soạn | |
| S14 | Prize that needs a fee, typed without accents | Tự soạn | |
| S15 | Easy job with high pay, in Vietnamese | Tự soạn | |
| S16 | Fake police threat, in Vietnamese | Tự soạn | |

Các tin tự soạn dùng `0900 000 000` và `0000000000` thay cho số điện thoại và số tài khoản, và địa chỉ web thuộc
`example.com`, tên miền được dành riêng để làm ví dụ. MessageSafe không gửi tin, không gọi số nào và không mở link nào.

## 8. Tin nhắn tiếng Việt

Nhóm thu thập tin tiếng Việt thật để đo bộ quy tắc cảnh báo, vì đến nay chưa có con số nào cho biết quy tắc bắt được bao
nhiêu tin lừa đảo thật. **Bộ tin này chưa xong.** Mục tiêu là ít nhất 100 tin, một nửa bình thường và một nửa đáng ngờ.

- Chỉ tính tin thật, lấy từ điện thoại của thành viên hoặc từ bài cảnh báo công khai có trích tin.
- Hai người gán nhãn mọi tin mà không xem bài của nhau. Mức độ đồng ý giữa hai người là một phần của kết quả.
- `messages.csv` có các cột `id`, `text`, `source`. Mỗi người điền một file có `id`, `label` (`normal` hoặc `suspicious`)
  và `scam_type`.
- Các kiểu lừa đảo là `otp_request`, `account_threat`, `money_transfer`, `prize`, `job_loan`, `link_app`,
  `family_emergency` và `other`.
- Tên, số điện thoại và số tài khoản phải được thay trước khi đưa tin vào file. Các file đã thu thập nằm trong
  `data/vi_labeled/private/`, thư mục mà Git bỏ qua.
- Bộ quy tắc đã được khóa ở phiên bản v2 trước khi thu thập. Không được sửa quy tắc sau khi đã đọc các tin này, nếu không
  kết quả sẽ trông tốt hơn thực tế.

Chi tiết nằm trong [hướng dẫn gán nhãn](../data/vi_labeled/LABELING_GUIDE.vi.md)
([tiếng Anh](../data/vi_labeled/LABELING_GUIDE.md)).

## 9. Database

PostgreSQL 16 chứa 11 bảng. Web và app đọc và ghi qua cùng một API, nên luôn hiện cùng dữ liệu. Cách nạp một bản sao vào máy
chủ khác: [database/README.md](../database/README.md) (tiếng Anh).

```mermaid
erDiagram
    model_versions ||--o{ cases : "dùng trong"
    users |o--o{ audit_log : "thực hiện"
    users ||--o{ sessions : "đăng nhập"
    ruleset_revisions ||--o{ runs : "dùng trong"
    samples |o--o{ cases : "lưu thành"
    users |o--o{ runs : "chạy"
    users |o--o{ ruleset_revisions : "sửa"
    model_versions ||--o{ runs : "dùng trong"
    runs ||--o{ run_items : "gồm"
    messages ||--o{ run_items : "được chấm trong"
    users ||--o{ cases : "lưu"
    dataset_versions ||--o{ messages : "chứa"
    runs |o--o{ cases : "lưu thành"
    runs |o--o{ runs : "được thử lại ở"
    ruleset_revisions ||--o{ cases : "dùng trong"
    dataset_versions ||--o{ model_versions : "huấn luyện"
```

Mọi thời điểm đều được lưu kèm múi giờ. Xác suất và ngưỡng đi từ 0 đến 1, điểm đi từ 1 đến 99.

### Phiên bản

| Bảng | Cột | Ý nghĩa |
|---|---|---|
| `dataset_versions` | `version` (khóa) | `uci-sms-v1` |
| | `manifest` | File manifest ở mục 6 |
| `model_versions` | `version` (khóa) | `v1` |
| | `dataset_version` | Dữ liệu dùng để huấn luyện |
| | `default_model` | `logreg` |
| | `low`, `high` | Hai ngưỡng mặc định, 0,1 và 0,9 |
| | `report` | Mọi kết quả đo, hiện trong **Model lab** |
| `ruleset_revisions` | `id` (khóa), `version` | `v2`, hoặc ví dụ `v2-r2` sau khi quản trị viên sửa |
| | `settings` | Chỉ ghi những chỗ khác với file quy tắc, ví dụ một quy tắc đã bị tắt |
| | `note`, `created_by`, `created_at` | Vì sao, ai và khi nào |

Mỗi lần sửa quy tắc là thêm một dòng mới. Các hồ sơ và mô phỏng đã lưu giữ nguyên phiên bản đã dùng.

### Tin nhắn

| Bảng | Cột | Ý nghĩa |
|---|---|---|
| `messages` | `id` (khóa) | `UCI-0001` và tiếp theo |
| | `dataset_version`, `label`, `text` | `ham` hoặc `spam`, và nội dung đã che |
| `samples` | `id` (khóa), `title`, `text` | Các tin mẫu ở mục 7 |
| | `source` | `uci_test` hoặc `made_up` |
| | `scenario`, `msg_id`, `label`, `translation` | Để trống nếu không có |

### Người dùng và quyền truy cập

| Bảng | Cột | Ý nghĩa |
|---|---|---|
| `users` | `id` (khóa), `username`, `name` | |
| | `role` | `viewer`, `analyst` hoặc `admin` |
| | `password_hash` | Argon2. Mật khẩu thật không bao giờ được lưu |
| | `active`, `created_at` | Tài khoản bị tắt thì không đăng nhập được |
| `sessions` | `id` (khóa), `user_id`, `client` | Một thiết bị đang đăng nhập: `web`, `mobile` hoặc `docs` |
| | `refresh_number`, `refreshed_at` | Chỉ refresh token mới nhất còn dùng được |
| | `created_at`, `expires_at`, `revoked_at` | `revoked_at` có giá trị khi thiết bị đã bị đăng xuất |
| `audit_log` | `id` (khóa), `at` | |
| | `user_id`, `username` | Tên vẫn còn kể cả khi tài khoản bị xóa |
| | `action`, `target` | Ví dụ `case_saved`, `MSG-001` |
| | `detail` | Cài đặt và số lượng, không bao giờ có nội dung tin hay ghi chú |

### Kết quả

| Bảng | Cột | Ý nghĩa |
|---|---|---|
| `runs` | `id` (khóa) | Hiện là `RUN-001` |
| | `owner_id` | Để trống với lần chạy demo có sẵn trong hệ thống |
| | `parent_id` | Lần chạy gốc, khi lần chạy này là một phép thử "nếu đổi thì sao" |
| | `seed`, `size`, `spam_rate`, `model`, `low`, `high` | Các cài đặt |
| | `cost_missed_spam`, `cost_false_alarm`, `cost_manual_review` | Các chi phí |
| | `model_version`, `ruleset_version` | Các phiên bản |
| | `summary` | Số lượng và chi phí, hiện thành các ô số và biểu đồ |
| | `fingerprint` | Mã ngắn của toàn bộ kết quả. Cùng mã nghĩa là mọi tin có cùng kết quả |
| | `duration_ms`, `note`, `created_at` | |
| `run_items` | `run_id`, `position` (khóa) | Vị trí của tin trong lần chạy |
| | `at_seconds` | Thời điểm tin đến trong mô phỏng, tính bằng giây từ lúc bắt đầu chạy |
| | `msg_id` | Tin nhắn |
| | `language`, `level`, `score` | `score` để trống nếu chưa đủ căn cứ |
| | `points`, `signs`, `warned` | Cảnh báo lừa đảo |
| | `recommendation` | Khuyến nghị của hệ thống |
| `cases` | `id` (khóa) | Hiện là `MSG-001` |
| | `owner_id` | Chỉ người này xem được hồ sơ |
| | `sample_id`, `run_id`, `msg_id` | Tin lấy từ đâu. Để trống cả ba nếu tin được gõ vào |
| | `text` | Đã che. Trống sau khi bấm **Clear message** |
| | `phrases`, `signs` | Những gì ảnh hưởng đến kết quả, kèm vị trí trong nội dung tin |
| | `language`, `level`, `score`, `probability`, `scores`, `why_insufficient` | Kết quả spam |
| | `points`, `warned`, `recommendation` | Cảnh báo lừa đảo và khuyến nghị |
| | `model`, `low`, `high`, `model_version`, `ruleset_version` | Các cài đặt và phiên bản |
| | `decision` | Quyết định của người dùng: `pending`, `safe`, `spam` hoặc `checking` |
| | `note`, `created_at`, `updated_at` | Lý do cũng được che như nội dung tin |

Các giá trị dùng chung ở nhiều cột:

| Cột | Giá trị |
|---|---|
| `level` | `low`, `uncertain`, `high`, `insufficient` (chưa đủ căn cứ) |
| `language` | `en`, `vi`, `unknown` |
| `model` | `nb` (Naive Bayes), `logreg` (Logistic Regression), `svm` (Linear SVM) |
| `recommendation` | `no_action`, `review`, `verify_source`, `caution`, `caution_verify` |

Chính database từ chối các giá trị khác, từ chối ngưỡng thấp lớn hơn ngưỡng cao, và từ chối tham chiếu đến một phiên bản
không tồn tại.

**Dữ liệu được giữ bao lâu.** Tin chỉ phân tích thì không bao giờ được ghi vào database. Hồ sơ đã lưu còn đó cho đến khi
người lưu xóa đi. Nếu xóa một tài khoản, các phiên đăng nhập, mô phỏng và hồ sơ của tài khoản đó bị xóa theo, còn nhật ký
thao tác được giữ lại.

## 10. Phiên bản và cách tạo lại dữ liệu

| | Phiên bản | Thay đổi nghĩa là |
|---|---|---|
| Dữ liệu | `uci-sms-v1` | Xử lý lại, nên có manifest mới và mô hình mới |
| Mô hình | `v1` | Huấn luyện lại, nên có kết quả mới |
| Quy tắc cảnh báo | `v2` | Một file quy tắc mới. File cũ vẫn còn, nên vẫn giải thích được kết quả cũ |

Mỗi kết quả đều ghi cả ba phiên bản. Để tạo lại mọi thứ:

```bash
make data      # tải file gốc, chạy các bước kiểm tra, tạo các file trong data/processed/
make train     # huấn luyện ba mô hình, tạo các file trong artifacts/v1/
make studies   # các so sánh ở mục 3
```

Cùng các lệnh này luôn cho cùng tin, cùng cụm, cùng cách chia và cùng kết quả. Chỉ thời gian đo được là thay đổi.

## 11. Giới hạn

- **Tin đã cũ.** Bộ dữ liệu được công bố năm 2011. Nhiều loại tin hợp lệ ngày nay, như thông báo thanh toán có câu "Reply
  STOP", khi đó chưa có và có thể bị điểm spam cao.
- **Hai khu vực.** Tin ham chủ yếu từ sinh viên ở Singapore, tin spam chủ yếu từ Vương quốc Anh. Có thể một phần mô hình đang
  phân biệt hai nơi này thay vì phân biệt ham và spam.
- **Chỉ có tiếng Anh.** Ngôn ngữ khác không có điểm spam, chỉ có cảnh báo lừa đảo, dùng được cho tiếng Anh và tiếng Việt.
  Một [bài báo năm 2016](https://arxiv.org/abs/1705.04003) mô tả bộ 6.599 tin tiếng Việt có nhãn spam. Nhóm chưa dùng bộ này.
- **Không có nhãn lừa đảo.** Nhóm biết quy tắc cảnh báo nhầm tin thường bao nhiêu lần, 1 trong 900 tin ở tập test, nhưng
  không biết bắt được bao nhiêu tin lừa đảo. Có bộ công khai khác có nhãn này:
  [5.971 tin tiếng Anh](https://data.mendeley.com/datasets/f45bkkt8pr/1), trong đó 638 tin lừa đảo. Nhóm chưa dùng bộ này.
- **Tập test nhỏ.** Chỉ có 119 tin spam, và 26 tin trong đó là các phiên bản của cùng một mẫu. Vì vậy nhóm báo cáo khoảng tin
  cậy 95% và coi cả cụm là một quan sát. Với Macro-F1, khoảng của mô hình mặc định là 0,929 đến 0,980.
- **Che thông tin chưa hoàn hảo.** Tên người và địa chỉ nhà vẫn còn trong nội dung đã lưu.

## 12. Nguồn tham khảo

Tất cả các trang được mở ngày 02/01/2027. Các số lượng và kết quả trong tài liệu này do nhóm tự tính, bằng `make data`,
`make train` và `make studies`.

| Nguồn | Dùng cho |
|---|---|
| [SMS Spam Collection](https://archive.ics.uci.edu/dataset/228/sms+spam+collection), UCI Machine Learning Repository, 2011 | Mục 1: tác giả, giấy phép, cách trích dẫn. File `readme` trong bản tải về ghi bốn nơi thu thập |
| [pandas.read_csv](https://pandas.pydata.org/docs/reference/api/pandas.read_csv.html), pandas | Mục 2: cách đọc dấu nháy |
| [StratifiedGroupKFold](https://scikit-learn.org/stable/modules/generated/sklearn.model_selection.StratifiedGroupKFold.html), scikit-learn | Mục 5: cách chia giữ nguyên các cụm và giữ tỉ lệ spam đều nhau |
| [Probability calibration](https://scikit-learn.org/stable/modules/calibration.html), scikit-learn | Mục 5 và 6: xác suất đã hiệu chỉnh nghĩa là gì |
| [f1_score](https://scikit-learn.org/stable/modules/generated/sklearn.metrics.f1_score.html), scikit-learn | Mục 2: Macro-F1 là trung bình của hai loại tin, dù tin spam ít đến đâu |
| [Example domains](https://www.iana.org/help/example-domains), IANA | Mục 7: `example.com` được dành riêng để làm ví dụ |
| [Password Storage Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Password_Storage_Cheat_Sheet.html), OWASP | Mục 9: dùng Argon2 cho mật khẩu |
| [Kỹ năng nhận diện và phòng chống lừa đảo trực tuyến](https://tuphap.hatinh.gov.vn/storage/files/1/5KYNANGPHONGTRANHLDTT_FN-600%20%281%29.pdf), Cục An toàn thông tin, 2024 | Mục 8: để đối chiếu. Cẩm nang này mô tả cùng các thủ đoạn như các kiểu lừa đảo của nhóm |
| [Content-based Approach for Vietnamese Spam SMS Filtering](https://arxiv.org/abs/1705.04003), Pham và Le-Hong, 2016 | Mục 11: tin tiếng Việt có nhãn spam |
| [SMS Phishing Dataset](https://data.mendeley.com/datasets/f45bkkt8pr/1), Mishra và Soni, 2022 | Mục 11: tin tiếng Anh có nhãn lừa đảo |
