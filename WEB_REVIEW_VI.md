# Football DC — Các mục cần xử lý trên web

**Phạm vi** — [Trang trò chơi](https://footbal.deeplearn.vn/), [chính sách bảo mật](https://footbal.deeplearn.vn/privacy-policy) và [yêu cầu xóa tài khoản](https://footbal.deeplearn.vn/delete-account). Có thể kiểm tra trước bằng trình duyệt với chế độ mô phỏng màn hình di động. Chưa đo hiệu năng trên thiết bị thật.

## 1. Cần sửa — Trang web hạn chế phóng to

Trong HTML của trang chủ, thẻ viewport có `maximum-scale=1.0, user-scalable=no`. Trình duyệt có áp dụng các thuộc tính này sẽ hạn chế người dùng phóng to văn bản. Kiểm tra cả hai trang pháp lý nếu dùng chung tệp HTML.

- Bỏ hai thuộc tính trên khỏi viewport dùng chung. Giữ `width=device-width, initial-scale=1.0, viewport-fit=cover`.
- Nếu thao tác kéo hoặc chạm nhiều ngón ảnh hưởng đến trận đấu, chỉ giới hạn cử chỉ trên vùng điều khiển hoặc canvas của trò chơi. Không khóa cử chỉ trên toàn bộ trang.
- **Nghiệm thu** — Người dùng có thể phóng to và cuộn để đọc nội dung, thao tác với biểu mẫu và quay lại. Khi chơi, kéo cần điều khiển không làm cuộn trang.

## 2. Cần kiểm tra — Chưa xác nhận có lỗi

| Tình huống | Cách kiểm tra | Kết quả mong muốn |
|---|---|---|
| Trang trống sau khi tải | Chặn tệp JavaScript chính hoặc giả lập mạng chậm, sau đó tải lại. | Khi khởi tạo thất bại, trang hiển thị thông báo và nút thử lại. WebView có thể đã báo tải xong HTML trước khi trò chơi sẵn sàng. |
| Mất kết nối trong trận | Vào phòng thử nghiệm, chuyển mạng sang Offline rồi bật lại. | Có trạng thái kết nối rõ ràng. Khi kết nối lại, đồng bộ thời gian và tỷ số từ máy chủ, không tạo thêm trận hoặc ghi kết quả hai lần. |
| Đổi tab khi đang giữ nút | Giữ nút chạy hoặc kéo cần điều khiển, đổi tab rồi quay lại. | Xóa trạng thái giữ nút, không tự chạy hoặc sút. Hạn chế dựng hình khi trang bị ẩn. Khi trở lại, chỉ duy trì một vòng lặp dựng hình. |
| Thay đổi kích thước | Thử 320×568, 667×375 và 844×390. Xoay màn hình và thay đổi chiều cao vùng hiển thị khi đang chơi. | Canvas cập nhật đúng tỷ lệ, vùng chạm khớp hình. Kiểm tra các nút sát mép màn hình khi chơi toàn màn hình. |
| Xóa tài khoản | Dùng tài khoản thử nghiệm và kiểm tra đường dẫn trực tiếp khi đã đăng nhập và chưa đăng nhập. | Người dùng tìm thấy cách yêu cầu xóa, thấy bước xác nhận, trạng thái xử lý và thông tin về dữ liệu được giữ lại nếu có. Không dùng tài khoản thật để thử. |

**Khi phát hiện lỗi**, vui lòng gửi đường dẫn, phiên bản web, kích thước màn hình, các bước tái hiện, kết quả thực tế và ảnh hoặc video. Che thông tin tài khoản và mã đăng nhập trước khi gửi.

Ứng dụng mở trực tiếp trang web trong WebView. Toàn bộ trò chơi và các màn hình tài khoản chạy trên web. Ứng dụng xử lý lỗi tải trang và cho phép thử lại.

## 3. Đo hiệu năng WebView và tối ưu trang web

Trong lần kiểm tra này, tệp `/assets/index-BS8lMS-j.js` có kích thước **535.985 byte khi truyền bằng gzip**, tương đương **1.917.261 byte sau giải nén**. Máy chủ đã bật bộ nhớ đệm một năm cho tệp có tên chứa mã phiên bản. Nên giữ cấu hình này. Kích thước tệp chưa đủ để kết luận nguyên nhân giật hoặc chậm.

1. **Khi mở ứng dụng** — Đo riêng lần tải đầu và lần mở lại. Dùng bảng Performance trong DevTools để kiểm tra thời gian tải, phân tích và chạy JavaScript trước khi người dùng có thể bấm nút chơi. Nếu phần dựng sân 3D chạy ngay từ màn hình đăng nhập, thử tách mô-đun để chỉ tải khi cần. So sánh cả thời gian vào trận đầu tiên.
2. **Trong trận** — Ghi 60 giây cùng một tình huống với đồ họa mặc định và chế độ tiết kiệm. So sánh thời gian mỗi khung hình ở phân vị 95, số tác vụ trên 50 ms và số lệnh vẽ. Nếu GPU quá tải, thử giảm độ phân giải canvas và bóng đổ. Nếu luồng chính quá tải, kiểm tra vòng lặp mô phỏng và cập nhật giao diện.
3. **Sau nhiều trận** — Vào trận rồi trở về menu 5 lần. Kiểm tra số vòng lặp requestAnimationFrame, trình nghe sự kiện, kết nối Socket.IO và tài nguyên WebGL có tăng liên tục không. Chỉ giải phóng tài nguyên không còn được dùng.
4. **Báo cáo** — Ghi phiên bản WebView, thiết bị, chế độ đồ họa và kết quả trước/sau. Không dùng FPS của Flutter để kết luận FPS của sân bóng WebGL.
