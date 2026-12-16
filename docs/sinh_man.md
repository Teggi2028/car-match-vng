# Kế hoạch: công cụ tự sinh màn và quy trình làm màn mới

Mục đích: khi được nhờ "làm màn 6" (kể cả ngay trong buổi phỏng vấn), làm xong trong vài phút, có số liệu chứng minh màn giải được và đúng độ khó.

## Đã có sẵn (không cần sửa code game)
- Game, menu, solver, test đều tự đếm màn: thêm `levels/level_06.json` là màn 6 xuất hiện.
- `Board.validate` kiểm tra dữ liệu, `Board.solve` tìm lời giải, `tools/solver.gd` đo tỉ lệ thắng khi chạm ngẫu nhiên và khi chơi tham lam.
- Định dạng màn:
  ```json
  { "name": "Tên màn", "holder_size": 5, "grid": ["RRB.", "#BB.", "..."] }
  ```
  `.` trống, `#` tường, chữ cái = màu (R G B Y P O). Mỗi màu chia hết cho 3. Rộng tối đa 6 cột.

## Phần 1: công cụ `tools/sinh_man.gd` (chưa làm)

**Cách gọi**
```
godot --headless --path . --script tools/sinh_man.gd -- \
  --rong 6 --cao 9 --mau 6 --xe 42 --tuong 8 --khay 4 \
  --muc-tieu 20-30 --hat 1 --ten "Tên màn" [--ghi levels/level_06.json]
```
- `--muc-tieu`: khoảng tỉ lệ thắng (%) của người chơi tham lam muốn đạt.
- `--hat`: hạt ngẫu nhiên (seed), cùng hạt thì ra cùng màn, để làm lại được.
- Không có `--ghi` thì chỉ in màn ra màn hình để xem trước, không đụng vào `levels/`.

**Cách làm bên trong**
1. **Dựng bàn:** đặt tường ngẫu nhiên, ưu tiên đối xứng trái phải cho đẹp và tránh tường ở hàng ngoài cùng. Tạo danh sách xe (mỗi màu 3, 6 hoặc 9 xe, tổng = `--xe`), xáo trộn rồi rải vào ô trống. Ô còn dư để `.`.
2. **Lọc nhanh:** `Board.validate` phải hợp lệ, `Board.solve` phải ra lời giải, và lúc đầu phải có ít nhất 2 xe chạm được.
3. **Đo độ khó:** chơi tham lam 300 ván để lọc. Màn nào lọt khoảng mục tiêu thì đo lại 2000 ván để chốt (cùng cách đo của `solver.gd`, nên tách `_random_win_rate` và `_greedy_moves` ra dùng chung, ví dụ thành hàm tĩnh trong `board.gd` hoặc file `tools/do_kho.gd`).
4. **Chỉnh dần (leo đồi):** nếu ngoài khoảng mục tiêu, đổi chỗ 2 xe khác màu rồi đo lại. Giữ thay đổi nếu tỉ lệ thắng gần mục tiêu hơn và màn vẫn giải được. Sau khoảng 200 lần mà chưa đạt thì dựng bàn mới. Giới hạn tổng thời gian khoảng 60 giây.
5. **In kết quả:** lưới, số xe, số màu, tỉ lệ thắng (ngẫu nhiên và tham lam), một lời giải, và hạt đã dùng.

**Kiểm tra công cụ:** chạy với thông số của màn 5 (`--rong 6 --cao 9 --mau 6 --xe 42 --tuong 8 --khay 4 --muc-tieu 20-30`) phải ra màn đạt mục tiêu trong vòng 1 phút. Chạy 2 lần cùng hạt phải ra cùng màn.

## Phần 2: quy trình khi được nhờ làm màn mới

1. **Hỏi lại nếu yêu cầu chưa nói rõ độ khó.** Màn 6 khó hơn màn 5 (tham lam dưới 20%) hay là màn ở mức vừa? Có cơ chế gì đặc biệt không? Mặc định đề xuất: màn 6 khó hơn màn 5 một chút, tham lam thắng 12–20%.
2. **Chọn thông số** dựa vào bảng các màn hiện có (cột tham lam lấy từ `tools/solver.gd`):

   | Màn | Bàn | Xe | Màu | Tường | Khay | Tham lam |
   |-----|-----|----|-----|-------|------|----------|
   | 1 | 3×3 | 6 | 2 | 0 | 7 | 100% |
   | 2 | 4×3 | 12 | 4 | 0 | 7 | 100% |
   | 3 | 5×5 | 18 | 3 | 4 | 5 | 93% |
   | 4 | 5×8 | 30 | 6 | 6 | 5 | 92% |
   | 5 | 6×9 | 42 | 6 | 8 | 4 | 24% |

   Muốn khó hơn: thêm xe, thêm tường, giảm khay (thấp nhất 3 ô), hoặc xếp màu xen kẽ nhiều hơn. Rộng tối đa 6 cột, cần thêm chỗ thì tăng số hàng.
3. **Sinh màn** bằng `tools/sinh_man.gd`, xem trước, rồi ghi ra `levels/level_06.json`.
   *Nếu công cụ chưa xong:* tự xếp tay một lưới theo bảng trên, chạy `tools/solver.gd`, đổi chỗ vài xe cho đến khi đạt mục tiêu.
4. **Kiểm tra:**
   - `godot --headless --path . --script tools/solver.gd`: màn mới giải được, đúng khoảng mục tiêu.
   - `godot --headless --path . --script tools/play_test.gd`: in "XONG: tất cả đều đúng".
   - Chụp ảnh xem màn có đẹp và vừa màn hình không: `godot --path . --script tools/chup_game.gd -- 6 docs/man6.png`.
5. **Nộp:** commit `levels/level_06.json`, cập nhật bảng độ khó trong README (câu 3) và CLAUDE.md nếu mục tiêu độ khó thay đổi. Chỉ xuất bản web (`bash tools/xuat_web.sh`) khi được bảo.

## Thứ tự làm công cụ
1. Tách hàm đo độ khó dùng chung giữa `solver.gd` và `sinh_man.gd`.
2. Viết `sinh_man.gd` bước 1–2–5 (sinh ngẫu nhiên, lọc, in), chưa có leo đồi.
3. Thêm đo độ khó, leo đồi, giới hạn thời gian.
4. Thử với thông số màn 5 như phần kiểm tra ở trên, ghi kết quả.
5. Thêm dòng vào AI_LOG, cập nhật README (câu 2 "làm được") và CLAUDE.md (lệnh chạy).
