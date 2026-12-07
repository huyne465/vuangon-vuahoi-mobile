# Spec Rive: minh họa onboarding

Dành cho designer dựng file Rive. Bên app đã code sẵn chỗ hiển thị. Chỉ cần làm đúng **tên** và **View Model** ghi trong file này là bỏ file vào chạy được ngay, không phải sửa code.

## Dùng ở đâu
Lần đầu mở app, người mua thấy 4 trang giới thiệu. Mỗi trang có hình minh họa ở trên, bên dưới là tiêu đề và mô tả. **Chữ do app tự vẽ, trong file Rive không có chữ.** Hình hiển thị trong khung tỷ lệ 360:300, chiều ngang co giãn theo màn hình (khoảng 328–520 pt).

| Trang | Artboard | Tiêu đề app hiện bên dưới |
|---|---|---|
| 1 | `Discover` | Bữa tối ngon, giá hời |
| 2 | `Reserve` | Đặt giữ 0đ |
| 3 | `Pickup` | Tới quán, đưa mã QR |
| 4 | `Cancel` | Bận thì hủy sớm |

## File giao
- Một file **`onboarding.riv`**, export cho runtime mới nhất (Rive Editor → Export → For runtime). Gửi kèm file nguồn `.rev`.
- Nặng **dưới 300 KB**. Chỉ dùng vector: không ảnh bitmap, không chữ, không font nhúng, không âm thanh.
- Có **4 artboard** đúng tên ở bảng trên (phân biệt hoa thường). Mỗi artboard:
  - Kích thước **360 × 300**, nền trong suốt.
  - Nội dung chính nằm trong vùng an toàn **320 × 260** ở giữa.

## View Model và state machine (mỗi artboard giống nhau)
App điều khiển bằng **Data Binding**, không dùng input của state machine (bản runtime hiện tại đã đánh dấu input là cũ).
- **View Model** tên **`Onboarding`**, có một property **`active`**, kiểu boolean, mặc định `false`.
- Gán `Onboarding` làm **view model mặc định** của cả 4 artboard (Data tab → chọn artboard → View Model). Instance mặc định phải tick **exported**, nếu không app không tìm thấy.
- State machine tên **`Main`**, chỉ cần một layer. Các transition chạy theo property `active` đã bind (điều kiện dùng `Onboarding/active`, không tạo input riêng).
- Hành vi:
  - `active = false`: đứng yên ở tư thế đầu (pose 0). Đây là hình người dùng thấy khi lướt qua trang.
  - `active = true`: chạy **`intro`** một lần (0,8–1,2 s), xong chuyển sang **`idle`** lặp liên tục (2–4 s mỗi vòng, chuyển động nhẹ, nối vòng không bị giật).
  - Chuyển từ `true` về `false`: quay lại pose 0, tức thì hoặc trong khoảng 150 ms.
- App đặt `active = true` khi trang hiện ra, và `false` khi người dùng lướt sang trang khác. Mỗi lần quay lại trang, intro chạy lại.

## Phong cách
- Phẳng, góc bo tròn, nét viền khoảng 3 px màu ink, không gradient nặng, không đổ bóng thật. Nhìn ấm và gọn, hợp với app đồ ăn.
- **Nhân vật chính là chiếc túi trong logo** (file `assets/brand/icon-1024.png` trong repo). Thêm mắt hoặc mặt đơn giản thì được, nhưng không biến thành emoji.
- Nhịp chuyển động giống app:
  - Vật xuất hiện: ease-out mạnh, kiểu cubic-bezier(0.22, 1, 0.36, 1).
  - Vật đáp xuống: nảy nhẹ (back-out).
  - Con dấu: đập xuống từ cỡ khoảng 2,1 lần, xuống 0,9 rồi về 1, xoay khoảng −28° về −12°, có vòng lan ra.

| Vai trò | Màu |
|---|---|
| Chính (túi, nút) | `#C3441B` |
| Nhấn, điểm sáng | `#E55A2B` |
| Nền mảng, blob | `#FFF0E6` |
| Viền, điện thoại, chi tiết đậm | `#182420` |
| Phụ, đồ vật nền | `#54625E` |
| Xác nhận (dấu tích, con dấu) | `#287A4D` |
| Trắng | `#FFFFFF` |

## Kịch bản từng cảnh

### `Discover` — túi đồ ăn cuối ngày
- **Pose 0:** blob nền màu `#FFF0E6`, góc trên có mặt trời lặn hoặc hoàng hôn, túi đứng giữa.
- **Intro:**
  - 2–3 ghim bản đồ nảy lên lần lượt quanh túi, mỗi ghim cách nhau khoảng 80 ms.
  - Túi nhún xuống rồi bật lên.
  - Một tag giá (hình chữ nhật bo góc, bên trong là gạch ngang tượng trưng, không có chữ) rơi xuống móc vào quai túi.
- **Idle:** hơi nóng bốc lên từ miệng túi (2–3 vệt cong mờ dần), các ghim nhấp nhô lệch nhịp nhau.

### `Reserve` — đặt giữ
- **Pose 0:** một chiếc điện thoại đơn giản màu ink, trên màn có thẻ túi và nút màu `#C3441B`.
- **Intro:**
  - Ngón tay (hoặc con trỏ tròn) chạm vào nút, nút lún xuống rồi có ripple.
  - Bộ đếm số túi bật từ 1 lên 2, kiểu chấm tròn: thêm một chấm.
  - Một tấm vé có răng cưa ở mép trượt ra từ điện thoại.
- **Idle:** vé lắc nhẹ, nút thở (scale 1 ↔ 1,03).

### `Pickup` — tới quán, đưa QR
- **Pose 0:** quầy quán ở bên phải, có mái hiên sọc `#E55A2B`/trắng. Điện thoại bên trái, trên màn là ô QR tượng trưng (các ô vuông).
- **Intro:**
  - Tia quét từ quầy lướt qua ô QR.
  - Con dấu tích màu `#287A4D` đập xuống theo nhịp con dấu ở phần Phong cách.
  - Túi trượt từ quầy sang phía người nhận.
- **Idle:** túi đung đưa nhẹ, mái hiên phấp phới.

### `Cancel` — bận thì hủy sớm
- **Pose 0:** đồng hồ tròn, bên cạnh là túi.
- **Intro:**
  - Kim đồng hồ quay nhanh tới vạch đánh dấu (giờ lấy).
  - Một nút "×" tròn được chạm vào.
  - Túi nhảy ngược về kệ, rồi có một bàn tay khác (hoặc trái tim) hiện ra nhận túi. Ý là quán bán được cho người khác.
- **Idle:** kim giây chạy, trái tim đập nhẹ.

## Checklist trước khi gửi
- [ ] Tên file `onboarding.riv`. Bốn artboard `Discover`, `Reserve`, `Pickup`, `Cancel` có kích thước 360×300.
- [ ] Mỗi artboard có view model mặc định `Onboarding` (instance exported) với boolean `active`, và state machine `Main` chạy theo property đó. Pose 0 đứng yên khi `active` là false.
- [ ] Intro dưới 1,2 s; idle lặp không bị giật.
- [ ] Không có chữ, ảnh bitmap, font hay âm thanh. Nặng dưới 300 KB.
- [ ] Chỉ dùng màu trong bảng.

## Bên app làm gì
- File đặt ở `assets/rive/onboarding.riv`.
- Khi chưa có file, khi lỗi, hoặc khi máy bật "giảm chuyển động", app hiện một hình tĩnh thay thế. Designer không cần làm bản tĩnh riêng.
- Nếu tên artboard, state machine, view model hoặc property không khớp spec, bản debug sẽ ghi ra log danh sách artboard, state machine và property của view model có trong file để đối chiếu.
