# App Privacy (App Store) và Data safety (Google Play)

Câu trả lời để điền form khi nộp app. Phải khớp với `ios/Runner/PrivacyInfo.xcprivacy` và trang https://vnvh.huybuu.site/privacy. Đổi tính năng có thu dữ liệu mới thì sửa cả 3 nơi.

## Thông tin chung
- Privacy Policy URL: `https://vnvh.huybuu.site/privacy` (tiếng Anh: thêm `?lang=en`)
- Xóa tài khoản: trong app (Tài khoản → Cài đặt → Xóa tài khoản, xác nhận bằng mã email) và trang `https://vnvh.huybuu.site/account-deletion`
- Không có quảng cáo, không SDK phân tích hay theo dõi, không có Firebase/Sentry. Thông báo nhắc giờ nhận là thông báo cục bộ trên máy.
- Vị trí chỉ dùng trên máy để tính khoảng cách → **không** khai là thu thập.
- Thanh toán VNPAY nhập trên trang của VNPAY → app không thu số thẻ/tài khoản → **không** khai Payment Info.
- Bản đồ tải ảnh từ OpenStreetMap (nhận IP + vùng bản đồ, không có tài khoản) → không khai là thu thập; đã ghi trong chính sách.

## App Store Connect → App Privacy
**Do you or your third-party partners collect data from this app?** Yes.

Mọi mục dưới đây: **Linked to the user: Yes · Used for tracking: No · Purpose: App Functionality** (không chọn mục đích khác).

| Nhóm | Loại dữ liệu | Dùng để |
|---|---|---|
| Contact Info | Name | Tên hiển thị trên vé cho quán |
| Contact Info | Email Address | Đăng nhập bằng mã, gửi email vé |
| Contact Info | Phone Number | Quán gọi khi khách đến nhận túi |
| Identifiers | User ID | Tài khoản trên máy chủ |
| Purchases | Purchase History | Vé đã giữ, đã nhận, đã hủy |
| User Content | Photos or Videos | Ảnh báo lỗi túi, ảnh món khi đăng ký bán hàng, ảnh túi của quán |
| User Content | Customer Support | Mô tả khi báo lỗi túi |
| Other Data | Other Data Types | Hồ sơ quán: địa chỉ quán, số GPKD / mã số thuế |

Không chọn: Health, Financial Info, Location, Sensitive Info, Contacts, Browsing/Search History, Usage Data, Diagnostics.

## Google Play Console → Data safety
- **Does your app collect or share any of the required user data types?** Yes
- **Is all of the user data collected by your app encrypted in transit?** Yes (HTTPS)
- **Do you provide a way for users to request that their data is deleted?** Yes (trong app + URL xóa tài khoản ở trên)
- **Shared:** không chọn chia sẻ cho mục nào. Tên, số điện thoại, mã vé gửi cho quán là do người dùng chủ động đặt túi; VNPAY và hạ tầng là bên xử lý thay mình. Hai trường hợp này Google không tính là chia sẻ.

Mọi mục dưới đây: **Collected · Not shared · Processed ephemerally: No · Purpose: App functionality, Account management**.

| Nhóm | Loại dữ liệu | Bắt buộc? |
|---|---|---|
| Personal info | Name | Bắt buộc |
| Personal info | Email address | Bắt buộc |
| Personal info | Phone number | Bắt buộc khi giữ túi |
| Personal info | User IDs | Bắt buộc |
| Personal info | Address | Không bắt buộc (chỉ khi đăng ký bán hàng) |
| Personal info | Other info | Không bắt buộc (GPKD / mã số thuế khi đăng ký bán hàng) |
| Financial info | Purchase history | Bắt buộc |
| Photos and videos | Photos | Không bắt buộc |
| App activity | Other user-generated content | Không bắt buộc (mô tả báo lỗi túi) |

Không chọn: Location, Messages, Audio, Files and docs, Calendar, Contacts, App info and performance, Web browsing, Device or other IDs, Health and fitness.

## Quyền trên máy
- iOS (`Info.plist`): Camera (quét QR, chụp ảnh túi/món/báo lỗi), Thư viện ảnh (chọn ảnh), Vị trí khi dùng app (khoảng cách, không gửi đi).
- Android: `INTERNET`, `CAMERA`, `ACCESS_COARSE_LOCATION`, `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` (đặt lại nhắc giờ nhận sau khi khởi động máy).
