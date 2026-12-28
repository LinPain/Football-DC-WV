# Báo cáo lỗi từ pull mới

## Phạm vi kiểm tra

- **Nhánh được xem:** `origin/Tienanh_Frontend_Flutter`
- **So sánh với:** `origin/main`
- **Phạm vi:** Nhập ảnh/tài liệu, OCR, bố cục màn hình chi tiết, xuất file và chia sẻ.
- **Ngoài phạm vi:** Tính năng Trợ lý AI, tóm tắt, hỏi đáp, dịch và trích xuất AI.

Các mục dưới đây gồm lỗi người dùng báo cáo/ảnh chụp và phát hiện đối chiếu trực tiếp với pull. Các lỗi OCR `HTTP 502` cần log máy chủ để kết luận nguyên nhân gốc.

## Lỗi người dùng báo cáo và hiển thị trong ảnh

### BUG-01 — Nhập tài liệu báo thành công nhưng người dùng không thấy tài liệu được tạo

- **Hiện tượng:** Người dùng chọn nhập tài liệu/ảnh, ứng dụng hiện thông báo nhưng tài liệu không xuất hiện trong thư viện như mong đợi.
- **Đối chiếu pull:** `ScannerScreen._pickFromGallery()` dùng `pickMultiImage`, thêm các ảnh vào `_pages` rồi chuyển sang bước chỉnh sửa. Đây mới là bản nháp trong máy quét; chưa gọi API tạo tài liệu. Tài liệu chỉ được tạo sau khi người dùng bấm nút lưu tài liệu ở bước chỉnh sửa.
- **Nguyên nhân UX có thể có:** Thông báo số trang đã nhập có thể được hiểu là tài liệu đã được lưu vào thư viện, trong khi thao tác mới chỉ nhập ảnh vào bản nháp. Pull không có luồng nhập trực tiếp tệp PDF/tài liệu vào thư viện; luồng nhập hiện tại là ảnh từ thư viện ảnh.
- **Kết quả mong đợi:** Giao diện nói rõ ảnh đã được thêm vào bản nháp và hướng dẫn bước lưu tiếp theo, hoặc có luồng nhập hoàn chỉnh tạo tài liệu và lưu vào thư viện.
- **Vị trí mã nguồn:** `flutter_app/lib/features/scanner/scanner_screen.dart` (`_pickFromGallery`, `_saveDocument`).
- **Tiêu chí hoàn tất:** Sau thao tác nhập, người dùng thấy ảnh trong bước chỉnh sửa và được hướng dẫn rõ phải lưu; sau khi lưu, tài liệu xuất hiện trong thư viện. Nếu sản phẩm muốn nhập PDF/tệp, luồng đó cần được triển khai riêng.

### BUG-02 — OCR vẫn thất bại với HTTP 502

- **Bằng chứng:** Ảnh mới hiển thị thông báo dịch vụ máy chủ không phản hồi (HTTP 502). Tài liệu được lưu nhưng trạng thái vẫn “Chưa OCR”; nút “Chạy OCR” cũng báo lỗi.
- **Đối chiếu pull:** Pull tăng thời gian chờ của yêu cầu OCR trong `ApiService.runOcr()` lên 90 giây. Thay đổi timeout không xử lý được phản hồi HTTP 502 từ máy chủ/ngược dòng.
- **Kết quả mong đợi:** OCR hoàn tất và nội dung được lưu, hoặc ứng dụng báo lỗi cụ thể, giữ tài liệu đã lưu và cho phép thử lại.
- **Hướng điều tra:** Kiểm tra log backend cho `POST /api/v1/ocr/process` cùng thời điểm; xác minh tiến trình API có kết nối được tới dịch vụ OCR, ảnh/tài liệu có thể truy cập từ backend, cấu hình khóa/dịch vụ và giới hạn thời gian ở proxy. So sánh phản hồi API cho cùng một document ID khi gọi lại.
- **Vị trí mã nguồn Flutter:** `flutter_app/lib/core/services/api_service.dart` (`runOcr`); `flutter_app/lib/features/scanner/scanner_screen.dart` (OCR tự động sau khi lưu); `flutter_app/lib/features/documents/document_detail_screen.dart` (nút chạy lại OCR).
- **Tiêu chí hoàn tất:** OCR chạy được cho tài liệu đã lưu; khi dịch vụ lỗi, tài liệu vẫn có thể mở và nút thử lại không yêu cầu quét lại.

### BUG-03 — Giao diện chia sẻ bị tràn 10 px

- **Bằng chứng:** Ảnh màn hình mục chia sẻ hiển thị cảnh báo Flutter “OVERFLOWED BY 10 PIXELS” giữa hai danh sách chọn quyền truy cập và thời hạn.
- **Kết quả mong đợi:** Hai điều khiển vừa với màn hình điện thoại nhỏ và không bị tràn.
- **Đối chiếu pull:** Hai danh sách vẫn được bố trí cạnh nhau trong cùng một `Row`, mỗi bên `Expanded`. `isExpanded: true` giúp nội dung dropdown dùng chiều rộng được cấp nhưng không giải quyết trường hợp tổng chiều rộng tối thiểu của hai trường cộng khoảng cách lớn hơn vùng hiển thị.
- **Vị trí mã nguồn:** `flutter_app/lib/features/documents/document_detail_screen.dart` (`_buildShareTab`).
- **Tiêu chí hoàn tất:** Không có cảnh báo overflow trên chiều rộng thiết bị trong ảnh; khi thiếu chiều rộng, hai trường chuyển thành bố cục xếp dọc.

## Phát hiện thêm khi rà soát pull (ngoài tính năng AI)

### BUG-04 — Chọn mức nén PDF không ảnh hưởng đến file xuất

- **Bằng chứng từ mã nguồn pull:** Giao diện cập nhật `_pdfQuality` khi chọn “Chất lượng cao”, “Tiêu chuẩn” hoặc “Nén nhẹ”, nhưng `_handleExportPdf()` không truyền giá trị này vào `ExportService.exportPagesToPdfAndShare()`. Hàm tạo PDF cũng không nhận tham số chất lượng và thêm ảnh gốc vào PDF.
- **Kết quả mong đợi:** Mức chất lượng đã chọn làm thay đổi độ phân giải/kích thước ảnh trong PDF; lựa chọn được áp dụng nhất quán cho xuất toàn bộ và tách trang.
- **Vị trí mã nguồn:** `flutter_app/lib/features/documents/document_detail_screen.dart` (`_pdfQuality`, `_handleExportPdf`); `flutter_app/lib/core/services/export_service.dart` (`exportPagesToPdfAndShare`).
- **Tiêu chí hoàn tất:** Kiểm tra các mức nén tạo ra kết quả khác nhau về chất lượng/kích thước và vẫn giữ đúng số trang.

### BUG-05 — OCR thành công có thể hiện nhầm thông báo “Đã lưu thay đổi”

- **Bằng chứng từ mã nguồn pull:** Trong luồng lưu bản quét, sau khi API OCR trả thành công, ứng dụng gọi chuỗi bản địa hóa `toast_saved`. Bản tiếng Việt của chuỗi này là “Đã lưu thay đổi”, không xác nhận OCR đã hoàn tất. Trường hợp tắt OCR tự động cũng dùng cùng thông báo.
- **Kết quả mong đợi:** Thông báo phân biệt rõ tài liệu đã lưu với OCR đã hoàn tất; không báo OCR thành công khi OCR bị tắt.
- **Vị trí mã nguồn:** `flutter_app/lib/features/scanner/scanner_screen.dart` (`_saveDocument`); `flutter_app/lib/core/l10n/app_strings.dart` (`toast_saved`).
- **Tiêu chí hoàn tất:** OCR thành công hiển thị thông báo hoàn tất OCR; OCR thất bại báo lỗi và chỉ rõ tài liệu đã lưu; bỏ qua OCR chỉ báo lưu tài liệu.

### Hạng mục cần xác nhận — Xuất Word và In tài liệu

- **Bằng chứng:** Ảnh màn hình có nút “Xuất Word (.docx)” và “In tài liệu”. Trong pull mới, lưới xuất file chỉ có JPG, PNG, TXT và CSV; không thấy nút Word hoặc In.
- **Lưu ý:** Trên `origin/main`, hai nút này chỉ hiện thông báo “Đã chuẩn bị” mà chưa tạo file/in thật. Pull mới đã thay một số nút giả lập bằng chia sẻ file thật nhưng chưa bổ sung Word và In.
- **Cần xác nhận yêu cầu:** Nếu vẫn cần Word và In như giao diện hiện tại, cần triển khai thao tác thực tế hoặc ghi rõ chưa hỗ trợ và không hiển thị nút gây hiểu nhầm.
- **Vị trí mã nguồn:** `flutter_app/lib/features/documents/document_detail_screen.dart`; `flutter_app/lib/core/services/export_service.dart`.
- **Tiêu chí hoàn tất:** Các định dạng/chức năng được hiển thị đều thực hiện đúng thao tác hoặc được đánh dấu rõ là chưa hỗ trợ.

## Thứ tự ưu tiên đề xuất

1. Điều tra lỗi OCR `HTTP 502` bằng log backend/proxy/provider; timeout 90 giây trong app không đủ để xử lý mã lỗi này.
2. Sửa bố cục chia sẻ tràn 10 px trên điện thoại.
3. Làm rõ luồng nhập ảnh là bước nháp trước khi lưu; xác nhận nhu cầu nhập PDF/tệp riêng.
4. Truyền mức nén đã chọn vào dịch vụ xuất PDF.
5. Sửa thông báo thành công OCR/lưu để phản ánh đúng kết quả.
6. Xác nhận phạm vi hỗ trợ xuất Word và In theo giao diện mong muốn.

## Danh sách kiểm tra sau khi sửa

- Chọn nhiều ảnh, xác nhận ảnh xuất hiện trong bản nháp, lưu tài liệu và xác nhận tài liệu hiện trong thư viện.
- Thử nhập PDF/tệp nếu đây là loại tài liệu người dùng kỳ vọng được hỗ trợ.
- Chạy OCR tự động và chạy lại OCR thủ công; kiểm tra phản hồi API và nội dung/trạng thái OCR đã lưu.
- Mở mục chia sẻ trên điện thoại có chiều rộng như ảnh và xác nhận hai trường không tràn.
- Xuất PDF ở từng mức chất lượng và so sánh kích thước/chất lượng file.
- Đối chiếu nút Word/In trên giao diện với các định dạng/chức năng thực tế mà ứng dụng hỗ trợ.
