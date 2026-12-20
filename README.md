# NetTruyen (bản dựng lại, không quảng cáo)

App đọc truyện tranh viết lại sạch từ kiến trúc & API contract của NetTruyen 1.1.2,
**tách biệt hoàn toàn** với bản gốc: không AdMob, không Firebase, không OneSignal, không WebView nặng.

- Version dạng `1.0.N` tự tăng mỗi lần GitHub Actions chạy (`1.0.8`, `1.0.9`, ...); `versionCode` cũng bằng `N` để cài đè được bản cũ.
- Tên app & icon launcher: lấy nguyên từ bản gốc (`assets/android_icons/`).
- Logo/avatar trong app: y hệt bản gốc (`assets/images/`).

## Chức năng

- Trang chủ: Carousel Truyện Đề Cử + Mới Cập Nhật, phân trang vô hạn.
- Chi tiết truyện: đọc từ đầu/mới nhất, theo dõi (đồng bộ `/follow/*`), thể loại, bình luận sticker/emoji + phản hồi.
- Đọc truyện: preload ảnh, **tự động sang chương kế khi cuốn đến cuối**, lưu lịch sử local và gọi `/history/update` với đúng key `userguid/comicid/chapterid` để server cộng exp/linh thạch.
- Thể loại: danh sách + lọc truyện theo thể loại.
- Bookmark: Theo dõi (local + sync server) | Lịch sử đọc.
- Tài khoản: đăng nhập email/password, sửa thông tin (`/user/update`), đổi mật khẩu (`/user/changePass`), thông báo, xóa cache, đăng xuất.
- **Linh thạch**: xem số dư/cấp/điểm, điểm danh, vòng quay may mắn, lịch sử (`/coin/status`, `/coin/checkin`, `/coin/spin`, `/coin/logs`) — không quảng cáo.
- Bình luận, phản hồi, thông báo, báo lỗi chương.

## Build & Release

Môi trường Termux hiện không có Flutter/Android SDK nên không biên dịch tại máy.
Mọi push lên `main` sẽ chạy `.github/workflows/build_apk.yml`:

1. Tạo wrapper Android nếu thiếu.
2. Chèn icon gốc + sửa `AndroidManifest.xml`: label `NetTruyen`, `android:icon`, `android:roundIcon`, quyền INTERNET.
3. Tính số `N` kế tiếp từ tag `v1.0.*` (bắt đầu từ 8) và ghi `version: 1.0.N+N` vào `pubspec.yaml`.
4. `flutter build apk --release` — 1 APK universal cho mọi điện thoại Android.
5. Đổi tên APK thành `net-1.0.N.apk` (ví dụ `net-1.0.8.apk`).
6. Upload artifact + **tự tạo GitHub Release** `v1.0.N` kèm đúng 1 APK.

Có thể chạy tay tab **Actions → Build Android APK → Run workflow** (có thể nhập release notes).

## Lưu ý kỹ thuật

- `pubspec.yaml` giữ mốc `version: 1.0.7+7`; workflow tự stamp `1.0.N+N` khi build, không commit ngược lên repo.
- Dùng Flutter 3.27.x (API `Color.withValues` yêu cầu tối thiểu 3.27).
- Config API tải từ gist cố định, có cache và fallback `https://nettruyen17s.com/api/app`.
- Đăng nhập Google: đặt secret repo `GOOGLE_SERVER_CLIENT_ID` (Web client ID) trong Settings → Secrets → Actions. Workflow truyền vào app qua `--dart-define`. Cần đăng ký **SHA-1 của keystore ký APK** vào OAuth client Android trong Google Cloud; SHA-1 được workflow in ra ở bước *Print APK signer fingerprint*. Nếu chưa có, nút Google báo "chưa cấu hình" và các chức năng khác vẫn dùng bình thường.
- Ký release dùng keystore cố định lưu trong 4 secret `ANDROID_KEYSTORE_B64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. **Lưu ý:** chữ ký này khác với 3 bản `v1.1.0`/`v1.0.3.5`/`v1.0.3.6` (ký bằng key debug tự sinh), nên cần gỡ bản cũ trước khi cài bản `v1.0.8+`.
- Cache chuyển sang SQLite có TTL (`LocalCacheDb`), không lưu JSON lớn trong SharedPreferences.
