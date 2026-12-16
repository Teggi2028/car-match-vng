# Car Match clone – bài về nhà VNGGames Launchpad (Builder)

Dựng lại cơ chế chính của Car Match (Grand Games) bằng Godot 4.7, 5 màn khó dần.
Hạn nộp: 17:00 18/12/2026. Mã bài: LA-316252_Builder.
Repo: https://github.com/Teggi2028/car-match-vng · Chơi: https://teggi2028.github.io/car-match-vng/

## Thư mục
- `levels/level_XX.json` – dữ liệu từng màn. Game tự nạp level_01, 02… đến khi hết file. Thêm màn = thêm file, không sửa code.
- `scripts/board.gd` – luật chơi thuần (không vẽ) + hàm `solve`, dùng chung cho game, solver, test.
- `scripts/main.gd` – cảnh 3D (bàn, bãi giữ xe, camera chiếu thẳng), chạm xe, chuyển động, HUD.
- `scripts/route.gd` – hình học đường xe chạy (bo góc, đặt xe theo quãng đường).
- `scripts/ui/` – `screens.gd` (menu, bảng thắng/thua, cách chơi), `ui_kit.gd` (màu, nút dày, chữ viền), `icon.gd` (icon vẽ bằng code), `clouds.gd` (mây nền), `sfx.gd` (âm thanh tạo bằng code), `music.gd` (nhạc nền), `tutorial_anim.gd` (khung hướng dẫn chuyển động), `progress.gd` (lưu sao, tắt tiếng vào user://progress.cfg).
- `scripts/models/` – model xe 3D dựng từ khối cơ bản bằng code (`model_kit.gd` = hàm dựng chung; `bake` gộp khối thành ít lưới, màu ghi vào màu đỉnh).
- `tools/solver.gd` – kiểm tra màn giải được, đo tỉ lệ thắng khi chơi ngẫu nhiên/tham lam.
- `tools/play_test.gd` – test tự động: chơi hết các màn, kiểm tra thắng/thua.
- `docs/sinh_man.md` – kế hoạch công cụ tự sinh màn + quy trình khi được nhờ làm màn mới (màn 6…). Làm màn mới thì đọc file này trước.
- `AI_LOG.md` – nhật ký dùng AI (bắt buộc nộp, tối đa 15 dòng). Làm xong mỗi việc có dùng AI thì thêm dòng ngay.

## Lệnh
- Mở editor: `godot -e --path .`
- Chạy game: `godot --path .`
- Xuất bản web và đưa lên GitHub Pages (ghi đè nhánh gh-pages): `bash tools/xuat_web.sh`
- Chạy solver: `godot --headless --path . --script tools/solver.gd`
- Chạy test (mất ~2 phút): `godot --headless --path . --script tools/play_test.gd`
- Đo hiệu năng từng màn (cần màn hình, chỉ để so trước/sau): `godot --path . --script tools/do_hieu_nang.gd`
- Tạo lại nhạc nền sau khi sửa giai điệu (mất ~10 giây): `godot --headless --path . --script tools/tao_nhac.gd`
- Xuất âm thanh ra WAV để nghe thử: `godot --headless --path . --script tools/xuat_am_thanh.gd -- docs/am_thanh`
- Chụp ảnh màn chơi (cần màn hình): `godot --path . --script tools/chup_game.gd -- <màn> <file.png> [số_lần_chạm] [giây_chờ]`
- Chụp ảnh model (cần màn hình): `godot --path . --script tools/preview_model.gd -- res://scripts/models/xe_cuu_thuong.gd docs/preview` (nhiều model: nối bằng dấu phẩy)

## Luật đã chốt (giả định, cần chơi game gốc để xác nhận)
- Lưới ô vuông, mỗi xe chiếm 1 ô. `.` ô trống, `#` tường, chữ cái = màu xe.
- Chạm xe được khi có đường thẳng trống từ xe ra mép bàn ở ít nhất 1 hướng.
- Xe chạy vào khay chờ (`holder_size` ô). Đủ 3 xe cùng màu trong khay thì biến mất.
- Thắng: hết xe trên bàn và khay trống. Thua: khay đầy mà không ghép được.
- Mỗi màu phải có số xe chia hết cho 3.

## Quyết định
- Độ khó đo bằng tỉ lệ thắng của người chơi "tham lam" (solver). Màn 5 ~25%, các màn trước ≥90%.
- Màn rộng tối đa 6 cột (màn hình dọc, chiều ngang là giới hạn); cần thêm ô thì tăng số hàng.
- Bàn có đường vòng quanh; xe ra mép bàn rồi chạy theo đường vòng, rẽ vào bãi giữ xe phía dưới (không bay thẳng).
- Đồ họa 3D, chủ đề xe Việt Nam, không dùng file ảnh, model, font hay âm thanh ngoài. Riêng nhạc nền tạo bằng code nhưng quá chậm để dựng lúc chạy, nên lưu sẵn ra `audio/nhac_nen.wav`.
- Khử răng cưa chọn trong code (`_tune_quality`): cửa sổ thấp hơn 1600 điểm ảnh thì vẽ 3D lớn hơn tối đa 2 lần rồi thu lại, màn hình lớn thì dùng MSAA 2x.
- Giao diện kiểu game casual tươi sáng, KHÔNG dùng phong cách Giấy & Mực. Tên game trong màn hình: "GỠ KẸT XE".
- Cảnh luôn có chuyển động nhẹ (`_process` trong main.gd): xe rung như nổ máy, đèn ưu tiên (màu riêng #FF3322 và #2A6BFF) nhấp nháy, cây đung đưa, bóng mây trôi.
- Vào màn 1 từ menu thì hiện bảng "Cách chơi" (2 khung chuyển động: chạm xe chạy vào bãi; 3 xe cùng loại biến mất). Chơi lại không hiện.
- Sao mỗi màn tính theo số chỗ bãi trống ít nhất trong màn (≥3 trống: 3 sao, 2: 2 sao, còn lại 1). Mọi màn đều chọn được từ menu, không khoá.
- Chữ màu -> xe: R cứu hỏa, B CSGT, Y cứu thương, P xe tay ga, O xe côn tay, G xe số. Màu khác dùng xe số sơn màu đó. Không ghi tên hãng xe trong game.
- Xuất bản web (Godot web export, tắt thread) lên GitHub Pages hoặc itch.io. Cấu hình ở `export_presets.cfg` (preset "Web", ra `build/web/`, có kèm `levels/*.json`).
