# Football DC — Tổng hợp yêu cầu sửa lỗi và kiểm tra trước khi phát hành

| Phần | Việc cần làm | Phụ trách |
|---|---|---|
| [1. Rà soát web](#web) | Sửa giới hạn phóng to, kiểm tra kết nối, giao diện và xóa tài khoản | Đội web và kiểm thử |
| [2. Hiệu năng Android](#android) | Dùng số liệu ban đầu làm mốc và đo lại sau khi sửa phần 1 | Đội web và kiểm thử |
| [3. Nội dung và an toàn trò chuyện](#store) | Đổi tên, kiểm tra quyền sử dụng, hoàn thiện công cụ bảo vệ người dùng và khai báo độ tuổi | Đội web, quản trị viên và chủ ứng dụng |

Có thể triển khai phần 3 song song với phần 1. Khi bàn giao, ghi rõ phiên bản đã kiểm tra, kết quả từng mục và các vấn đề còn tồn tại. Che dữ liệu cá nhân trong ảnh và video.

---

<a id="web"></a>

## Phần 1 — Các mục cần xử lý trên web

**Phạm vi** — [Trang trò chơi](https://footbal.deeplearn.vn/), [chính sách bảo mật](https://footbal.deeplearn.vn/privacy-policy) và [yêu cầu xóa tài khoản](https://footbal.deeplearn.vn/delete-account). Có thể kiểm tra trước bằng trình duyệt với chế độ mô phỏng màn hình di động. Kết quả đo trên thiết bị Android thật được bổ sung ở phần 2.

### 1. Cần sửa — Trang web hạn chế phóng to

Trong HTML của trang chủ, thẻ viewport có `maximum-scale=1.0, user-scalable=no`. Trình duyệt có áp dụng các thuộc tính này sẽ hạn chế người dùng phóng to văn bản. Kiểm tra cả hai trang pháp lý nếu dùng chung tệp HTML.

- Bỏ hai thuộc tính trên khỏi viewport dùng chung. Giữ `width=device-width, initial-scale=1.0, viewport-fit=cover`.
- Nếu thao tác kéo hoặc chạm nhiều ngón ảnh hưởng đến trận đấu, chỉ giới hạn cử chỉ trên vùng điều khiển hoặc canvas của trò chơi. Không khóa cử chỉ trên toàn bộ trang.
- **Nghiệm thu** — Người dùng có thể phóng to và cuộn để đọc nội dung, thao tác với biểu mẫu và quay lại. Khi chơi, kéo cần điều khiển không làm cuộn trang.

### 2. Cần kiểm tra — Chưa xác nhận có lỗi

| Tình huống | Cách kiểm tra | Kết quả mong muốn |
|---|---|---|
| Trang trống sau khi tải | Chặn tệp JavaScript chính hoặc giả lập mạng chậm, sau đó tải lại. | Khi khởi tạo thất bại, trang hiển thị thông báo và nút thử lại. WebView có thể đã báo tải xong HTML trước khi trò chơi sẵn sàng. |
| Mất kết nối trong trận | Vào phòng thử nghiệm, chuyển mạng sang Offline rồi bật lại. | Có trạng thái kết nối rõ ràng. Khi kết nối lại, đồng bộ thời gian và tỷ số từ máy chủ, không tạo thêm trận hoặc ghi kết quả hai lần. |
| Đổi tab khi đang giữ nút | Giữ nút chạy hoặc kéo cần điều khiển, đổi tab rồi quay lại. | Xóa trạng thái giữ nút, không tự chạy hoặc sút. Hạn chế dựng hình khi trang bị ẩn. Khi trở lại, chỉ duy trì một vòng lặp dựng hình. |
| Thay đổi kích thước | Thử 320×568, 667×375 và 844×390. Xoay màn hình và thay đổi chiều cao vùng hiển thị khi đang chơi. | Canvas cập nhật đúng tỷ lệ, vùng chạm khớp hình. Kiểm tra các nút sát mép màn hình khi chơi toàn màn hình. |
| Xóa tài khoản | Dùng tài khoản thử nghiệm và kiểm tra đường dẫn trực tiếp khi đã đăng nhập và chưa đăng nhập. | Người dùng tìm thấy cách yêu cầu xóa, thấy bước xác nhận, trạng thái xử lý và thông tin về dữ liệu được giữ lại nếu có. Không dùng tài khoản thật để thử. |

**Khi phát hiện lỗi**, vui lòng gửi đường dẫn, phiên bản web, kích thước màn hình, các bước tái hiện, kết quả thực tế và ảnh hoặc video. Che thông tin tài khoản và mã đăng nhập trước khi gửi.

Ứng dụng mở trực tiếp trang web trong WebView. Toàn bộ trò chơi và các màn hình tài khoản chạy trên web. Ứng dụng xử lý lỗi tải trang và cho phép thử lại.

### 3. Đo hiệu năng WebView và tối ưu trang web

Trong lần kiểm tra này, tệp `/assets/index-BS8lMS-j.js` có kích thước **535.985 byte khi truyền bằng gzip**, tương đương **1.917.261 byte sau giải nén**. Máy chủ đã bật bộ nhớ đệm một năm cho tệp có tên chứa mã phiên bản. Nên giữ cấu hình này. Kích thước tệp chưa đủ để kết luận nguyên nhân giật hoặc chậm.

1. **Khi mở ứng dụng** — Đo riêng lần tải đầu và lần mở lại. Dùng bảng Performance trong DevTools để kiểm tra thời gian tải, phân tích và chạy JavaScript trước khi người dùng có thể bấm nút chơi. Nếu phần dựng sân 3D chạy ngay từ màn hình đăng nhập, thử tách mô-đun để chỉ tải khi cần. So sánh cả thời gian vào trận đầu tiên.
2. **Trong trận** — Ghi 60 giây cùng một tình huống với đồ họa mặc định và chế độ tiết kiệm. So sánh thời gian mỗi khung hình ở phân vị 95, số tác vụ trên 50 ms và số lệnh vẽ. Nếu GPU quá tải, thử giảm độ phân giải canvas và bóng đổ. Nếu luồng chính quá tải, kiểm tra vòng lặp mô phỏng và cập nhật giao diện.
3. **Sau nhiều trận** — Vào trận rồi trở về menu 5 lần. Kiểm tra số vòng lặp requestAnimationFrame, trình nghe sự kiện, kết nối Socket.IO và tài nguyên WebGL có tăng liên tục không. Chỉ giải phóng tài nguyên không còn được dùng.
4. **Báo cáo** — Ghi phiên bản WebView, thiết bị, chế độ đồ họa và kết quả trước/sau. Không dùng FPS của Flutter để kết luận FPS của sân bóng WebGL.

---

<a id="android"></a>

## Phần 2 — Kiểm tra hiệu năng WebView trên Android

Các số liệu dưới đây được ghi nhận **trước khi áp dụng các bản sửa đợt 1** trên [Football DC](https://footbal.deeplearn.vn/). Sau khi triển khai bản sửa, vui lòng đo lại trên cùng thiết bị để xác định vấn đề nào còn tồn tại.

### Kết quả đo ban đầu

**Ưu tiên cao — Trận đấu bị giật kéo dài.** Máy 25100RA69G, MT6789, Android 15, 1080 × 2392, Android System WebView 159.0.8154.107, bản Flutter profile chỉ dùng WebView. Android ghi nhận một WebView. Khởi động nguội Activity mất 2,243 giây, chưa tính thời gian chờ game sẵn sàng.

Sau khi người chơi xác nhận đã vào trận, đo thời điểm trình bày khung hình của lớp SurfaceView (BLAST) bằng SurfaceFlinger. Trong 33,40 giây có 634 khoảng giữa các khung hình, trung bình **19,0 FPS**. Có 340 khoảng (53,6%) dài hơn 33,4 ms. Đây là tốc độ trình bày của lớp ứng dụng, không đo trực tiếp vòng lặp WebGL.

| Mẫu liên tiếp | Giây | FPS | P95 khoảng cách khung hình (ms) | PSS cuối mẫu (MiB) |
|---|---:|---:|---:|---:|
| 1 | 6,56 | 21,2 | 107,5 | 1.173,7 |
| 2 | 6,62 | 19,5 | 115,8 | 1.154,9 |
| 3 | 6,73 | 20,2 | 115,8 | 1.116,2 |
| 4 | 6,83 | 19,2 | 140,5 | 1.164,0 |
| 5 | 6,66 | 14,9 | 215,1 | 1.403,3 |

PSS tiến trình ứng dụng lúc mới mở khoảng 410 MiB. Trong một lần lấy mẫu khi chơi, mục Graphics chiếm 918 trên 1.144 MiB. Android báo trạng thái nhiệt 0 ở các lần kiểm tra. Chưa đủ bằng chứng kết luận rò rỉ bộ nhớ hay xác định nguyên nhân riêng ở WebGL, WebView hoặc lớp ghép hình.

**Thử nghiệm đề nghị** — Trên cùng máy và cùng cảnh, so sánh Chrome với WebView. Ghi đồng thời thời gian requestAnimationFrame, kích thước drawing buffer, số lệnh vẽ, số texture và bộ nhớ Graphics. Thử từng thay đổi riêng, đầu tiên giới hạn pixel ratio ở 1, sau đó thử tắt bóng động và giảm độ phân giải các render target. So sánh lại P95 và bộ nhớ. Không giảm chất lượng mặc định cho mọi thiết bị trước khi đo.

### Đối chiếu sau khi sửa

Ghi mã bản phát hành, thiết bị, phiên bản WebView và mức đồ họa. Chơi cùng một tình huống ít nhất 30 giây mỗi lần, lặp lại ba lần. Đo riêng lúc đang chơi và 60 giây sau khi trở về menu.

| Chỉ số | Trước đợt 1 | Sau đợt 1 |
|---|---:|---:|
| FPS trung bình khi chơi | 19,0 | Chưa đo |
| Tỷ lệ khoảng cách khung hình trên 33,4 ms | 53,6% | Chưa đo |
| PSS cao nhất ghi nhận trong trận | 1.403,3 MiB | Chưa đo |
| PSS sau khi về menu 60 giây | Chưa xác nhận | Chưa đo |

Nếu hiện tượng giật vẫn còn, gửi kèm kết quả từng lần đo trên Chrome và WebView để xác định phần cần tối ưu tiếp.

---

<a id="store"></a>

## Phần 3 — Quyền nội dung và an toàn trò chuyện trước khi gửi App Store

**Phạm vi** — Dự án web `dc-football`, gồm giao diện trận đấu, cấu hình quảng cáo sân vận động và hệ thống trò chuyện. Không cần sửa ứng dụng Flutter cho năm thay đổi văn bản này.

### 1. Đổi bốn tên kiểu ăn mừng

Dùng tên mô tả động tác để người chơi vẫn nhận ra lựa chọn cũ. Áp dụng cho cả danh sách chọn và tên hiển thị khi ghi bàn.

| Khóa bản dịch | Tên hiện tại (EN) | Tên mới (EN) | Tên mới (VI) |
|---|---|---|---|
| `celebSiu` | CR7 SIUUU! | Power Jump | Bật nhảy mạnh mẽ |
| `celebBellingham` | Bellingham | Arms Wide | Dang rộng hai tay |
| `celebMbappe` | Mbappé Folded | Folded Arms | Khoanh tay |
| `celebMessi` | Messi Sky Point | Sky Point | Chỉ tay lên trời |

- Sửa giá trị trong `src/i18n/locales/en.ts`, `vi.ts` và các bản dịch tương ứng trong `src/i18n/locales/`. Kiểm tra cả các ngôn ngữ dùng bản dịch tiếng Anh dự phòng.
- Đối chiếu `CELEBRATION_OPTIONS` trong `src/components/MatchArenaView.tsx`. Giữ nguyên khóa bản dịch, mã nội bộ và khóa lưu `dc_football_celebration_style_v1` để người chơi không mất lựa chọn đã lưu.
- Không thay thế hàng loạt tên trong mã nguồn. Giữ nguyên hoạt ảnh, cách điều khiển và các lựa chọn khác.

### 2. Đổi tên trên bảng quảng cáo sân vận động

**DC WORLD CUP → DC GLOBAL CUP**

- Sửa giá trị mặc định trong `server/application/services/StadiumAdService.ts` tại lời gọi `buildDefaultPanels` của cấu hình `global`.
- Kiểm tra cấu hình đã lưu trên máy chủ. Nếu còn tên cũ, chỉ cập nhật trường `brandText` của các bảng liên quan. Giữ nguyên màu sắc, khẩu hiệu và cấu hình riêng của từng sân.
- Sau khi triển khai, kiểm tra phản hồi `GET https://apifootbal.deeplearn.vn/api/stadium-ads` và bảng quảng cáo thực tế trong trận.

### 3. Nghiệm thu sau khi triển khai

- [ ] Mở https://footbal.deeplearn.vn/ bằng trình duyệt và WebView. Kiểm tra tiếng Việt, tiếng Anh và các bản dịch còn lại.
- [ ] Chọn lần lượt bốn kiểu ăn mừng và ghi bàn. Tên mới khớp với động tác, không còn tên cầu thủ trên giao diện.
- [ ] Tải lại trang với lựa chọn đã lưu từ phiên bản cũ. Xác nhận lựa chọn vẫn đúng.
- [ ] Kiểm tra sân dùng cấu hình chung và sân có cấu hình riêng. Không còn bảng hiển thị DC WORLD CUP.
- [ ] Gửi lại mã phiên bản đã triển khai cùng ảnh danh sách ăn mừng và bảng quảng cáo trong trận.

### 4. Kiểm tra quyền sử dụng trước khi khai báo với Apple

Việc đổi tên giúp giảm khả năng gây hiểu nhầm về liên hệ với cầu thủ hoặc giải đấu. Chủ ứng dụng vẫn cần kiểm tra quyền sử dụng hình ảnh sân vận động, biểu tượng, âm thanh, mô hình và nội dung bên thứ ba khác. Lưu bằng chứng về nguồn gốc hoặc giấy phép. Không tự động chọn “No” trong mục Content Rights chỉ vì đã đổi tên.

Tham khảo [yêu cầu Content Rights của Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) và [App Review Guidelines, mục 5.2](https://developer.apple.com/app-store/review/guidelines/#intellectual-property).

### 5. Bảo vệ người dùng trong trò chuyện công khai và tin nhắn riêng

**Ưu tiên trước khi gửi duyệt.** Theo [App Review Guidelines, mục 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content), ứng dụng có nội dung do người dùng tạo cần đáp ứng bốn yêu cầu dưới đây. Khi rà soát mã nguồn, đã thấy địa chỉ hỗ trợ trong trang chính sách bảo mật nhưng chưa xác minh được đầy đủ các chức năng lọc, báo cáo và chặn. Kiểm tra bản đang chạy và bổ sung phần còn thiếu.

| Yêu cầu của Apple | Cách triển khai đề xuất |
|---|---|
| Lọc nội dung không phù hợp trước khi đăng | Kiểm tra trên máy chủ trước khi lưu hoặc phát tin qua WebSocket. Áp dụng cho phòng chung và tin nhắn riêng. Khi từ chối, thông báo cho người gửi và cho phép sửa nội dung. |
| Báo cáo nội dung và phản hồi kịp thời | Thêm nút **Báo cáo** tại từng tin nhắn. Cho chọn lý do và xác nhận đã tiếp nhận. Lưu mã tin nhắn, người gửi, người báo cáo và thời điểm. Phân công người phụ trách kiểm tra, xử lý và phản hồi. Giới hạn quyền xem báo cáo cho người có trách nhiệm. |
| Chặn người dùng có hành vi lạm dụng | Cho phép **Chặn** và **Bỏ chặn** theo tài khoản. Ngăn tin nhắn riêng và ẩn tin của người bị chặn trong phòng chung, kể cả khi tải lịch sử. Lưu trạng thái sau khi đăng nhập lại. Cho quản trị viên khóa tài khoản vi phạm khỏi dịch vụ. |
| Công khai thông tin liên hệ | Trang chính sách bảo mật đã có `support@deeplearn.vn`. Xác nhận hộp thư nhận được thư và có người theo dõi. Đề xuất thêm liên kết **Liên hệ hỗ trợ** trong mục Cộng đồng, kèm địa chỉ có thể sao chép nếu WebView không mở được ứng dụng email. |

#### Vị trí cần rà soát trong dự án dc-football

- `src/components/CommunitySocialView.tsx` — thao tác báo cáo, chặn và liên hệ hỗ trợ.
- `server/application/services/SocialService.ts` — kiểm tra nội dung, quyền gửi và lịch sử hội thoại.
- `server/presentation/realtime/RealtimeGateway.ts` — áp dụng kiểm tra trước khi phát tin trực tiếp và sau khi kết nối lại.
- `src/components/PrivacyPolicyView.tsx` và `src/i18n/locales/` — thông tin liên hệ và bản dịch.

#### Nghiệm thu với hai tài khoản thử nghiệm A và B

- [ ] A gửi tin bình thường và tin thuộc danh sách kiểm thử bị cấm ở cả hai kênh. B chỉ nhận tin hợp lệ, kể cả khi tải lại lịch sử.
- [ ] B báo cáo một tin của A. Quản trị viên nhận đúng nội dung, xử lý được và phản hồi cho B. A không thấy danh tính người báo cáo.
- [ ] B chặn A, đóng ứng dụng rồi đăng nhập lại. B không nhận tin riêng và không thấy tin của A trong phòng chung. Bỏ chặn và kiểm tra bằng tin mới.
- [ ] Khóa tài khoản thử nghiệm A từ phía quản trị. Kiểm tra cả phiên đang mở và lần kết nối lại. Khôi phục tài khoản sau khi thử.
- [ ] Kiểm tra liên hệ hỗ trợ từ WebView và xác nhận thư đến hộp thư phụ trách.
- [ ] Gửi ảnh hoặc video các bước trên, mã phiên bản và đường dẫn thao tác để ghi vào App Review Notes. Che thông tin cá nhân.

### 6. Khai báo độ tuổi trên App Store Connect

Với phòng trò chuyện toàn cầu và tin nhắn riêng đang hoạt động, chọn **Yes** cho **User-Generated Content** và **Messaging and Chat**. Việc bổ sung bộ lọc và nút chặn không làm thay đổi hai câu trả lời này. Đối chiếu các mục còn lại với chức năng thực tế của bản gửi duyệt theo [định nghĩa của Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions).
