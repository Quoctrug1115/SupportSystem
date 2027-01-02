# Kịch bản demo

*English version: [DEMO_SCRIPT.md](DEMO_SCRIPT.md)*

Dành cho các bạn trình bày MessageSafe vào thứ Ba, 05/01/2027. Mỗi bước ghi cần làm gì, màn hình hiện gì và nói gì. Mọi
con số đã được kiểm tra trên một hệ thống mới, với mô hình v1 và quy tắc v2.

**Bản đầy đủ mất khoảng 11 phút, bản ngắn khoảng 7 phút.** Đây là thời gian dự kiến, hãy đo lại khi tập.

Giao diện dùng tiếng Anh vì đề bài yêu cầu. Tên nút và dòng chữ trên màn hình được giữ nguyên để dễ tìm, còn phần nói là
tiếng Việt.

**Các tài liệu khác của dự án:**

| Tài liệu | Mở khi cần |
|---|---|
| [Hướng dẫn chạy](RUN_GUIDE.vi.md) | Bật MessageSafe, kết nối điện thoại, xử lý lỗi |
| [Dữ liệu](DATA.vi.md) | Nguồn tin nhắn, cách làm sạch, cách chia tập, database |
| [API](API.vi.md) | Đăng nhập, phân quyền, ý nghĩa của từng kết quả |
| [Kịch bản kiểm thử](TEST_SCENARIOS.vi.md) | Những gì đã kiểm tra, [thiết bị còn phải thử](TEST_SCENARIOS.vi.md#3-thiết-bị-còn-phải-thử), [đo thời gian làm tác vụ](TEST_SCENARIOS.vi.md#4-đo-thời-gian-làm-tác-vụ) |
| [Kế hoạch](PLAN.md) (tiếng Anh) | Việc đã xong, việc còn lại |

**Nội dung:**

1. [Ba ý người xem cần nhớ](#1-ba-ý-người-xem-cần-nhớ)
2. [Chuẩn bị](#2-chuẩn-bị)
3. [Các bước demo](#3-các-bước-demo)
4. [Khi gặp sự cố](#4-khi-gặp-sự-cố)
5. [Câu hỏi dễ gặp](#5-câu-hỏi-dễ-gặp)
6. [Tin nhắn để thử trực tiếp](#6-tin-nhắn-để-thử-trực-tiếp)
7. [Yêu cầu của đề bài nằm ở bước nào](#7-yêu-cầu-của-đề-bài-nằm-ở-bước-nào)
8. [Nguồn tham khảo](#8-nguồn-tham-khảo)

## 1. Ba ý người xem cần nhớ

1. **Spam và lừa đảo là hai câu hỏi khác nhau.** MessageSafe trả lời riêng từng câu và không bao giờ kết luận một tin *là*
   lừa đảo.
2. **Hệ thống hỗ trợ, con người quyết định.** Khi chưa đủ căn cứ, hệ thống nói thẳng như vậy.
3. **Nhóm tự đo lỗi của mình.** Người dùng thấy được các lỗi đó và tự chọn loại lỗi nào đáng ngại hơn.

## 2. Chuẩn bị

### Hôm trước

1. Tắt Wi-Fi, tập trọn kịch bản một lần và đo thời gian.
2. Bật lại Wi-Fi rồi **làm lại từ đầu**, để các mã `MSG-001` và `RUN-002` khớp với kịch bản. Việc này xóa hết hồ sơ đã
   lưu trên máy đó.

   | Có Docker | Không có Docker |
   |---|---|
   | `docker compose down -v`, rồi `docker compose up -d --build --wait` | `Ctrl + C`, xóa thư mục `local-data`, rồi `uv run start.py` |

3. Kết nối lại điện thoại, vì máy tính vừa tạo chứng chỉ mới: cắm cáp, chạy hai dòng `adb reverse`, chọn **Change** ở trang
   đăng nhập của app rồi so mã ([cách làm](RUN_GUIDE.vi.md#kết-nối-có-mã-hóa)).
4. Từ lúc đó đến giờ demo, không lưu hồ sơ nào và không chạy mô phỏng nào.
5. Cài MessageSafe lên thêm một laptop dự phòng. Cùng phiên bản thì kết quả giống hệt nhau.

**Để chiếu màn hình điện thoại**, có thể dùng [scrcpy](https://github.com/Genymobile/scrcpy). Công cụ này hiện màn hình điện
thoại trong một cửa sổ trên máy tính, qua chính sợi cáp đó. Trên Ubuntu, hãy tải file từ
[trang dành cho Linux](https://github.com/Genymobile/scrcpy/blob/master/doc/linux.md), đừng cài bằng `apt` vì bản ở đó quá
cũ. Mở scrcpy trước khi chạy hai dòng `adb reverse`. Nhóm chưa thử scrcpy với MessageSafe, nên hãy thử khi tập.

### Mười phút trước giờ demo

| Kiểm tra | Phải thấy |
|---|---|
| Sạc, thông báo | Đã cắm sạc. Đã tắt thông báo trên laptop và điện thoại |
| Chrome, cửa sổ 1 | <https://localhost:8443>, đăng nhập bằng `analyst`, trang **Scan message** |
| Chrome, cửa sổ 2, ẩn danh | Cùng địa chỉ, đăng nhập bằng `admin`, trang **Audit log** |
| Bốn con số ở đầu cửa sổ 1 | 160, 18, 7, 5 |
| **Saved samples**, **My cases** ở cửa sổ 1 | "No saved cases yet" |
| Điện thoại | Đăng nhập bằng `analyst`. **Home** hiện đúng bốn con số đó |
| Cỡ chữ của trình duyệt | Người ngồi hàng cuối đọc được |
| Bộ gõ tiếng Việt | Gõ được tiếng Việt có dấu trong Chrome |

### Cách gọi các từ trên màn hình

Mọi người nên gọi giống nhau:

| Trên màn hình | Cách nói |
|---|---|
| **Spam score** | Điểm spam |
| **Low**, **Uncertain**, **High** | Thấp, chưa chắc chắn, cao |
| **Not enough evidence** | Chưa đủ căn cứ |
| **Scam warning signs** | Dấu hiệu lừa đảo |
| **Needs review**, **To review** | Tin cần người xem lại |
| **Low up to**, **High from** | Ngưỡng thấp, ngưỡng cao |
| **Seed** | Số quyết định cách chọn tin. Cùng seed thì được đúng những tin đó |
| **Cost per message** | Chi phí trung bình mỗi tin. Một lỗi tính là 10, một lần xem lại tính là 1 |
| **Macro-F1** | Trung bình điểm F1 của tin spam và tin thường, nên tin spam tuy ít vẫn được coi trọng ngang tin thường |
| **Audit log** | Nhật ký thao tác |

Màn hình dùng dấu chấm cho số thập phân: 0.955 trên màn hình là 0,955.

## 3. Các bước demo

| Bước | Ở đâu | Phút | Bản ngắn |
|---|---|---|---|
| [1. Tổng quan](#bước-1-tổng-quan) | Web | 1 | Bỏ phần phát lại |
| [2. Tin bình thường](#bước-2-tin-bình-thường-kịch-bản-a) | Web | ½ | Có |
| [3. Tin báo trúng thưởng](#bước-3-tin-báo-trúng-thưởng-kịch-bản-b1) | Web | 1 | Có |
| [4. Tin chưa đủ căn cứ](#bước-4-tin-chưa-đủ-căn-cứ-kịch-bản-b2) | Web | ½ | Có |
| [5. Tin tiếng Việt giả danh ngân hàng](#bước-5-tin-tiếng-việt-giả-danh-ngân-hàng-kịch-bản-b3) | Web | 1½ | Có |
| [6. So sánh ba mô hình](#bước-6-so-sánh-ba-mô-hình) | Web | 1½ | Chỉ **Test results** |
| [7. Nếu đổi ngưỡng thì sao?](#bước-7-nếu-đổi-ngưỡng-thì-sao) | Web | 2 | Chỉ hai dòng đầu |
| [8. Điện thoại](#bước-8-điện-thoại) | Điện thoại, web | 1½ | Có |
| [9. Quản trị viên](#bước-9-quản-trị-viên) | Web | ½ | Không |
| [10. Giới hạn](#bước-10-giới-hạn) | | 1 | Có |

Nếu có ba người nói, đổi người sau bước 5 và sau bước 7.

### Bước 1. Tổng quan

| Làm | Màn hình hiện |
|---|---|
| Bấm **Start replay**, vừa để chạy vừa giải thích, 16 giây | Từng tin lần lượt đến. Cuối cùng có 160 tin, 18 tin điểm spam cao, 7 tin cần xem lại, 5 cảnh báo lừa đảo |
| Bấm vào ô **Scam warnings** | Danh sách còn năm tin |
| Bấm vào tin đầu tiên, `UCI-0094` | Bên phải: nội dung tin, điểm spam và các dấu hiệu lừa đảo |

**Nói:**

- "Thưa thầy cô và các bạn, MessageSafe giúp người dùng đánh giá một tin nhắn. Mỗi tin có hai kết quả riêng."
- "Điểm spam đến từ một mô hình học trên bộ dữ liệu công khai gồm 5.574 tin nhắn. Cảnh báo lừa đảo đến từ mười một quy tắc
  do nhóm em tự viết."
- "Đây là những tin được chuẩn bị sẵn. MessageSafe không kết nối với nhà mạng nào, không đọc và cũng không gửi SMS."

### Bước 2. Tin bình thường (kịch bản A)

| Làm | Màn hình hiện |
|---|---|
| Bấm **Everyday English message**, rồi **Analyze sample** | Điểm spam 1 / 100, Low. Không có cảnh báo lừa đảo. "No clear warning signs" |

**Nói:** "Hệ thống không nói tin này an toàn. Hệ thống chỉ nói chưa thấy dấu hiệu rõ ràng, vì không ai có thể bảo đảm hơn
thế."

### Bước 3. Tin báo trúng thưởng (kịch bản B1)

| Làm | Màn hình hiện |
|---|---|
| Bấm **English prize spam**, rồi **Analyze sample** | Điểm spam 99 / 100, High. "Caution: check the source" |
| Chỉ vào **What moved the score most** | Số tiền, số điện thoại và chữ "call" đẩy điểm về phía spam |
| Chỉ vào **Scam warning signs** | 4 điểm: "Promises a prize or a gift" (báo trúng thưởng hoặc tặng quà) và "Puts you under time pressure" (thúc ép về thời gian) |

**Nói:**

- "Mô hình tự giải thích được. Phần **How the score adds up** cho thấy toàn bộ phép tính."
- "Những chữ gạch chân màu đỏ là chỗ khớp với quy tắc. Từ ba điểm trở lên hệ thống mới cảnh báo, tin này được bốn điểm."
- "Ở đây hai kết quả cùng chỉ về một hướng. Không phải lúc nào cũng vậy."

### Bước 4. Tin chưa đủ căn cứ (kịch bản B2)

| Làm | Màn hình hiện |
|---|---|
| Bấm **Too short to judge**, rồi **Analyze sample** | "Not enough evidence" và không có điểm. "Review it yourself" |

**Nói:** "Tin này chỉ có hai từ, mô hình chưa đủ căn cứ. Thay vì đoán, hệ thống để người dùng quyết định. Khi kiểm tra, 23
trong 1.019 tin rơi vào trường hợp này, và cả 23 đều là tin thường."

### Bước 5. Tin tiếng Việt giả danh ngân hàng (kịch bản B3)

| Làm | Màn hình hiện |
|---|---|
| Bấm **Fake bank asking for an OTP, in Vietnamese**, rồi **Analyze sample** | "Made up for this demo, never used for any metric". Không có điểm spam. Cảnh báo lừa đảo 10 điểm với năm dấu hiệu. "Verify the source" |
| Bấm **Save case**, chọn **Checking source**, gõ `Tôi sẽ gọi số in trên thẻ`, bấm **Save case** | "Saved as MSG-001." |
| Bấm **Open** trong thông báo này trong vòng 6 giây, hoặc mở **Saved samples**, **My cases** | Nội dung đã lưu. Số điện thoại thành `[PHONE]`, đường link thành `[LINK]` |
| Bấm **Export log** | File `messagesafe-cases.csv` có quyết định và lý do |
| Bấm **Clear message** và xác nhận | "The message text was cleared. The result stays." |

**Nói:**

- "Tin này do nhóm em tự soạn và có ghi rõ là tin demo. Nhóm em không bao giờ dùng những tin như vậy để đo kết quả."
- "Mô hình chỉ học tiếng Anh nên tin này không có điểm spam. Bộ quy tắc thì hiểu tiếng Việt, cả có dấu lẫn không dấu. Hệ
  thống tìm thấy năm dấu hiệu: hỏi mã OTP, dọa khóa tài khoản, có đường link, nhắc tên ngân hàng và thúc ép về thời gian."
- "Người dùng tự quyết định và ghi lại lý do. Đến lúc này hệ thống mới lưu, và số điện thoại, đường link, mã số đều được
  che trước khi lưu."

### Bước 6. So sánh ba mô hình

| Làm | Màn hình hiện |
|---|---|
| Trong **Saved samples**, mở **Prepared samples** | Mỗi tin mẫu có điểm của cả ba mô hình |
| Chỉ vào **Spam without any scam sign** | 99, 99, 99, không có cảnh báo lừa đảo |
| Chỉ vào **Fake bank asking for a code, in English** | 19, 10, 12, có cảnh báo lừa đảo |
| Mở **Model lab**, **Test results** | Naive Bayes 0.955, Logistic Regression 0.960, Linear SVM 0.960 |
| Chỉ vào ma trận nhầm lẫn | Bắt được 106 trong 119 tin spam, báo nhầm 3 trong 900 tin thường |

**Nói:**

- "Hai tin mẫu này cho thấy vì sao một con số là chưa đủ. Tin đầu là spam nhưng không có dấu hiệu lừa đảo nào. Tin sau là
  kiểu lừa đảo điển hình, nhưng các mô hình spam gần như không phản ứng."
- "Nhóm em kiểm tra trên 1.019 tin được để riêng đến cuối cùng. Chênh lệch giữa ba mô hình nằm trong sai số, nên nhóm em
  không nói mô hình nào thắng."
- "Một mô hình gọi mọi tin là tin thường vẫn đúng 88%. Vì vậy nhóm em báo cáo Macro-F1, không báo cáo accuracy."

### Bước 7. Nếu đổi ngưỡng thì sao?

| Làm | Màn hình hiện |
|---|---|
| Trong **Model lab**, mở **Simulation** | `RUN-001`: bắt được 18 trong 19 tin spam, 7 tin cần xem lại, chi phí 0.044 |
| Bấm vào nút kéo của **High from**, bấm phím mũi tên phải chín lần đến khi hiện 99, rồi bấm **Run simulation** | "RUN-001 compared with RUN-002". Tin cần xem lại 7 → 10, chi phí 0.044 → 0.063, "3 messages changed" |
| Bấm **Repeat with 30 seeds** | Trung bình 7.9 và 10.5 tin cần xem lại, chi phí 0.060 và 0.076 |
| Bấm **Suggest thresholds** | Gợi ý: 10 và 90. Nếu chỉ dùng một ngưỡng duy nhất, chi phí là 0.096 thay vì 0.059 |

**Nói:**

- "Nếu từ 99 điểm trở lên mới gọi là cao, thay vì 90, thì sao? Hai lần chạy dùng cùng 160 tin, nên mọi khác biệt đều do thay
  đổi này."
- "Người dùng phải xem lại thêm ba tin mà không được lợi gì, vì vốn dĩ không có tin nào bị báo nhầm."
- "Đây không phải do may rủi. Lấy 30 nhóm tin khác nhau, kết quả vẫn như vậy."
- "Hệ thống cũng làm được chiều ngược lại: người dùng cho biết mỗi loại lỗi tệ đến mức nào, hệ thống gợi ý ngưỡng. Nếu một lỗi
  tệ bằng mười lần xem lại thì 10 và 90 là hợp lý. Ngưỡng mặc định của nhóm em từ đó mà ra."

### Bước 8. Điện thoại

| Làm | Màn hình hiện |
|---|---|
| Điện thoại, **Home**: chạm **Fake bank asking for an OTP, in Vietnamese**, rồi **Analyze sample** | Kết quả giống hệt bước 5 |
| Chọn **Checking source**, chạm **Save case** | "Saved as MSG-002." |
| Web: **Saved samples**, **My cases**. Nếu chưa thấy, bấm F5 | `MSG-002` |
| Điện thoại, **Replay**: chạm nút phát, rồi chạm một chấm trong biểu đồ | Các tin đến theo thứ tự thời gian. Chạm vào chấm nào thì mở tin đó |
| Quay lại. Ở phần **Try other settings**, kéo nút bên phải đến 99, chạm **Run again** | "RUN-003 compared with RUN-001", "3 messages changed" |
| Viết ghi chú, chạm **Save note** | "Note saved for RUN-003." |
| Web: **Model lab**, **Simulation**, **Show run**: `RUN-003` | "Exactly the same result as RUN-002 for every message." |

Kéo đến 98 cũng cho kết quả giống 99. Đừng kéo đến 100: không tin nào đạt mức đó, nên sẽ không còn tin nào là High.

**Nói:**

- "Điện thoại dùng chung máy chủ và database với web, nên hồ sơ vừa lưu có ngay trên web."
- "Cùng một câu hỏi thì hai thiết bị cho cùng một câu trả lời. Mã kết quả chứng minh điều đó."
- "App không có quyền đọc SMS. Thầy cô có thể kiểm tra trong phần cài đặt của điện thoại."

### Bước 9. Quản trị viên

| Làm | Màn hình hiện |
|---|---|
| Cửa sổ 2: tải lại trang **Audit log** | Ai đã lưu, xuất, xóa nội dung hồ sơ và ai đã chạy mô phỏng. Không có nội dung tin nhắn |
| Mở **Saved samples**, **My cases** | "No saved cases yet" |

**Nói:** "Quản trị viên thấy ai đã làm gì, nhưng không thấy nội dung tin nhắn. Hồ sơ đã lưu chỉ người lưu mới xem được."

### Bước 10. Giới hạn

**Nói:**

- "MessageSafe có giới hạn, và nhóm em muốn nói rõ. Điểm spam chỉ dùng được cho tiếng Anh, và bộ dữ liệu công khai này có từ
  năm 2011."
- "Dữ liệu này không có nhãn lừa đảo. Vì vậy nhóm em biết các quy tắc báo nhầm 1 trong 900 tin thường, nhưng chưa biết chúng
  bắt được bao nhiêu tin lừa đảo. Nhóm em đang thu thập tin tiếng Việt để đo điều này."
- "Tên người và địa chỉ nhà chưa được che. App cần laptop chạy máy chủ, nhưng không cần internet."
- "Điều nhóm em mong mọi người nhớ: hai kết quả riêng, một câu 'chưa đủ căn cứ' trung thực, và con người là người quyết
  định. Nhóm em xin cảm ơn."

Nếu đến lúc đó đã đo xong trên tin tiếng Việt, hãy nói kết quả đó thay cho ý thứ hai.

## 4. Khi gặp sự cố

| Sự cố | Cách xử lý |
|---|---|
| Web không mở được | Có Docker: `docker compose ps` phải hiện `healthy` ba lần, nếu không thì chạy `docker compose up -d --wait`. Không có Docker: `uv run start.py` |
| Điện thoại báo "The server cannot be reached" | Chạy lại `adb reverse tcp:8000 tcp:8000` và `adb reverse tcp:8443 tcp:8443`. Mỗi lần cắm lại cáp đều phải làm việc này |
| Điện thoại báo "This is a different server, or it has a new certificate" | Ở trang đăng nhập: **Change**, **Save**, rồi so mã lại |
| Điện thoại không dùng được | Thu hẹp cửa sổ trình duyệt bằng cỡ màn hình điện thoại, trang web tự co lại cho vừa. Hoặc đăng nhập trên laptop dự phòng |
| "Too many wrong passwords" | Chờ một phút. Mật khẩu nằm trong file `.env` |
| Mã hiện ra là `MSG-003` hoặc `RUN-004`, khác với kịch bản | Không có gì hỏng, chỉ là trước đó có người đã lưu. Cứ tiếp tục và đọc mã đang thấy |
| Một con số trong kết quả khác với kịch bản | Nói thẳng rồi tiếp tục. Sau buổi demo, kiểm tra xem có ai đã đổi quy tắc không (**Safety guide**) |
| Laptop bị hỏng | Chuyển sang laptop dự phòng, làm tiếp từ bước 2. Kết quả giống hệt |

## 5. Câu hỏi dễ gặp

**Vì sao chọn Logistic Regression?**
Vì mô hình này có Macro-F1 cao nhất khi kiểm định chéo trên tập huấn luyện: 0,969, so với 0,968 của Linear SVM và 0,962 của
Naive Bayes. Nhóm em chọn trước khi xem kết quả trên tập test. Trên tập test, chênh lệch nằm trong sai số.

**Tin spam rất ít, nhóm xử lý thế nào?**
Khi huấn luyện, mỗi tin spam được tính nặng hơn. Với Logistic Regression, cách này nâng Macro-F1 khi kiểm định chéo từ 0,958
lên 0,969.

**Ngưỡng 10 và 90 từ đâu ra?**
Từ chi phí. Nếu một lỗi tệ bằng mười lần xem lại, thì nên xem lại những tin có xác suất spam từ 10% đến 90%. Ý tưởng này gọi
là quy tắc Chow, có từ năm 1970 ([bài tổng quan](https://arxiv.org/abs/2107.11277)). Một lỗi tệ bằng mười lần xem lại là giả
định của nhóm em. Người dùng thay đổi được trong phần mô phỏng.

**Vì sao ngưỡng được gợi ý không phải lúc nào cũng rẻ nhất?**
Công thức cho kết quả tốt nhất về trung bình, nếu điểm spam chính xác. Còn cặp ngưỡng rẻ nhất được chọn cho vừa khít đúng
những tin này, nên một phần là nhờ may. Trang web hiện cả hai.

**Hệ thống bắt được bao nhiêu tin lừa đảo?**
Nhóm em chưa biết. Dữ liệu công khai này chỉ ghi tin nào là spam. Nhóm em mới đo được chiều ngược lại: báo nhầm 1 trong 900
tin thường.

**Vì sao phần lừa đảo dùng quy tắc mà không dùng mô hình?**
Dữ liệu của đề bài chỉ có nhãn spam và ham, và không tin nào chứa chữ OTP, nên mô hình không thể học dấu hiệu lừa đảo từ đó.
Quy tắc thì giải thích được từng cái, và quản trị viên đổi được. Mỗi lần đổi là một phiên bản mới. Có bộ dữ liệu công khai
khác có nhãn lừa đảo, ví dụ [5.971 tin tiếng Anh của Mishra và Soni](https://data.mendeley.com/datasets/f45bkkt8pr/1). Huấn
luyện một mô hình trên bộ đó để so với bộ quy tắc là hướng phát triển tiếp theo.

**Mười một quy tắc từ đâu ra?**
Nhóm em tự viết, dựa trên các thủ đoạn quen thuộc, và kiểm tra trên tập huấn luyện.
[Cẩm nang của Cục An toàn thông tin](https://tuphap.hatinh.gov.vn/storage/files/1/5KYNANGPHONGTRANHLDTT_FN-600%20%281%29.pdf)
cũng mô tả những dấu hiệu này.

**Vì sao tin tiếng Việt không có điểm spam?**
Mô hình chỉ học từ tin tiếng Anh, nên chấm tin tiếng Việt thì chỉ là đoán. Các dấu hiệu lừa đảo vẫn dùng được cho tiếng Việt.
Có một [bài báo năm 2016](https://arxiv.org/abs/1705.04003) mô tả bộ 6.599 tin tiếng Việt có nhãn spam. Huấn luyện thêm trên
một bộ như vậy là hướng phát triển tiếp theo.

**Vì sao giao diện dùng tiếng Anh?**
Vì đề bài yêu cầu. Lời giải thích của các cảnh báo đã có sẵn tiếng Việt trong hệ thống, nên sau này thêm được giao diện tiếng
Việt.

**Tin OTP thật có bị cảnh báo không?**
Không. Trong **Scan message**, bấm **More samples** rồi chọn dòng **Genuine OTP notice, in Vietnamese**. Cột **Scam warning**
ghi "None". Hỏi xin mã mới là dấu hiệu, còn gửi mã cho mình thì không.

**Vì sao phải giữ các tin giống nhau trong cùng một phần khi chia dữ liệu?**
Vì người gửi spam dùng lại một mẫu tin rất nhiều lần. Nếu chia ngẫu nhiên, bản gần giống của các tin test sẽ nằm trong tập
huấn luyện. Khi đó tỉ lệ báo nhầm trông thấp hơn thực tế: 0,32% thay vì 0,48%.

**Kết quả có lặp lại được không?**
Có. Nhóm em chạy 15 cấu hình, mỗi cấu hình năm lần, và lần nào kết quả của từng tin cũng giống hệt. Mỗi lần chạy có một mã kết
quả để đối chiếu.

**Mẫu thiết kế ghi "Analyze offline". App có chạy offline không?**
App chạy được khi không có internet, nhưng cần máy chủ trên laptop. Mọi kết quả đều đến từ một nơi, nên web và điện thoại không
bao giờ cho kết quả khác nhau.

**Vì sao trình duyệt cảnh báo khi mở địa chỉ này?**
Vì chứng chỉ do chính laptop này tạo ra. Kết nối vẫn được mã hóa, nhưng chưa có tổ chức nào xác nhận nhóm em là ai. Với địa
chỉ `localhost` thì không tổ chức nào xác nhận được, vì máy nào cũng dùng địa chỉ này cho chính nó. App hiện một mã để nhóm
em so một lần, và sau đó từ chối mọi máy chủ khác.

**Tin nhắn nhập vào có bị lưu lại không?**
Không. Khi phân tích, hệ thống không lưu và không ghi log nội dung tin. Chỉ **Save case** mới lưu, sau khi đã che thông tin.
Người dùng có thể xóa nội dung hoặc xóa cả hồ sơ bất cứ lúc nào.

**Vì sao đây là hệ hỗ trợ ra quyết định?**
Hệ thống đưa ra căn cứ, cho biết chắc chắn đến đâu và khuyến nghị hành động. Con người quyết định và ghi lại lý do. Phần mô
phỏng cho thấy một cài đặt sẽ dẫn đến điều gì trước khi đem ra dùng.

**Điểm 10 sao lại là Uncertain, trong khi Low tính đến 10?**
Đó là tin mẫu **Fake bank asking for a code, in English**. Giá trị chính xác là 10,06, cao hơn ngưỡng một chút. Màn hình hiện
số đã làm tròn.

**Hệ thống chạy nhanh không?**
Trên laptop của nhóm em, phân tích một tin mất khoảng 13 mili giây, một mô phỏng mới mất khoảng 42.

Chi tiết hơn: [dữ liệu](DATA.vi.md), [API](API.vi.md), [kiểm thử](TEST_SCENARIOS.vi.md).

## 6. Tin nhắn để thử trực tiếp

Nếu có người muốn xem thêm, hãy gõ một trong các tin sau. Kết quả đã được kiểm tra trước:

| Tin nhắn | Kết quả |
|---|---|
| `Mẹ ơi con đổi số mới, chuyển giúp con 2 triệu` | Không có điểm spam. Cảnh báo lừa đảo 6 điểm |
| `Tai khoan cua ban bi khoa, vui long gui ma OTP de mo lai` | Không có điểm spam. Cảnh báo lừa đảo 6 điểm, dù tin không có dấu |
| `Tối nay 7h mình học nhóm ở thư viện nhé` | Không có điểm spam, không có cảnh báo lừa đảo. "Review it yourself" |
| `Cho mình mượn 500k nhé, mai mình trả` | Không có điểm spam. Cảnh báo lừa đảo 3 điểm. **Nếu đúng là bạn bè thì đây là báo nhầm**, nhưng gọi xác nhận trước khi chuyển tiền vẫn là lời khuyên đúng |
| `Mom, I lost my phone. This is my new number. Please send 200 dollars today` | Điểm spam 2, Low. Cảnh báo lừa đảo 6 điểm |
| `Please buy 3 Apple gift cards and send me the codes` | Điểm spam 2, Low. Cảnh báo lừa đảo 3 điểm |
| `Your OTP code is 482913. Never share it with anyone.` | Điểm spam 17, Uncertain. Không có cảnh báo lừa đảo |
| `See you at the station tonight` | Điểm spam 1, Low. Không có cảnh báo lừa đảo |
| `You spent $45.20 at Starbucks. Reply STOP to end alerts.` | Điểm spam 99, High. **Đây là lỗi của hệ thống**, và là ví dụ tốt cho phần giới hạn: dữ liệu cũ không có loại tin này |

Nếu hệ thống đánh giá sai tin của người xem, hãy nói thẳng là sai. Rồi giải thích: đó là lý do con người phải là người quyết
định.

## 7. Yêu cầu của đề bài nằm ở bước nào

| Yêu cầu | Bước |
|---|---|
| Hai SMS từ tập test, một ham và một spam, đã loại thông tin định danh | 2, 3 |
| So sánh mô hình | 6 |
| Ví dụ tiếng Việt hoàn toàn giả cho phần cảnh báo, gắn nhãn DEMO, không dùng để đánh giá | 5 |
| Trạng thái chưa đủ căn cứ | 4 |
| Phân biệt sàng lọc spam với phát hiện lừa đảo, đo lỗi cảnh báo nhầm | 3, 5, 6, 10 |
| Lọc, chọn đối tượng, xem giải thích | 1, 3 |
| Xử lý theo kịch bản, xuất nhật ký | 5 |
| Mô phỏng theo seed, what-if, so sánh A/B, nhiều seed | 7 |
| Mobile: tổng quan, cảnh báo, chi tiết, đổi ngưỡng, gửi yêu cầu chạy, ghi chú | 8 |
| Web và mobile hiện cùng dữ liệu, cùng run ID và phiên bản | 8 |
| Chỉ dùng dữ liệu chuẩn bị sẵn, không đọc SMS, không gửi tin, không liên hệ số trong dữ liệu | 1, 8 |
| Phân quyền, audit, bảo vệ văn bản người dùng | 5, 9 |

## 8. Nguồn tham khảo

Tất cả các trang được mở ngày 02/01/2027. Mọi con số trong các bước đều lấy từ chính MessageSafe. Các tài liệu khác có danh
sách nguồn riêng ở cuối.

| Nguồn | Dùng cho |
|---|---|
| [SMS Spam Collection](https://archive.ics.uci.edu/dataset/228/sms+spam+collection), UCI Machine Learning Repository, 2011 | Bước 1 và 10: 5.574 tin nhắn và năm công bố |
| [f1_score](https://scikit-learn.org/stable/modules/generated/sklearn.metrics.f1_score.html), scikit-learn | Bước 6: Macro-F1 nghĩa là gì |
| [Machine Learning with a Reject Option: A survey](https://arxiv.org/abs/2107.11277), Hendrickx và các đồng tác giả, 2021 | Bước 7 và câu hỏi về ngưỡng 10 và 90 |
| [SMS Phishing Dataset](https://data.mendeley.com/datasets/f45bkkt8pr/1), Mishra và Soni, 2022 | Câu hỏi vì sao dùng quy tắc mà không dùng mô hình |
| [Kỹ năng nhận diện và phòng chống lừa đảo trực tuyến](https://tuphap.hatinh.gov.vn/storage/files/1/5KYNANGPHONGTRANHLDTT_FN-600%20%281%29.pdf), Cục An toàn thông tin, 2024 | Câu hỏi về mười một quy tắc |
| [Content-based Approach for Vietnamese Spam SMS Filtering](https://arxiv.org/abs/1705.04003), Pham và Le-Hong, 2016 | Câu hỏi về tin tiếng Việt |
| [Certificates for localhost](https://letsencrypt.org/docs/certificates-for-localhost/), Let's Encrypt | Câu hỏi vì sao trình duyệt cảnh báo |
| [scrcpy](https://github.com/Genymobile/scrcpy) và [trang dành cho Linux](https://github.com/Genymobile/scrcpy/blob/master/doc/linux.md) | Phần 2: chiếu màn hình điện thoại |
