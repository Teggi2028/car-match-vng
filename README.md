# Gỡ Kẹt Xe – dựng lại cơ chế Car Match

Bài về nhà VNGGames Launchpad (Builder), mã LA-316252.

- **Chơi trên web:** https://teggi2028.github.io/car-match-vng/
- **Mã nguồn:** https://github.com/Teggi2028/car-match-vng
- **Engine:** Godot 4.7. Chạy: `godot --path .`
- **Nhật ký dùng AI:** [AI_LOG.md](AI_LOG.md)

**Cách chơi:** chạm vào xe có đường trống ra mép bàn, xe chạy vào bãi giữ xe. Đủ 3 xe cùng loại trong bãi thì cả 3 rời đi. Dọn hết xe là thắng, bãi đầy mà không ghép được là thua.

## 1. Bạn chọn game nào, và vì sao?

Car Match.

Car Match có hai lớp suy nghĩ: chọn thứ tự để xe có đường ra, và giữ bãi chờ không bị đầy. Lớp thứ hai cho mình một "nút vặn" độ khó rõ ràng (số ô bãi), đo được bằng solver. Maze Out! chỉ có lớp thứ nhất, Block Out! thiên về di chuyển khối, nên mình thấy Car Match hợp nhất để làm 5 màn khó dần trong 72 giờ.

## 2. Bạn làm được gì, chưa làm được gì?

**Làm được**
- Cơ chế chính: chạm xe, kiểm tra đường ra, bãi giữ xe, ghép 3, thắng, thua, chơi lại.
- 5 màn khó dần. Mỗi màn là một file `levels/level_XX.json`. Thêm màn 6 chỉ cần thêm file `level_06.json`, không sửa code.
- Công cụ kiểm tra màn (`tools/solver.gd`): xác nhận màn giải được, in một lời giải, đo tỉ lệ thắng khi chạm ngẫu nhiên và khi chơi tham lam (2000 ván mỗi kiểu).
- Test tự động (`tools/play_test.gd`) chơi hết 5 màn, kiểm tra thắng/thua.
- Đồ họa 3D với 6 loại xe Việt Nam, âm thanh và nhạc nền đều tạo bằng code, không dùng tài nguyên ngoài.
- Menu chọn màn có sao, bảng "Cách chơi" có hình chuyển động ở màn 1.
- Luật tìm hiểu từ nguồn trên mạng, sau đó chơi game gốc để đối chiếu: luật cơ bản khớp.

**Chưa làm được**
- Chưa có công cụ hỗ trợ như hoàn tác hay gợi ý nước đi.
- Chỉ có 5 màn, thiết kế bằng tay rồi đo bằng solver; chưa có công cụ tự sinh màn.
- Chưa cho người khác chơi thử để chỉnh màn. Độ khó hiện chỉ đo bằng người chơi giả lập trong solver.

## 3. Màn 5 khó hơn màn 1 ở chỗ nào? Bạn tăng độ khó bằng cách nào?

| Màn | Bàn | Xe | Màu | Tường | Bãi | Thắng khi chơi tham lam |
|-----|-----|----|-----|-------|-----|------|
| 1 Làm quen | 3×3 | 6 | 2 | 0 | 7 ô | 100% |
| 2 Xe chặn đường | 4×3 | 12 | 4 | 0 | 7 ô | 100% |
| 3 Bức tường | 5×5 | 18 | 3 | 4 | 5 ô | 93% |
| 4 Bãi xe đông | 5×8 | 30 | 6 | 6 | 5 ô | 92% |
| 5 Khay bốn ô | 6×9 | 42 | 6 | 8 | 4 ô | 24% |

Ở màn 1, xe nào cũng chạm được, bãi rộng nên không thể thua. Màn 5 khó hơn ở ba chỗ:
- Bãi chỉ còn 4 ô, nên chỉ được giữ tạm 1 xe lạc màu là bãi đã gần đầy.
- Nhiều xe bị kẹt sau xe khác hoặc sau tường, phải tính trước xe nào mở đường cho xe nào.
- 6 màu xếp xen nhau, nên cách "thấy xe nào hợp thì chạm" chỉ thắng khoảng 1/4 số ván.

Cách tăng độ khó là giảm số ô bãi, thêm tường, thêm màu và xe, rồi đo bằng người chơi "tham lam" (luôn ưu tiên xe ghép được ngay) trong solver. Mục tiêu: màn 1–4 thắng ≥90% để người mới học dần, màn 5 khoảng 25% để phải suy nghĩ thật sự. Lần đầu màn 5 vẫn thắng 92%, phải giảm bãi xuống 4 ô mới đạt mục tiêu.

## 4. Nếu có thêm 1 tuần, bạn làm gì trước tiên?

Thêm cơ chế mới để các màn sau có cái mới mà không chỉ to hơn:
- Xe bị che: chỉ lộ màu khi xe bên cạnh rời đi, người chơi phải đoán và tính trước.
- Xe chiếm nhiều ô (xe buýt, xe tải), cần nhiều chỗ trống hơn mới ra được.
- Trợ giúp hoàn tác 1 bước, để người chơi mới bớt nản ở màn khó.

Mỗi cơ chế bật bằng một trường trong file JSON của màn, solver và test được cập nhật theo để vẫn đo được độ khó.

## Tài nguyên

Không dùng ảnh, model, font hay âm thanh từ bên ngoài. Model xe, âm thanh và nhạc nền đều dựng bằng code trong `scripts/`.
