# Nhật ký dùng AI

Mẫu theo đề bài. Mỗi dòng là một việc có dùng AI. Cột cuối do mình (người làm bài) tự ghi sau khi review.

| Việc | Công cụ | AI làm gì | Bạn phải sửa gì |
|------|---------|-----------|-----------------|
| Đọc đề | Claude Code | Tóm tắt yêu cầu trong PDF, phát hiện bảng chấm điểm bị mất tên tiêu chí | Sửa hướng làm theo quy trình của riêng mình |
| Tìm hiểu luật 3 game | Claude Code | Tìm nguồn trên mạng về luật Car Match, Block Out!, Maze Out!, so sánh độ khó khi làm | Nguồn ít, phải tự chơi thử để xác nhận luật |
| Chọn engine | Claude Code | So sánh Godot với Unity theo deadline 72 giờ, đề xuất Godot | Không phải sửa, đồng ý chọn Godot |
| Luật chơi + giao diện | Claude Code | Viết board.gd (luật), main.gd (vẽ, animation, nút chơi lại) | Phần luật không phải sửa; giao diện làm lại nhiều lần ở các bước sau |
| Thiết kế 5 màn | Claude Code | Viết script Python tạm để thử nhiều cách xếp màu, chọn cách có độ khó đúng mục tiêu; sau đó dựng lại màn 4–5 dạng hẹp và cao (5×8, 6×9) | Lần đầu màn 5 quá dễ (chơi tham lam thắng 92%), phải đổi khay còn 4 ô; màn rộng 7 cột hiển thị nhỏ, phải yêu cầu dựng lại |
| Solver + test | Claude Code | Viết solver.gd (kiểm tra giải được, đo tỉ lệ thắng) và play_test.gd | Phải yêu cầu thêm người chơi tham lam, vì chạm ngẫu nhiên không phản ánh đúng độ khó |
| Model xe 3D | Claude Code | Dựng 6 xe Việt Nam (cứu hỏa, CSGT, cứu thương, tay ga, côn tay, xe số) từ khối cơ bản bằng code, viết công cụ chụp ảnh xem trước | Xem ảnh chụp, phải yêu cầu chỉnh tỉ lệ và chi tiết từng xe |
| Ráp cảnh 3D vào game | Claude Code | Dựng bàn đường nhựa, bồn cây, bãi giữ xe, camera nghiêng; xe quay đầu chạy vào bãi | Hình khó nhìn, cạnh sắc; xe bay thẳng vào bãi như bị bốc lên, phải yêu cầu làm lại |
| Đối chiếu đề bài | Claude Code | Lập bảng yêu cầu của đề và việc đã/chưa làm; trước khi nộp kiểm tra lại, gộp nhật ký này còn 15 dòng, viết nháp README | AI không cập nhật nhật ký này sau mỗi việc, phải nhắc |
| Giao diện kiểu game | Claude Code | Làm menu chọn màn có sao, HUD (số xe còn lại, cảnh báo bãi sắp đầy), bảng thắng/thua, pháo giấy, âm thanh tạo bằng code | Bỏ phong cách Giấy & Mực, chọn hướng game casual tươi sáng; chữ và nút nhỏ trên điện thoại, phải yêu cầu phóng to |
| Nền trời, tương phản | Claude Code | Đo màu trên ảnh chụp, tìm ra cảnh bị cháy sáng; giảm ánh sáng, đổi nền thành trời xanh có mây, bàn nằm trên đảo cỏ, mặt đường xám tối | Nền xanh lá quá sáng, giao diện khó nhìn, phải yêu cầu sửa |
| Trau chuốt đồ họa, đường chạy xe | Claude Code | Thêm đường vòng quanh bàn, xe chạy theo đường và ôm cua vào bãi; bo tròn cạnh khối, tăng số mặt bánh xe, bóng đổ nét và mềm hơn; đo tốc độ khung hình để chọn cách khử răng cưa theo cỡ màn hình; gộp khối mỗi xe | Đồ họa còn góc cạnh, phải yêu cầu làm mượt thêm; chơi thử xong phải yêu cầu bớt răng cưa, tăng tương phản, tối ưu chuyển động của xe |
| Tiếng xe, màn rộng, cảnh động | Claude Code | Tạo tiếng riêng cho từng loại xe, tiếng ghép cao dần; thu hẹp đường và lề để màn rộng to hơn; thêm đèn ưu tiên nhấp nháy, xe rung nhẹ, cây đung đưa, bóng mây trôi | Tiếng bấm đơn điệu rồi lại quá ồn, màn rộng bị nhỏ, cảnh quá tĩnh, phải yêu cầu sửa nhiều lần |
| Nhạc nền, hướng dẫn, xuất bản web | Claude Code | Soạn nhạc nền bằng code (lưu sẵn ra file vì dựng lúc chạy mất 10 giây); bảng "Cách chơi" màn 1 với 2 khung chuyển động vẽ bằng code; xuất bản web lên GitHub Pages | Mình đưa ảnh mẫu để AI làm bảng hướng dẫn kiểu gif theo ý mình; nhạc nền nghe thử chưa hợp, phải yêu cầu đổi giai điệu |
| Tối ưu hiệu năng | Claude Code | Viết tool đo lệnh vẽ và thời gian khung hình từng màn; gộp màu xe vào màu đỉnh nên màn 5 giảm từ 1329 xuống 613 lệnh vẽ; gộp bàn thành một lưới; nhớ sẵn lưới từng loại xe; bản web giảm bóng và độ phân giải vẽ; màn hình chờ web có thanh tiến độ; tách menu/bảng và đường xe chạy khỏi main.gd | Số đo trên máy dùng chung GPU với trình duyệt bị nhiễu, phải đo nhiều lần và lấy trung vị |
