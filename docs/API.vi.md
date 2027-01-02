# Tài liệu API

*English version: [API.md](API.md)*

Web và app Android dùng chung một HTTP API. Tài liệu này dành cho người muốn sửa web hoặc app, hoặc muốn tự gọi API. Tài liệu
giải thích cách đăng nhập, từng chức năng làm gì và kết quả trả về có nghĩa gì.

**Bản trực tiếp nằm ở <http://localhost:8000/docs>.** Trang đó liệt kê mọi trường dữ liệu, và bạn thử được từng chức năng
ngay trong trình duyệt, không cần internet. Trang được tạo ra từ code, nên nếu có chỗ khác với tài liệu này thì hãy tin trang
đó.

Trong tài liệu này, số thập phân dùng dấu chấm như trong code.

1. [Địa chỉ](#1-địa-chỉ)
2. [Thử lần đầu](#2-thử-lần-đầu)
3. [Đăng nhập](#3-đăng-nhập)
4. [Tất cả chức năng](#4-tất-cả-chức-năng)
5. [Ý nghĩa của kết quả](#5-ý-nghĩa-của-kết-quả)
6. [Lỗi](#6-lỗi)
7. [Quy tắc chung](#7-quy-tắc-chung)
8. [Sau khi sửa API](#8-sau-khi-sửa-api)
9. [Nguồn tham khảo](#9-nguồn-tham-khảo)

## 1. Địa chỉ

Hãy bật MessageSafe trước ([cách bật](RUN_GUIDE.vi.md)). Cùng một API trả lời ở cả ba địa chỉ sau:

| Địa chỉ | Dùng cho |
|---|---|
| `http://localhost:8000/api/v1` | Các chương trình trên máy đang chạy MessageSafe, và app Android qua cáp USB |
| `http://localhost:5173/api/v1` | Web. Máy chủ của web chuyển tiếp các yêu cầu |
| `https://localhost:8443/api/v1` | Như trên nhưng qua https, cho cả web và app. Không có khi dùng `make dev` |

Bản mô tả cho máy đọc (OpenAPI) nằm ở <http://localhost:8000/api/openapi.json>. Yêu cầu và kết quả đều là JSON, trừ hai chức
năng tải file CSV.

## 2. Thử lần đầu

Các lệnh này dành cho Linux và macOS. Trên Windows, hãy mở trang <http://localhost:8000/docs>: chọn **Authorize**, đăng nhập
rồi thử các chức năng đó ở đấy. Chạy lệnh trong thư mục dự án, vì các dòng đầu đọc mật khẩu từ file `.env`.

```bash
API=http://localhost:8000/api/v1
PASSWORD=$(grep DEMO_PASSWORD .env | cut -d= -f2)

# Đăng nhập và giữ lại access token
TOKEN=$(curl -s $API/auth/login -H "Content-Type: application/json" \
  -d "{\"username\": \"analyst\", \"password\": \"$PASSWORD\", \"client\": \"mobile\"}" \
  | sed 's/.*"access_token":"\([^"]*\)".*/\1/')

# Kiểm tra một tin nhắn. Không lưu gì cả
curl -s $API/analyze -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"text": "Please buy 3 Apple gift cards and send me the codes"}'

# Cùng các tin như RUN-001, nhưng High bắt đầu từ 0.99 thay vì 0.9
curl -s $API/runs -H "Authorization: Bearer $TOKEN" -H "Content-Type: application/json" \
  -d '{"seed": 42, "high": 0.99, "parent_id": 1}'
```

Kết quả của lệnh cuối có `"needs_review":10`. Ở `RUN-001`, con số này là 7.

## 3. Đăng nhập

`POST /auth/login` trả về hai token.

| | Access token | Refresh token |
|---|---|---|
| Dùng cho | Mọi yêu cầu, trong header `Authorization: Bearer ...` | Chỉ để lấy cặp token mới từ `POST /auth/refresh` |
| Thời hạn | 15 phút | Dùng một lần. Phiên đăng nhập kết thúc sau 7 ngày kể từ lúc nhập mật khẩu |
| Web (`"client": "web"`) | Trong kết quả, chỉ giữ trong bộ nhớ | Trong một cookie mà script không đọc được, và chỉ được gửi tới `/api/v1/auth` |
| App Android (`"client": "mobile"`) | Trong kết quả, chỉ giữ trong bộ nhớ | Trong kết quả, giữ ở vùng lưu trữ đã mã hóa của điện thoại |

- **Đăng xuất có hiệu lực ngay.** Mỗi yêu cầu đều kiểm tra phiên đăng nhập trong database, không chỉ kiểm tra token.
- **Refresh token bị sao chép không dùng được lâu.** Khi một token được dùng lần thứ hai, cả phiên đăng nhập kết thúc. Chỉ cho
  phép lặp lại trong vòng 10 giây, vì kết quả có thể bị mất trên đường truyền.
- **Năm lần sai mật khẩu** liên tiếp sẽ khóa tên tài khoản đó trong một phút.

Có ba vai trò. Vai trò sau làm được mọi việc của vai trò trước:

| Vai trò | Được làm |
|---|---|
| `viewer` | Kiểm tra tin nhắn, quản lý hồ sơ của mình, xem các mô phỏng, kết quả của mô hình và các quy tắc |
| `analyst` | Thêm: chạy mô phỏng, thử nhiều seed, xin gợi ý ngưỡng |
| `admin` | Thêm: sửa quy tắc cảnh báo lừa đảo và đọc nhật ký thao tác |

API kiểm tra vai trò ở mỗi yêu cầu. Web và app chỉ ẩn đi những gì người dùng không được làm. Quản trị viên không đọc được hồ
sơ của người khác.

## 4. Tất cả chức năng

Có 33 chức năng. Mọi địa chỉ đều bắt đầu bằng `/api/v1`. Cột **Vai trò** ghi vai trò thấp nhất được gọi.

### Đăng nhập và thiết bị

| Chức năng | Vai trò | Làm gì |
|---|---|---|
| `GET /health` | Không cần | Trả về `{"status": "ok"}` nếu API và database hoạt động |
| `POST /auth/login` | Không cần | Đăng nhập. Nội dung gửi: `username`, `password`, `client` (`web` hoặc `mobile`) |
| `POST /auth/refresh` | Không cần | Trả về token mới. Điện thoại gửi `refresh_token`. Trình duyệt gửi cookie của nó |
| `POST /auth/logout` | viewer | Kết thúc phiên đăng nhập này |
| `GET /auth/me` | viewer | Tên và vai trò của người đang đăng nhập |
| `GET /auth/sessions` | viewer | Mọi thiết bị mà người này đang đăng nhập |
| `DELETE /auth/sessions/{session_id}` | viewer | Đăng xuất một trong các thiết bị đó |

### Tin nhắn

| Chức năng | Vai trò | Làm gì |
|---|---|---|
| `POST /analyze` | viewer | Đánh giá một tin mà không lưu. Nội dung gửi: `text` (1 đến 2000 ký tự) hoặc `sample_id`, và nếu muốn thì thêm `model` |
| `GET /samples` | viewer | 16 tin mẫu, mỗi tin kèm kết quả của cả ba mô hình |

### Hồ sơ đã lưu

Mỗi người chỉ thấy hồ sơ của mình.

| Chức năng | Vai trò | Làm gì |
|---|---|---|
| `POST /cases` | viewer | Đánh giá một tin và lưu bản đã che. Nội dung gửi: một nguồn duy nhất, là `text`, hoặc `sample_id`, hoặc `run_id` kèm `position`. Nếu muốn thì thêm `model`, `decision` và `note` |
| `GET /cases` | viewer | Danh sách, mới nhất trước. Bộ lọc: `level`, `warned`, `language`, `decision` |
| `GET /cases/summary` | viewer | Các con số cho những ô trên đầu app |
| `GET /cases/export.csv` | viewer | Nhật ký quyết định dạng file, không có nội dung tin |
| `GET /cases/{case_id}` | viewer | Một hồ sơ kèm lời giải thích đầy đủ |
| `PATCH /cases/{case_id}` | viewer | Đổi `decision` (`pending`, `safe`, `spam`, `checking`) hoặc `note` |
| `POST /cases/{case_id}/clear` | viewer | Xóa hẳn nội dung tin. Kết quả, quyết định và lý do vẫn còn |
| `DELETE /cases/{case_id}` | viewer | Xóa cả hồ sơ |
| `POST /reset` | viewer | Xóa mọi hồ sơ và mô phỏng của chính mình |

### Mô phỏng

Mỗi mô phỏng đánh giá các tin từ tập validation. Đây là dữ liệu công khai, nên ai cũng xem được mọi mô phỏng.

| Chức năng | Vai trò | Làm gì |
|---|---|---|
| `POST /runs` | analyst | Chạy một mô phỏng và lưu lại. Mọi trường đều có giá trị mặc định: `seed` 42, `size` 160, `spam_rate` 0.12, `model` `logreg`, `low` 0.1, `high` 0.9, `costs`. Có thể thêm `parent_id` (lần chạy để so sánh) và `note` |
| `GET /runs` | viewer | Danh sách, mới nhất trước. Bộ lọc: `owner` (`all`, `me`, `demo`) |
| `GET /runs/{run_id}` | viewer | Cài đặt, phiên bản và kết quả của một lần chạy |
| `PATCH /runs/{run_id}` | analyst | Lưu `note`, chỉ cho lần chạy của mình |
| `GET /runs/{run_id}/items` | viewer | Các tin của một lần chạy, theo thứ tự đến. Bộ lọc: `level`, `warned`, `recommendation` |
| `GET /runs/{run_id}/items/{position}` | viewer | Một tin của lần chạy kèm lời giải thích đầy đủ |
| `GET /runs/{run_id}/export.csv` | viewer | Mọi tin của một lần chạy kèm kết quả, dạng file |
| `GET /runs/compare?a=1&b=2` | viewer | Những tin thay đổi giữa hai lần chạy trên cùng các tin |
| `POST /runs/sweep` | analyst | Lặp lại cài đặt `a`, và nếu muốn thì cả `b`, với các seed từ 1 đến `seeds` (5 đến 100). Không lưu gì |
| `POST /runs/thresholds` | analyst | Gợi ý ngưỡng theo `costs` và `model` được gửi lên |

### Mô hình, quy tắc và nhật ký thao tác

| Chức năng | Vai trò | Làm gì |
|---|---|---|
| `GET /models/current` | viewer | Mọi kết quả đo của ba mô hình |
| `GET /rules` | viewer | Các quy tắc cảnh báo đang dùng, kèm điểm và cụm từ |
| `GET /rules/revisions` | viewer | Mọi phiên bản của bộ quy tắc: khi nào, ai, vì sao |
| `PUT /rules` | admin | Bật, tắt quy tắc hoặc đổi điểm (1 đến 3). Nội dung gửi: `based_on` (phiên bản được sửa), `rules`, `note` (lý do, ít nhất 3 ký tự) |
| `GET /audit` | admin | Ai đã làm gì và khi nào. Bộ lọc: `action`, `username` |

## 5. Ý nghĩa của kết quả

### Một tin đã được đánh giá

Đây là kết quả của `POST /analyze` cho tin mẫu `S02`, đã rút gọn:

```json
{
  "text": "URGENT! Your mobile was awarded a £1,500 Bonus Caller Prize on [NUMBER]. Our final attempt 2 contact U! Call [PHONE]",
  "language": "en",
  "spam": {
    "level": "high",
    "score": 99,
    "probability": 0.9993,
    "why_insufficient": null,
    "phrases": [
      { "text": "[money]", "weight": 2.0853, "spans": [{ "start": 34, "end": 40 }] },
      { "text": "[phone]", "weight": 2.0006, "spans": [{ "start": 109, "end": 116 }] }
    ],
    "start": -5.3765,
    "rest": 1.9414,
    "scores": { "nb": 99, "logreg": 99, "svm": 99 }
  },
  "warnings": {
    "active": true,
    "points": 4,
    "warning_from": 3,
    "signs": [
      {
        "id": "prize",
        "weight": 3,
        "title": { "en": "Promises a prize or a gift", "vi": "Báo trúng thưởng hoặc tặng quà" },
        "reason": { "en": "You cannot win a draw you never entered.", "vi": "..." },
        "spans": [{ "start": 24, "end": 59 }]
      }
    ]
  },
  "recommendation": { "id": "caution_verify", "title": { "en": "Caution: check the source", "vi": "..." }, "advice": { "en": ["..."], "vi": ["..."] } },
  "low": 0.1,
  "high": 0.9,
  "versions": { "model": "logreg", "model_version": "v1", "dataset_version": "uci-sms-v1", "ruleset_version": "v2" }
}
```

**`spam` và `warnings` là hai kết quả riêng.** Kết quả này không làm đổi kết quả kia. Chỉ `recommendation` xét cả hai.

| Trường | Ý nghĩa |
|---|---|
| `spam.level` | `low` đến hết ngưỡng `low`, `high` từ ngưỡng `high` trở lên, `uncertain` ở giữa, `insufficient` khi chưa đủ căn cứ |
| `spam.score` | Xác suất viết thành số từ 1 đến 99. Không bao giờ là 0 hay 100, vì mô hình không bao giờ chắc chắn hoàn toàn. `null` khi chưa đủ căn cứ |
| `spam.why_insufficient` | `not_english` (không phải tiếng Anh), `unfamiliar_words` (từ lạ) hoặc `too_few_words` (quá ít từ) |
| `spam.phrases` | Tối đa 12 cụm từ có ảnh hưởng mạnh nhất. Trọng số trên 0 nghiêng về spam, dưới 0 thì ngược lại |
| `spans` | Vị trí của cụm từ trong `text`. `end` là vị trí đầu tiên đứng sau cụm từ. Cách đếm giống JavaScript và Dart (UTF-16) |
| `warnings.active` | `true` nếu các dấu hiệu cộng lại đạt ít nhất `warning_from` điểm |
| `recommendation.id` | `no_action`, `review`, `verify_source`, `caution` hoặc `caution_verify` |
| `low`, `high` | Hai ngưỡng đã dùng, từ 0 đến 1 |

**Lời giải thích chính là phép tính.** `start`, trọng số của mọi cụm từ được liệt kê và `rest` (tất cả cụm từ yếu hơn gộp lại)
cộng thành một số *z*, và xác suất là 1 / (1 + e<sup>−z</sup>). Trong ví dụ này, với đủ 12 cụm từ,
−5.38 + 10.76 + 1.94 = 7.32, tức là 0.9993.

Ngôn ngữ quyết định có điểm spam hay không: mô hình chỉ biết tiếng Anh. Các quy tắc cảnh báo biết cả tiếng Anh và tiếng Việt.

### Một mô phỏng

| Trường | Ý nghĩa |
|---|---|
| `code` | Mã lần chạy mà cả web và app đều hiện, ví dụ `RUN-001`. Hồ sơ có mã như `MSG-001` |
| `summary.levels` | Số tin ở mỗi mức |
| `summary.spam_signals` | Số tin ở mức `high` |
| `summary.needs_review` | Số tin ở mức `uncertain` hoặc `insufficient`. Cần có người xem lại |
| `summary.scam_warnings` | Số tin có cảnh báo lừa đảo |
| `summary.spam_caught` | Tin spam ở mức `high` |
| `summary.missed_spam` | Tin spam ở mức `low` |
| `summary.false_alarms` | Tin thường ở mức `high` |
| `summary.cost` | `missed_spam`, `false_alarms` và `needs_review`, mỗi số nhân với chi phí của nó |
| `fingerprint` | Mã của toàn bộ kết quả. Hai lần chạy có cùng mã thì mọi tin đều có cùng kết quả |
| `same_result_as` | Một lần chạy trước đó có cùng mã, hoặc `null` |

Cùng cài đặt thì luôn được cùng các tin và cùng kết quả. `GET /runs/compare` chỉ dùng được cho hai lần chạy có cùng `seed`,
`size` và `spam_rate`. Chức năng này trả về cả hai lần chạy, chi phí mỗi tin của chúng theo chi phí của lần chạy `b`, và mọi
tin có mức hoặc khuyến nghị khác nhau.

### Gợi ý ngưỡng

`POST /runs/thresholds` so sánh bốn cặp ngưỡng trên cả 1019 tin validation:

| Trường | Ý nghĩa |
|---|---|
| `suggested` | Từ một công thức: chi phí của một lần xem lại chia cho chi phí của một lỗi. Tốt nhất về trung bình nếu điểm spam chính xác |
| `cheapest` | Cặp rẻ nhất trên đúng những tin này, nên một phần là may mắn |
| `default` | 0.1 và 0.9 |
| `no_range` | Một ngưỡng duy nhất ở 0.5, nên không tin nào ở mức chưa chắc chắn |
| `without_score` | Các tin chưa đủ căn cứ. Ngưỡng nào thì cũng phải xem lại những tin này |
| `curve` | Chi phí khi chỉ dời một trong hai ngưỡng |

## 6. Lỗi

Mỗi lỗi có một mã trạng thái và hai trường. `code` không bao giờ đổi, nên chương trình dùng được. `detail` là một câu dành cho
người đọc.

```json
{ "code": "not_allowed", "detail": "This needs the admin role. You are signed in as viewer." }
```

| Trạng thái | `code` | Khi nào |
|---|---|---|
| 401 | `wrong_login` | Sai tên hoặc sai mật khẩu. Kết quả không nói là sai cái nào |
| 401 | `not_signed_in` | Không có access token, hoặc token đã hết hạn. Lấy token mới từ `/auth/refresh` |
| 401 | `signed_out` | Refresh token không còn dùng được. Hãy đăng nhập lại |
| 403 | `not_allowed` | Vai trò quá thấp, hoặc lần chạy đó của người khác |
| 404 | `not_found` | Không có thứ đó, hoặc hồ sơ đó của người khác. Kết quả không nói là trường hợp nào |
| 409 | `rules_changed` | Trong lúc đó một quản trị viên khác đã sửa quy tắc |
| 422 | `invalid_input` | Một trường bị thiếu, sai giá trị hoặc không tồn tại. Kết quả không bao giờ lặp lại nội dung tin |
| 422 | `not_possible` | Các trường đều đúng nhưng dữ liệu không cho phép, ví dụ cần 900 tin spam trong khi chỉ có 119 |
| 422 | `nothing_changed` | Bộ quy tắc mới giống hệt bộ đang dùng |
| 429 | `too_many_attempts` | Năm lần sai mật khẩu. Header `Retry-After` ghi số giây phải chờ |

Địa chỉ không tồn tại (404) và gọi sai phương thức (405) chỉ trả về `detail`.

## 7. Quy tắc chung

- **Danh sách** trả về `items`, `total`, `page` và `page_size`. `page` bắt đầu từ 1. `page_size` mặc định là 20, tối đa 100,
  riêng các tin của một lần chạy tối đa 1000.
- **Thời điểm** theo giờ UTC, ví dụ `2027-01-02T10:49:59.225988Z`.
- **Ngưỡng và xác suất** đi từ 0 đến 1, điểm đi từ 1 đến 99.
- **Chi phí** gồm `missed_spam` (10), `false_alarm` (10) và `manual_review` (1), mỗi giá trị từ 0.1 đến 1000. Chi phí không có
  đơn vị. Khi gợi ý ngưỡng, chỉ tỉ lệ giữa các chi phí là quan trọng.
- **Che thông tin:** nội dung tin, ghi chú và lý do được lưu đều do máy chủ che, bất kể app gửi gì lên.
- **Khi lưu hồ sơ, máy chủ đánh giá lại tin.** App không thể gửi lên một kết quả tự đặt.
- **File CSV** mở đúng trong Excel, kể cả tiếng Việt. Ô bắt đầu bằng `=`, `+`, `-` hoặc `@` được thêm dấu nháy đơn ở trước, để
  Excel không chạy ô đó như công thức. OWASP lưu ý rằng Excel có thể làm mất lớp bảo vệ này khi lưu file rồi mở lại.
- **Không lưu đệm gì cả** (`Cache-Control: no-store`), vì kết quả có thể chứa nội dung tin. `Server-Timing` cho biết máy chủ
  xử lý mất bao lâu.
- **Trang web khác không dùng được API** từ trình duyệt, vì API không cho phép yêu cầu từ địa chỉ khác (không bật CORS).
- **Nhật ký thao tác** ghi lại việc đăng nhập và đăng xuất, việc lưu, sửa, xóa nội dung, xóa và xuất hồ sơ, các mô phỏng mới và
  việc sửa quy tắc. Nhật ký không bao giờ chứa nội dung tin hay ghi chú. Việc kiểm tra một tin không được ghi lại.

## 8. Sau khi sửa API

Cấu trúc của mọi yêu cầu và kết quả nằm ở [schemas.py](../backend/messagesafe/api/schemas.py), các chức năng nằm ở
[routers/](../backend/messagesafe/api/routers). Sau khi sửa ở đó:

1. Chạy `make types` khi API đang chạy. Lệnh này cập nhật các kiểu TypeScript của web, và sau đó `make test` chỉ ra mọi chỗ
   không còn khớp.
2. Tự sửa [models.dart](../mobile/lib/api/models.dart) cho app Android.
3. Nếu có sửa bảng, thêm một file trong `backend/alembic/versions/` rồi chạy `make dump`.
4. Cập nhật tài liệu này, cả hai bản.

## 9. Nguồn tham khảo

Tất cả các trang được mở ngày 02/01/2027. Những gì nói về chính MessageSafe đều lấy từ code của dự án.

| Nguồn | Dùng cho |
|---|---|
| [Features](https://fastapi.tiangolo.com/features/), FastAPI | Bản trực tiếp của tài liệu được tạo ra từ code |
| [RFC 9700, mục 4.14](https://www.rfc-editor.org/rfc/rfc9700.html#section-4.14), IETF | Mục 3: refresh token chỉ dùng một lần, và lần dùng thứ hai cho thấy token đã bị sao chép |
| [Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html), OWASP | Mục 3: khóa sau nhiều lần sai mật khẩu. Mục 6: trả lời giống nhau khi sai tên và khi sai mật khẩu |
| [Set-Cookie](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Set-Cookie), MDN | Mục 3: cookie mà script không đọc được |
| [Logistic regression](https://scikit-learn.org/stable/modules/linear_model.html#logistic-regression), scikit-learn | Mục 5: cách đổi tổng trọng số thành xác suất |
| [String trong JavaScript](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/String), MDN, và [String trong Dart](https://api.dart.dev/dart-core/String-class.html) | Mục 5: vị trí được đếm theo UTF-16 |
| [Machine Learning with a Reject Option: A survey](https://arxiv.org/abs/2107.11277), Hendrickx và các đồng tác giả, 2021 | Mục 5: hai ngưỡng, và chi phí của việc chuyển một trường hợp cho người xem |
| [CSV Injection](https://owasp.org/www-community/attacks/CSV_Injection), OWASP | Mục 7: các ô mà Excel sẽ chạy như công thức |
| [Cache-Control](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Cache-Control), MDN | Mục 7: `no-store` |
| [CORS](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS), MDN | Mục 7: trình duyệt chặn trang web khác gọi API |
