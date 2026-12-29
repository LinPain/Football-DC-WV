# Football DC — Quyền nội dung và an toàn trò chuyện trước khi gửi App Store

**Phạm vi** — Dự án web `dc-football`, gồm giao diện trận đấu, cấu hình quảng cáo sân vận động và hệ thống trò chuyện. Không cần sửa ứng dụng Flutter cho năm thay đổi văn bản này.

## 1. Đổi bốn tên kiểu ăn mừng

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

## 2. Đổi tên trên bảng quảng cáo sân vận động

**DC WORLD CUP → DC GLOBAL CUP**

- Sửa giá trị mặc định trong `server/application/services/StadiumAdService.ts` tại lời gọi `buildDefaultPanels` của cấu hình `global`.
- Kiểm tra cấu hình đã lưu trên máy chủ. Nếu còn tên cũ, chỉ cập nhật trường `brandText` của các bảng liên quan. Giữ nguyên màu sắc, khẩu hiệu và cấu hình riêng của từng sân.
- Sau khi triển khai, kiểm tra phản hồi `GET https://apifootbal.deeplearn.vn/api/stadium-ads` và bảng quảng cáo thực tế trong trận.

## 3. Nghiệm thu sau khi triển khai

- [ ] Mở https://footbal.deeplearn.vn/ bằng trình duyệt và WebView. Kiểm tra tiếng Việt, tiếng Anh và các bản dịch còn lại.
- [ ] Chọn lần lượt bốn kiểu ăn mừng và ghi bàn. Tên mới khớp với động tác, không còn tên cầu thủ trên giao diện.
- [ ] Tải lại trang với lựa chọn đã lưu từ phiên bản cũ. Xác nhận lựa chọn vẫn đúng.
- [ ] Kiểm tra sân dùng cấu hình chung và sân có cấu hình riêng. Không còn bảng hiển thị DC WORLD CUP.
- [ ] Gửi lại mã phiên bản đã triển khai cùng ảnh danh sách ăn mừng và bảng quảng cáo trong trận.

## 4. Kiểm tra quyền sử dụng trước khi khai báo với Apple

Việc đổi tên giúp giảm khả năng gây hiểu nhầm về liên hệ với cầu thủ hoặc giải đấu. Chủ ứng dụng vẫn cần kiểm tra quyền sử dụng hình ảnh sân vận động, biểu tượng, âm thanh, mô hình và nội dung bên thứ ba khác. Lưu bằng chứng về nguồn gốc hoặc giấy phép. Không tự động chọn “No” trong mục Content Rights chỉ vì đã đổi tên.

Tham khảo [yêu cầu Content Rights của Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/app-information/) và [App Review Guidelines, mục 5.2](https://developer.apple.com/app-store/review/guidelines/#intellectual-property).

## 5. Bảo vệ người dùng trong trò chuyện công khai và tin nhắn riêng

**Ưu tiên trước khi gửi duyệt.** Theo [App Review Guidelines, mục 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content), ứng dụng có nội dung do người dùng tạo cần đáp ứng bốn yêu cầu dưới đây. Khi rà soát mã nguồn, đã thấy địa chỉ hỗ trợ trong trang chính sách bảo mật nhưng chưa xác minh được đầy đủ các chức năng lọc, báo cáo và chặn. Kiểm tra bản đang chạy và bổ sung phần còn thiếu.

| Yêu cầu của Apple | Cách triển khai đề xuất |
|---|---|
| Lọc nội dung không phù hợp trước khi đăng | Kiểm tra trên máy chủ trước khi lưu hoặc phát tin qua WebSocket. Áp dụng cho phòng chung và tin nhắn riêng. Khi từ chối, thông báo cho người gửi và cho phép sửa nội dung. |
| Báo cáo nội dung và phản hồi kịp thời | Thêm nút **Báo cáo** tại từng tin nhắn. Cho chọn lý do và xác nhận đã tiếp nhận. Lưu mã tin nhắn, người gửi, người báo cáo và thời điểm. Phân công người phụ trách kiểm tra, xử lý và phản hồi. Giới hạn quyền xem báo cáo cho người có trách nhiệm. |
| Chặn người dùng có hành vi lạm dụng | Cho phép **Chặn** và **Bỏ chặn** theo tài khoản. Ngăn tin nhắn riêng và ẩn tin của người bị chặn trong phòng chung, kể cả khi tải lịch sử. Lưu trạng thái sau khi đăng nhập lại. Cho quản trị viên khóa tài khoản vi phạm khỏi dịch vụ. |
| Công khai thông tin liên hệ | Trang chính sách bảo mật đã có `support@deeplearn.vn`. Xác nhận hộp thư nhận được thư và có người theo dõi. Đề xuất thêm liên kết **Liên hệ hỗ trợ** trong mục Cộng đồng, kèm địa chỉ có thể sao chép nếu WebView không mở được ứng dụng email. |

### Vị trí cần rà soát trong dự án dc-football

- `src/components/CommunitySocialView.tsx` — thao tác báo cáo, chặn và liên hệ hỗ trợ.
- `server/application/services/SocialService.ts` — kiểm tra nội dung, quyền gửi và lịch sử hội thoại.
- `server/presentation/realtime/RealtimeGateway.ts` — áp dụng kiểm tra trước khi phát tin trực tiếp và sau khi kết nối lại.
- `src/components/PrivacyPolicyView.tsx` và `src/i18n/locales/` — thông tin liên hệ và bản dịch.

### Nghiệm thu với hai tài khoản thử nghiệm A và B

- [ ] A gửi tin bình thường và tin thuộc danh sách kiểm thử bị cấm ở cả hai kênh. B chỉ nhận tin hợp lệ, kể cả khi tải lại lịch sử.
- [ ] B báo cáo một tin của A. Quản trị viên nhận đúng nội dung, xử lý được và phản hồi cho B. A không thấy danh tính người báo cáo.
- [ ] B chặn A, đóng ứng dụng rồi đăng nhập lại. B không nhận tin riêng và không thấy tin của A trong phòng chung. Bỏ chặn và kiểm tra bằng tin mới.
- [ ] Khóa tài khoản thử nghiệm A từ phía quản trị. Kiểm tra cả phiên đang mở và lần kết nối lại. Khôi phục tài khoản sau khi thử.
- [ ] Kiểm tra liên hệ hỗ trợ từ WebView và xác nhận thư đến hộp thư phụ trách.
- [ ] Gửi ảnh hoặc video các bước trên, mã phiên bản và đường dẫn thao tác để ghi vào App Review Notes. Che thông tin cá nhân.

## 6. Khai báo độ tuổi trên App Store Connect

Với phòng trò chuyện toàn cầu và tin nhắn riêng đang hoạt động, chọn **Yes** cho **User-Generated Content** và **Messaging and Chat**. Việc bổ sung bộ lọc và nút chặn không làm thay đổi hai câu trả lời này. Đối chiếu các mục còn lại với chức năng thực tế của bản gửi duyệt theo [định nghĩa của Apple](https://developer.apple.com/help/app-store-connect/reference/app-information/age-ratings-values-and-definitions).
