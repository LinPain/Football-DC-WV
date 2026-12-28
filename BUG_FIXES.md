# Danh sách lỗi cần sửa

## Bối cảnh

- **Sản phẩm:** Ứng dụng DeepScan AI viết bằng Flutter
- **Mã nguồn đã kiểm tra:** `scan-ai/flutter_app`
- **Thông tin báo lỗi:** Ảnh chụp màn hình trên điện thoại Android ngày 18/12/2026.

Tài liệu này ghi lại các hiện tượng được báo cáo và các điểm phát hiện khi đọc mã nguồn. Đây là tài liệu phân loại và điều tra lỗi, chưa khẳng định nguyên nhân gốc. Cụ thể, cần kiểm tra log máy chủ/API để xác định lỗi OCR `502` và tài liệu không xuất hiện trong Thùng rác bắt nguồn từ ứng dụng, API hay dịch vụ bên ngoài.

## Các lỗi được báo cáo

### BUG-01 — OCR thất bại sau khi lưu bản quét

- **Bằng chứng:** Ảnh màn hình máy quét hiển thị: “Đã lưu tài liệu, nhưng OCR chưa chạy được: Yêu cầu thất bại (502)”. Tài liệu đã được lưu nhưng bước OCR thất bại.
- **Kết quả mong đợi:** Khi bật “Nhận dạng văn bản OCR tự động ngay”, OCR hoàn tất và tài liệu đã lưu có văn bản nhận dạng. Nếu không xử lý được, ứng dụng thông báo rõ cách thử lại và vẫn giữ tài liệu đã lưu.
- **Cách tái hiện:** Chụp hoặc chọn một trang, bật OCR tự động, lưu tài liệu và quan sát kết quả.
- **Hướng điều tra:** Kiểm tra yêu cầu `/api/v1/ocr/process` cùng log máy chủ và dịch vụ OCR bên ngoài quanh thời điểm trả về `502`. Kiểm tra khả năng truy cập ảnh, tình trạng dịch vụ, thời gian chờ và việc gọi lại OCR cho tài liệu đã lưu.
- **Vị trí mã nguồn:** `lib/features/scanner/scanner_screen.dart` (luồng lưu và OCR); `lib/core/services/api_service.dart` (`runOcr`).
- **Tiêu chí hoàn tất:** Khi thành công, văn bản và trạng thái OCR được lưu và hiển thị trong thư viện/trợ lý AI. Khi thất bại, ứng dụng nói rõ tài liệu đã được lưu và cho phép chạy lại OCR mà không cần quét lại.

### BUG-02 — Các điều khiển trong Trợ lý AI bị tràn khỏi màn hình nhỏ

- **Bằng chứng:** Ảnh màn hình Trợ lý AI có cảnh báo Flutter màu đỏ “OVERFLOWED BY 8.6 PIXELS” đè lên các điều khiển chọn ngôn ngữ nguồn và ngôn ngữ đích.
- **Kết quả mong đợi:** Các điều khiển dịch thuật vừa với chiều rộng điện thoại được hỗ trợ, cỡ chữ hệ thống và nội dung bản địa hóa mà không bị tràn bố cục.
- **Cách tái hiện:** Trên điện thoại gặp lỗi, mở **Trợ lý AI → Dịch thuật** và xem các danh sách chọn ngôn ngữ.
- **Hướng xử lý:** Điều chỉnh bố cục thích ứng trong `lib/features/assistant/ai_assistant_screen.dart`; cân nhắc cho các danh sách xuống dòng/xếp dọc hoặc dùng chiều rộng linh hoạt. Kiểm tra với nhãn tiếng Việt ở chiều rộng màn hình như ảnh chụp.
- **Tiêu chí hoàn tất:** Không còn cảnh báo tràn ở chiều rộng điện thoại nhỏ được hỗ trợ hoặc khi tăng cỡ chữ; các điều khiển vẫn sử dụng được.

### BUG-03 — Tài liệu đã xóa không xuất hiện trong Thùng rác

- **Bằng chứng:** Người dùng báo tài liệu đã xóa không xuất hiện; ảnh chụp cho thấy “Thùng rác (0)” và trạng thái thùng rác trống.
- **Kết quả mong đợi:** Tài liệu chuyển vào Thùng rác xuất hiện trong danh sách và bộ đếm. Khi khôi phục, tài liệu trở lại thư viện đang hoạt động.
- **Cách tái hiện:** Trong mục **Tài liệu**, chuyển một tài liệu vào Thùng rác rồi mở thẻ Thùng rác.
- **Hướng điều tra:** Flutter gọi `DELETE /api/v1/documents/{id}` để xóa mềm và tải danh sách Thùng rác bằng `GET /api/v1/documents?trash=true`. So sánh phản hồi API trước và sau khi xóa; kiểm tra trường/truy vấn xóa mềm ở máy chủ và tài khoản đang đăng nhập. Trong ứng dụng, xác nhận lỗi làm mới dữ liệu được hiển thị và danh sách được tải lại sau thao tác.
- **Vị trí mã nguồn:** `lib/core/services/api_service.dart` (`deleteDocument`, `listDocuments`); `lib/core/state/workspace_controller.dart` (`deleteOrRestoreDocument`, `refreshWorkspace`); `lib/features/documents/documents_screen.dart` (thẻ Thùng rác).
- **Tiêu chí hoàn tất:** Tài liệu đã xóa mềm xuất hiện trong Thùng rác sau khi làm mới hoặc mở lại ứng dụng; khôi phục sẽ đưa tài liệu khỏi Thùng rác và trở lại thư viện; xóa vĩnh viễn sẽ xóa tài liệu khỏi Thùng rác.

## Phát hiện bổ sung khi xem mã nguồn

### BUG-04 — Làm mới dữ liệu có thể giữ lại danh sách cũ nếu một yêu cầu thất bại

- **Bằng chứng:** `refreshWorkspace()` tải đồng thời tài liệu đang hoạt động, Thùng rác, thư mục và hồ sơ bằng `Future.wait`. Nếu một yêu cầu thất bại, hàm dừng trước khi gán kết quả. `deleteOrRestoreDocument()` bắt lỗi và hiển thị thông báo, nhưng các danh sách hiện tại có thể vẫn là dữ liệu cũ.
- **Kết quả mong đợi:** Ứng dụng thông báo khi làm mới thất bại để người dùng không tưởng dữ liệu cũ là dữ liệu mới; dữ liệu tải thành công độc lập vẫn có thể sử dụng khi phù hợp.
- **Hướng xử lý:** Cân nhắc tải từng nhóm dữ liệu độc lập hoặc hiển thị rõ trạng thái đang tải/làm mới thất bại. Tách thông báo thao tác xóa thành công khỏi lỗi làm mới để người dùng biết thao tác xóa có thành công hay không.
- **Vị trí mã nguồn:** `lib/core/state/workspace_controller.dart` (`refreshWorkspace`, `deleteOrRestoreDocument`).
- **Tiêu chí hoàn tất:** Lỗi tạm thời ở một API danh sách không khiến dữ liệu cũ được hiển thị như vừa cập nhật; người dùng có thể thử làm mới lại để lấy dữ liệu mới.

### BUG-05 — Trợ lý AI có thể âm thầm chuyển sang một tài liệu khác

- **Bằng chứng:** `_activeDoc()` trả về tài liệu đang chọn nếu tìm thấy; nếu không, hàm âm thầm trả về `docs.first`. Sau khi danh sách thay đổi hoặc tài liệu bị xóa, một thao tác AI có thể chạy trên tài liệu khác với tài liệu đang được hiển thị là đã chọn.
- **Kết quả mong đợi:** Nếu tài liệu đang chọn không còn tồn tại, ứng dụng cập nhật lựa chọn và giao diện trước khi cho phép thao tác, hoặc hiển thị trạng thái chưa chọn tài liệu.
- **Hướng xử lý:** Đồng bộ lại `_selectedDocId` khi danh sách tài liệu thay đổi; không âm thầm chạy thao tác trên tài liệu khác trong khi giao diện vẫn giữ lựa chọn cũ.
- **Vị trí mã nguồn:** `lib/features/assistant/ai_assistant_screen.dart` (`_activeDoc`, danh sách chọn tài liệu).
- **Tiêu chí hoàn tất:** Mọi thao tác AI chỉ áp dụng cho tài liệu đang được hiển thị là đã chọn.

## Thứ tự ưu tiên đề xuất

1. Điều tra lỗi OCR `502` bằng log API và làm rõ cách chạy lại OCR.
2. Sửa lỗi tràn giao diện dịch thuật trên chiều rộng điện thoại gặp lỗi.
3. Theo dõi API xóa mềm và tải Thùng rác; dựa vào phản hồi API để sửa bộ lọc phía máy chủ hoặc cách cập nhật trạng thái phía ứng dụng.
4. Xử lý việc hiển thị lỗi làm mới dữ liệu và lựa chọn tài liệu cũ trong Trợ lý AI.

## Danh sách kiểm tra sau khi sửa

- Lưu bản quét khi bật OCR; xác nhận OCR được lưu thành công và có thể chạy lại sau khi dịch vụ OCR gặp lỗi.
- Chuyển tài liệu vào Thùng rác, làm mới/mở lại ứng dụng, khôi phục tài liệu, rồi xóa vĩnh viễn một tài liệu khác.
- Mở mục Dịch thuật ở chiều rộng thiết bị gặp lỗi và tăng cỡ chữ hệ thống; xác nhận giao diện không bị tràn.
- Thay đổi hoặc xóa tài liệu đang chọn trong Trợ lý AI; xác nhận không thao tác nào âm thầm nhắm vào tài liệu khác.
- Làm cho một API danh sách trả lỗi; xác nhận ứng dụng thông báo dữ liệu có thể chưa được cập nhật.
