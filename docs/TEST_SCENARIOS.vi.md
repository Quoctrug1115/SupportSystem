# Kịch bản kiểm thử

*English version: [TEST_SCENARIOS.md](TEST_SCENARIOS.md)*

Tài liệu này liệt kê những gì đã được kiểm tra trong MessageSafe, cách làm lại, và những gì nhóm còn phải thử. Phần 2, 3 và 4
không cần biết lập trình. Hãy bật MessageSafe trước, theo [hướng dẫn chạy](RUN_GUIDE.vi.md).

1. [MessageSafe được kiểm tra thế nào](#1-messagesafe-được-kiểm-tra-thế-nào)
2. [Các kịch bản](#2-các-kịch-bản)
3. [Thiết bị còn phải thử](#3-thiết-bị-còn-phải-thử)
4. [Đo thời gian làm tác vụ](#4-đo-thời-gian-làm-tác-vụ)
5. [Những gì các bài kiểm tra này không cho biết](#5-những-gì-các-bài-kiểm-tra-này-không-cho-biết)
6. [Nguồn tham khảo](#6-nguồn-tham-khảo)

## 1. MessageSafe được kiểm tra thế nào

| Kiểm tra gì | Số lượng | Chạy bằng lệnh |
|---|---|---|
| Dữ liệu, mô hình, quy tắc cảnh báo, mô phỏng, cách bật không cần Docker | 192 test | `make test` |
| API và database: vai trò, riêng tư, hồ sơ, mô phỏng, cập nhật phiên bản | 74 test | `make test` |
| Các phần của web | 14 test | `make test` |
| Các màn hình và kết nối của app Android | 29 test | `make test` |
| Web hoàn chỉnh trên Chrome thật, thao tác như người dùng | 17 kịch bản | `make e2e` |
| App hoàn chỉnh trên điện thoại hoặc máy ảo | 19 bước của demo | `make e2e-mobile` |
| Thời gian phản hồi, và việc cùng seed luôn cho cùng kết quả | 1 phút | `make measure` |

- Các lệnh chạy được trên Linux và macOS, sau khi cài đặt theo [phần 6 của hướng dẫn chạy](RUN_GUIDE.vi.md#6-sửa-code).
- Các test tự tạo database riêng, nên không bao giờ đụng tới hồ sơ đã lưu.
- Các kịch bản trên trình duyệt cũng đạt với WebKit, nhân của Safari.

## 2. Các kịch bản

**Kết quả:** ✅ nghĩa là đã đạt ngày 02/01/2027, với mô hình v1 và quy tắc v2, trên Ubuntu với Chrome và trên máy ảo Android.

**Test tự động:** tên bắt đầu bằng `test_` nằm trong `backend/tests/`, tên kết thúc bằng `.spec.ts` nằm trong `web/e2e/`, tên
kết thúc bằng `.dart` nằm trong `mobile/`. "Làm tay" nghĩa là không có test tự động.

### D. Bốn kịch bản demo

Trên web mở **Scan message**, trên app Android mở **Home**. Chọn tin mẫu rồi bấm **Analyze sample**.

| ID | Tin mẫu | Phải thấy | Test tự động | Kết quả |
|---|---|---|---|---|
| D1 | Kịch bản A: **Everyday English message** | Điểm spam Low, 1 / 100. Không có cảnh báo lừa đảo. "No clear warning signs" | `test_demo_scenarios`, `scenarios.spec.ts`, `app_test.dart` | ✅ |
| D2 | Kịch bản B1: **English prize spam** | Điểm spam High, 99 / 100. Cảnh báo lừa đảo với hai dấu hiệu: trúng thưởng và thúc ép thời gian. "Caution: check the source" | Như trên | ✅ |
| D3 | Kịch bản B2: **Too short to judge** | "Not enough evidence" và không có điểm. Không có cảnh báo lừa đảo. "Review it yourself" | Như trên | ✅ |
| D4 | Kịch bản B3: **Fake bank asking for an OTP, in Vietnamese** | "Made up for this demo". Không có điểm spam, vì mô hình chỉ biết tiếng Anh. Cảnh báo lừa đảo với năm dấu hiệu. "Verify the source" | Như trên | ✅ |

### S. Kiểm tra các tin khác

Dán tin vào ô **Message to check** rồi bấm **Analyze sample**.

| ID | Tin nhắn | Phải thấy | Test tự động | Kết quả |
|---|---|---|---|---|
| S1 | `Your OTP code is 482913. Never share it with anyone.` | Không có cảnh báo lừa đảo. Tin gửi mã thật chỉ để thông báo | `test_normal_messages_get_no_warning` | ✅ |
| S2 | `Your OTP is 123456. Now send this OTP to our agent` | Cảnh báo lừa đảo: "Asks for a code, password or card details" | `test_a_genuine_notice_does_not_hide_a_request` | ✅ |
| S3 | `Please buy 3 Apple gift cards and send me the codes` | Điểm spam Low, nhưng vẫn có cảnh báo lừa đảo. Hai kết quả không ảnh hưởng nhau | `test_scam_wording_gets_a_warning`, `test_the_two_results_do_not_influence_each_other` | ✅ |
| S4 | `Chuc mung ban da trung thuong xe may. Nop phi ho so 500.000d de nhan giai` | Cảnh báo lừa đảo, dù tin tiếng Việt không có dấu | `test_vietnamese_works_without_accents` | ✅ |
| S5 | `Your bank is closed today, this is urgent` | Có hai dấu hiệu nhưng không cảnh báo: "These signs alone are too weak for a warning" | `test_weak_signs_alone_are_not_enough` | ✅ |
| S6 | `Ultimately tor motive tui achieve korli.` | "Not enough evidence". Mô hình không biết phần lớn các từ này | `test_no_score_without_enough_evidence` | ✅ |
| S7 | Một tin tiếng Anh bất kỳ. Mở **How the score adds up** | Điểm xuất phát và các cụm từ cộng lại đúng bằng tổng | `test_explanation_adds_up_to_the_score` | ✅ |
| S8 | Một đoạn dài hơn 2.000 ký tự | Ô nhập chỉ giữ 2.000 ký tự đầu. Kết quả hiện ra ngay | `test_hostile_input_stays_fast` | ✅ |
| S9 | `You spent $45.20 at Starbucks. Reply STOP to end alerts.` | Điểm spam High, dù đây là tin bình thường. Dữ liệu huấn luyện quá cũ nên không có loại tin này | Làm tay | Giới hạn đã biết |
| S10 | `Your OTP is 482913. Never share it with anyone. To cancel the payment, reply with this code now` | Điểm spam Uncertain và "Review it yourself", nhưng không có cảnh báo lừa đảo, dù đây là tin lừa đảo. Tin này giả giống tin OTP thật đến mức quy tắc không nhận ra | Làm tay | Giới hạn đã biết |

### C. Hồ sơ đã lưu

| ID | Việc làm | Phải thấy | Test tự động | Kết quả |
|---|---|---|---|---|
| C1 | Phân tích `Call 0900 000 000, the code is 839-201`. Bấm **Save case**, chọn **Checking source**, nhập lý do có một số điện thoại, bấm **Save case** | Trong **Saved samples**, **My cases**: `Call [PHONE], the code is [CODE]`. Số trong lý do cũng được che | `test_saving_masks_personal_details`, `scenarios.spec.ts` | ✅ |
| C2 | Mở hồ sơ, chọn **Spam**, bấm **Save changes** | "MSG-001 updated", và quyết định mới trong danh sách | Làm tay | ✅ |
| C3 | Bấm **Clear message** và xác nhận | Nội dung tin biến mất. Điểm, quyết định và lý do vẫn còn | `test_clearing_removes_the_text_but_keeps_the_decision`, `scenarios.spec.ts` | ✅ |
| C4 | Bấm **Delete case** và xác nhận | Cả hồ sơ biến mất | `test_deleting_removes_the_whole_case`, `scenarios.spec.ts` | ✅ |
| C5 | Lưu vài hồ sơ rồi dùng các bộ lọc phía trên danh sách | Chỉ còn các hồ sơ khớp | `test_filters_pages_and_summary` | ✅ |
| C6 | Bấm **Export log** | File `messagesafe-cases.csv` có mọi quyết định và lý do, không có nội dung tin | `test_export_is_a_safe_decision_log` | ✅ |
| C7 | Lưu một hồ sơ trên app Android, rồi mở **My cases** trên web bằng cùng tài khoản. Nếu trang đang mở sẵn, tải lại trang | Cùng mã, cùng điểm, cùng quyết định và phiên bản | Làm tay | ✅ |
| C8 | Lưu một hồ sơ, để quản trị viên sửa một quy tắc (A6), rồi mở lại hồ sơ | Kết quả cũ, với phiên bản quy tắc cũ | `test_a_case_keeps_its_result_when_the_rules_change` | ✅ |

### R. Mô phỏng

Đăng nhập bằng `analyst`. R2 đến R8 nằm trong **Model lab**, **Simulation**.

| ID | Việc làm | Phải thấy | Test tự động | Kết quả |
|---|---|---|---|---|
| R1 | Trong **Scan message**, bấm **Start replay**, rồi **Pause** | Từng tin lần lượt đến, và các con số phía trên tăng dần | `scenarios.spec.ts` | ✅ |
| R2 | Đặt **High from** thành 99, bấm **Run simulation** | **To review** tăng từ 7 lên 10. "3 messages changed" | `simulation.spec.ts`, `test_what_if_comparison` | ✅ |
| R3 | Bấm **Run simulation** lần nữa với cùng cài đặt | "Exactly the same result as RUN-002 for every message" | `test_same_settings_give_the_same_result` | ✅ |
| R4 | Bấm **Repeat with 30 seeds** | Trung bình của 30 nhóm tin khác nhau, kèm giá trị thấp nhất và cao nhất | `simulation.spec.ts`, `test_sweep_and_thresholds` | ✅ |
| R5 | Đặt chi phí **missed spam** thành 50, bấm **Suggest thresholds** | **Low up to** đổi thành 2 | `simulation.spec.ts` | ✅ |
| R6 | Đặt **Count** thành 1000 và **Spam %** thành 90, bấm **Run simulation** | Một câu giải thích lý do: chỉ có 119 tin spam | `test_impossible_settings_get_a_clear_answer` | ✅ |
| R7 | Bấm **Export CSV** | Một file có 160 dòng, mỗi tin một dòng | `test_run_export` | ✅ |
| R8 | Viết ghi chú, bấm **Save note**, tải lại trang, chọn lại lần chạy đó | Ghi chú vẫn còn | `simulation.spec.ts` | ✅ |

### A. Tài khoản và vai trò

| ID | Việc làm | Phải thấy | Test tự động | Kết quả |
|---|---|---|---|---|
| A1 | Đăng nhập với mật khẩu sai, rồi với một tên không tồn tại | Hai lần đều nhận cùng một câu trả lời, nên không ai dò được tên nào có thật | `test_wrong_password_and_unknown_user_look_the_same` | ✅ |
| A2 | Nhập sai mật khẩu năm lần | Tên tài khoản bị khóa trong một phút | `test_five_wrong_passwords_lock_the_account_for_a_minute` | ✅ |
| A3 | Đăng nhập bằng `viewer`, mở **Model lab**, **Simulation** | Không chạy được mô phỏng, và menu không có **Audit log** | `pages.spec.ts`, `test_roles` | ✅ |
| A4 | Tải lại trang | Vẫn còn đăng nhập. Trên Safari thì chỉ khi dùng <https://localhost:8443> | `pages.spec.ts` | ✅ |
| A5 | Đăng nhập bằng hai trình duyệt. Ở một bên, mở **Privacy** và đăng xuất bên kia | Trình duyệt kia phải đăng nhập lại | `test_signing_out_another_device` | ✅ |
| A6 | Bằng tài khoản `admin`, mở **Safety guide**, **Change rules**. Tắt **Contains a link or a QR code**, ghi lý do rồi lưu | Có phiên bản quy tắc mới, và một dòng **Rules changed** trong **Audit log** | `admin.spec.ts` | ✅ |
| A7 | Gọi một chức năng bất kỳ của API mà không đăng nhập | 401 | `test_every_endpoint_needs_a_sign_in` | ✅ |
| A8 | Dùng một refresh token bị sao chép lần thứ hai | Cả phiên đăng nhập kết thúc | `test_using_an_old_refresh_token_ends_the_session` | ✅ |

Quy tắc đã sửa áp dụng cho mọi người. Sau A6, hãy làm lại từ đầu trước khi demo, theo
[hướng dẫn chạy](RUN_GUIDE.vi.md#những-lần-sau-có-docker). Nếu không, các con số trong kịch bản demo sẽ không còn khớp.

### P. Riêng tư và bảo mật

| ID | Việc làm | Phải thấy | Test tự động | Kết quả |
|---|---|---|---|---|
| P1 | Phân tích một tin có từ `pineapple`, không lưu, rồi tìm từ đó trong database và log ([các lệnh](PLAN.md#part-6-release-and-measurements), tiếng Anh) | Không có ở cả hai nơi | `test_analyzing_leaves_no_trace` | ✅ |
| P2 | Lưu một hồ sơ bằng `viewer`, rồi tìm nó bằng `admin` | Quản trị viên không thấy | `test_cases_are_private_even_from_the_admin` | ✅ |
| P3 | Lưu một hồ sơ có lý do, rồi mở **Audit log** bằng `admin` | Ai đã lưu hồ sơ nào và khi nào, không có nội dung tin và lý do | `test_audit_log_has_no_message_text_or_notes` | ✅ |
| P4 | Mở từng trang và theo dõi lưu lượng mạng | Không có yêu cầu nào đi tới trang web khác | `pages.spec.ts` | ✅ |
| P5 | Xem các header của mọi kết quả | Trình duyệt chỉ được chạy code của MessageSafe, và trang khác không nhúng được trang này vào khung | `test_privacy.py`, `test_local.py` | ✅ |
| P6 | Cho app kết nối tới một máy chủ có chứng chỉ lạ | App hiện mã của chứng chỉ và không gửi gì cho tới khi bạn xác nhận. Máy chủ khác ở cùng địa chỉ không nhận được gì | `certificate_test.dart` | ✅ |
| P7 | Trên điện thoại, mở Cài đặt, Ứng dụng, MessageSafe, Quyền | Không có quyền SMS. App chỉ cần truy cập internet | Làm tay | ✅ |
| P8 | Tìm mật khẩu và dữ liệu người dùng trong file database | Không có | `test_database_file.py` | ✅ |

### M. Dữ liệu và mô hình

| ID | Việc làm | Phải thấy | Test tự động | Kết quả |
|---|---|---|---|---|
| M1 | `make data` | 5.574 tin, còn 5.096 tin sau khi bỏ trùng, chia thành 3.058, 1.019 và 1.019 | `test_every_source_row_is_read`, `test_split_sizes_and_class_balance` | ✅ |
| M2 | Tìm tin trùng và tin có cả hai nhãn | Không có | `test_no_duplicates_or_conflicting_labels_remain` | ✅ |
| M3 | So sánh tập huấn luyện, validation và test | Không có cụm tin gần giống nào nằm ở hai tập | `test_clusters_never_cross_splits`, `test_no_lookalike_of_a_held_out_message_is_in_train` | ✅ |
| M4 | `make train` hai lần | Hai lần cho cùng kết quả | `test_training_again_gives_the_same_numbers` | ✅ |
| M5 | Tính lại các điểm đánh giá bằng scikit-learn | Cùng giá trị | `test_metrics_match_scikit_learn` | ✅ |
| M6 | So sánh mô hình đã xuất ra với mô hình vừa huấn luyện | Mọi tin có cùng xác suất | `test_exported_table_matches_scikit_learn` | ✅ |
| M7 | Kiểm tra các tin mẫu lấy từ đâu | Tin thật lấy từ tập test và đã che, tin tự soạn có đánh dấu | `test_uci_samples_come_from_the_test_split_and_are_masked`, `test_made_up_samples_are_marked_as_demo` | ✅ |
| M8 | `make rules` | Một lần báo nhầm trong 900 tin thường của tập test | `test_rules_report_is_up_to_date` | ✅ |
| M9 | Kiểm tra mô phỏng dùng những tin nào | Chỉ tin validation, không bao giờ là tập test | `test_pool_is_the_validation_split_only` | ✅ |

### F. App Android

| ID | Việc làm | Phải thấy | Test tự động | Kết quả |
|---|---|---|---|---|
| F1 | Trọn demo: đăng nhập, D1 đến D4, lưu, xóa nội dung và xóa một hồ sơ, phát lại, đổi ngưỡng, đăng xuất | Cùng kết quả như trên web | `make e2e-mobile` | ✅ |
| F2 | Chọn cỡ chữ lớn nhất trong cài đặt của điện thoại | Không từ nào bị cắt đôi, không có gì tràn khỏi màn hình | `large_text_test.dart` | ✅ |
| F3 | Trong **Replay**, chạm một chấm, rồi chụm hai ngón tay | Chạm thì mở tin, chụm thì phóng to. Một ngón vẫn cuộn được trang | `app_test.dart` | ✅ |
| F4 | Tắt MessageSafe trên máy tính rồi dùng app | "The server cannot be reached". Sau khi bật lại thì vẫn còn đăng nhập | `client_test.dart` | ✅ |
| F5 | Trên web, mở **Privacy** và đăng xuất điện thoại | App quay về trang đăng nhập và không còn hiện gì của người dùng | `app_test.dart` | ✅ |

### I. Cài đặt

| ID | Việc làm | Phải thấy | Test tự động | Kết quả |
|---|---|---|---|---|
| I1 | Làm theo [phần 2 của hướng dẫn chạy](RUN_GUIDE.vi.md#2-có-docker) trong một thư mục trống | `Healthy` ba lần, sau đó D1 đến D4 chạy được | Làm tay | ✅ |
| I2 | Làm theo [phần 3 của hướng dẫn chạy](RUN_GUIDE.vi.md#3-không-có-docker) trên Ubuntu 22.04 và 24.04 mới | `MessageSafe is running`, sau đó D1 đến D4 chạy được | Làm tay | ✅ |
| I3 | Tắt internet rồi bật lại MessageSafe | D1 đến D4 chạy được trên web và trên điện thoại | Làm tay | ✅ |
| I4 | Cập nhật một bản cũ đang có hồ sơ đã lưu | Hồ sơ và kết quả vẫn còn. Có thêm quy tắc mới và phiên demo mới | `test_new_rules_arrive_and_old_results_stay` | ✅ |
| I5 | Nạp [file database](../database/README.md) vào PostgreSQL 16 và 18 còn trống | 1.019 tin | Làm tay | ✅ |
| I6 | Bật MessageSafe không dùng Docker khi nó đang chạy sẵn | Một thông báo ghi rõ cổng nào đang bị dùng và phải làm gì | `test_a_used_port_gives_a_message_that_helps` | ✅ |

### T. Tốc độ

Đo bằng `make measure` trên laptop của người code chính (Intel Core i5-1335U, bộ nhớ 15 GB), không qua mạng. Số thứ hai nghĩa
là 95% số lần gọi nhanh ít nhất bằng mức đó.

| Gọi API | Trung vị | 95% | Web | Trung vị | 95% |
|---|---|---|---|---|---|
| Phân tích một tin | 13 ms | 17 ms | Mở **Scan message** | 177 ms | 209 ms |
| Lưu một hồ sơ | 17 ms | 24 ms | Mở **My cases** | 104 ms | 136 ms |
| Mô phỏng mới, 160 tin | 42 ms | 54 ms | Mở **Test results** | 412 ms | 442 ms |
| So sánh hai mô phỏng | 21 ms | 34 ms | Mở **Simulation** | 460 ms | 473 ms |
| Lặp lại với 30 seed | 26 ms | 33 ms | Bấm **Analyze sample** | 46 ms | 48 ms |
| Gợi ý ngưỡng | 36 ms | 40 ms | Bấm **Run simulation** | 192 ms | 260 ms |
| Đăng nhập | 79 ms | 92 ms | | | |

Để so sánh: phản hồi trong 0,1 giây tạo cảm giác tức thì, và trong 1 giây thì không làm đứt mạch suy nghĩ của người dùng. Mọi
lần gọi API đều dưới mức thứ nhất, mọi thao tác trên web đều dưới mức thứ hai.

Đăng nhập chậm là cố ý, vì việc kiểm tra mật khẩu phải mất thời gian. Mọi con số nằm trong
[measurements.json](../artifacts/measurements/measurements.json). File đó cũng cho thấy 15 cấu hình, mỗi cấu hình chạy năm lần,
lần nào cũng cho cùng kết quả ở mọi tin.

## 3. Thiết bị còn phải thử

Đến nay MessageSafe mới chạy trên Linux và trên máy ảo Android. Hãy ghi ai đã thử và ngày nào. Nếu có gì không chạy, gửi ảnh
màn hình cho người code chính.

| Thiết bị | Kịch bản | Người thử, ngày | Kết quả |
|---|---|---|---|
| Điện thoại Android thật, cắm cáp USB | D1 đến D4, C7, R2, F2 đến F5, P7 | | ⬜ |
| Cùng điện thoại đó qua Wi-Fi, không cắm cáp ([cách làm](RUN_GUIDE.vi.md#kết-nối-có-mã-hóa)) | D1 đến D4, P6 | | ⬜ |
| Windows có Docker | I1, D1 đến D4, C1, R2 | | ⬜ |
| Windows không có Docker | I2, D1 đến D4, C1, R2 | | ⬜ |
| macOS có Docker | I1, D1 đến D4, C1, R2 | | ⬜ |
| macOS không có Docker | I2, D1 đến D4, C1, R2 | | ⬜ |
| Safari trên macOS, <https://localhost:8443> | D1 đến D4, A4 | | ⬜ |

## 4. Đo thời gian làm tác vụ

**Điều cần biết:** người dùng mất bao lâu để làm các việc thường gặp trên web và trên app Android, và bị vướng ở đâu.

**Người thử:** 3 đến 5 người chưa từng dùng MessageSafe. Cần hai thành viên của nhóm: một người đọc tác vụ, một người bấm giờ.

**Trước mỗi người thử:**

1. Đăng nhập bằng `analyst` trên cả web và app. Bấm **Reset demo** trên web. Việc này xóa các hồ sơ và mô phỏng của người thử
   trước.
2. Giải thích MessageSafe dùng để làm gì trong hai câu. Không chỉ cách dùng.
3. Cứ hai người thì một người bắt đầu với điện thoại. Lần thứ hai ai cũng làm nhanh hơn, và cách này giúp cân bằng điều đó.

**Các tác vụ.** Đọc to đúng như dưới đây. Bắt đầu bấm giờ sau từ cuối cùng, và dừng khi người thử trả lời xong.

| Tác vụ | Trên web | Trên app Android | Đáp án |
|---|---|---|---|
| 1. Đánh giá một tin | "Bạn hãy mở tin mẫu *Fake bank asking for a code, in English*. Hệ thống khuyên bạn làm gì? Hãy nêu một lý do." | "Bạn hãy mở tin mẫu *Child with a new phone number, in Vietnamese*. Hệ thống khuyên bạn làm gì? Hãy nêu một lý do." | "Verify the source" (kiểm tra nguồn gửi), và một dấu hiệu bất kỳ trong danh sách |
| 2. Lưu và dọn dẹp | "Bạn hãy lưu tin này với lựa chọn *Checking source*, kèm một lý do. Sau đó tìm nó trong các hồ sơ đã lưu và xóa nội dung tin." | Như bên trái | Hồ sơ vẫn còn, nội dung tin đã bị xóa |
| 3. Thử cài đặt khác | "Trong phần *Simulation*, hãy đặt sao cho từ 99 điểm trở lên mới tính là cao. Khi đó cần xem lại bao nhiêu tin?" | "Trong phần *Replay*, hãy đặt sao cho từ 99 điểm trở lên mới tính là cao. Có bao nhiêu tin thay đổi?" | Web: 10. App Android: 3 |

- Không giúp người thử. Nếu được hỏi, hãy nói "Theo bạn thì nên thử gì?". Sau 3 phút thì dừng và sang tác vụ tiếp theo.
- Được dịch một từ tiếng Anh trên màn hình, vì bài này không đo trình độ tiếng Anh. Hãy ghi lại từ đó.
- Cuối cùng, hãy hỏi: "Một tin có điểm spam cao và không có cảnh báo lừa đảo. Hệ thống có nói đó là tin lừa đảo không?" Câu trả
  lời đúng là không.

**Kết quả.** Ghi số giây, hoặc `X` nếu không làm xong tác vụ.

| Người | Bắt đầu với | Web 1 | Web 2 | Web 3 | Điện thoại 1 | Điện thoại 2 | Điện thoại 3 | Câu hỏi đúng? | Chỗ nào khó |
|---|---|---|---|---|---|---|---|---|---|
| 1 | Web | | | | | | | | |
| 2 | Điện thoại | | | | | | | | |
| 3 | Web | | | | | | | | |
| 4 | Điện thoại | | | | | | | | |
| 5 | Web | | | | | | | | |
| **Trung vị** | | | | | | | | | |

Để đưa vào báo cáo: trung vị của từng tác vụ, bao nhiêu người làm xong, và khó khăn hay gặp nhất. Với 3 đến 5 người, các con số
chỉ ra vấn đề, nhưng không chứng minh được gì cho mọi người dùng. Muốn có con số tin cậy thì cần ít nhất 20 người.

## 5. Những gì các bài kiểm tra này không cho biết

- **Quy tắc bắt được bao nhiêu tin lừa đảo thật.** Dữ liệu công khai này không có nhãn lừa đảo. Muốn biết thì cần các tin tiếng
  Việt mà nhóm đang thu thập ([tài liệu dữ liệu](DATA.vi.md#8-tin-nhắn-tiếng-việt)). S10 là một ví dụ bị bỏ sót.
- **Mô hình tốt đến đâu với tin nhắn ngày nay.** Dữ liệu được công bố năm 2011. S9 là một ví dụ bị sai.
- **Hệ thống chạy thế nào khi có nhiều người dùng cùng lúc.** Các phép đo chỉ dùng một người dùng trên một máy.
- **Mọi thứ có chạy trên điện thoại thật, Windows và macOS không.** Xem phần 3.

## 6. Nguồn tham khảo

Tất cả các trang được mở ngày 02/01/2027. Các kết quả và thời gian trong tài liệu này do nhóm tự đo.

| Nguồn | Dùng cho |
|---|---|
| [Browsers](https://playwright.dev/docs/browsers), Playwright | Phần 1: WebKit của Playwright rất gần với Safari nhưng không giống hệt, nên vẫn phải thử Safari thật |
| [Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html), OWASP | A1 và A2: trả lời giống nhau khi sai tên và khi sai mật khẩu, khóa sau nhiều lần sai |
| [RFC 9700, mục 4.14](https://www.rfc-editor.org/rfc/rfc9700.html#section-4.14), IETF | A8: lần dùng thứ hai cho thấy token đã bị sao chép |
| [Content Security Policy](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CSP), MDN | P5: các header ngăn được điều gì |
| [Understanding Resize Text](https://www.w3.org/WAI/WCAG22/Understanding/resize-text.html), W3C | F2: chữ phóng to đến 200% vẫn phải đọc được đầy đủ |
| [Response Times: The 3 Important Limits](https://www.nngroup.com/articles/response-times-3-important-limits/), Nielsen Norman Group | T: mức 0,1 giây và 1 giây |
| [Why You Only Need to Test with 5 Users](https://www.nngroup.com/articles/why-you-only-need-to-test-with-5-users/), Nielsen Norman Group | Phần 4: chỉ vài người đã cho thấy phần lớn vấn đề |
| [How Many Test Users in a Usability Study?](https://www.nngroup.com/articles/how-many-test-users/), Nielsen Norman Group | Phần 4: muốn có con số tin cậy thì cần ít nhất 20 người |
| [Between-Subjects vs. Within-Subjects Study Design](https://www.nngroup.com/articles/between-within-subjects/), Nielsen Norman Group | Phần 4: vì sao phải đổi thứ tự giữa web và điện thoại |
