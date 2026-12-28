# Football DC — Đợt 2: Kiểm tra hiệu năng WebView trên Android

Các số liệu dưới đây được ghi nhận **trước khi áp dụng các bản sửa đợt 1** trên [Football DC](https://footbal.deeplearn.vn/). Sau khi triển khai bản sửa, vui lòng đo lại trên cùng thiết bị để xác định vấn đề nào còn tồn tại.

## Kết quả đo ban đầu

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

## Đối chiếu sau khi sửa

Ghi mã bản phát hành, thiết bị, phiên bản WebView và mức đồ họa. Chơi cùng một tình huống ít nhất 30 giây mỗi lần, lặp lại ba lần. Đo riêng lúc đang chơi và 60 giây sau khi trở về menu.

| Chỉ số | Trước đợt 1 | Sau đợt 1 |
|---|---:|---:|
| FPS trung bình khi chơi | 19,0 | Chưa đo |
| Tỷ lệ khoảng cách khung hình trên 33,4 ms | 53,6% | Chưa đo |
| PSS cao nhất ghi nhận trong trận | 1.403,3 MiB | Chưa đo |
| PSS sau khi về menu 60 giây | Chưa xác nhận | Chưa đo |

Nếu hiện tượng giật vẫn còn, gửi kèm kết quả từng lần đo trên Chrome và WebView để xác định phần cần tối ưu tiếp.
