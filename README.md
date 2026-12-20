# Comic Reader v1.0.1

App đọc truyện tranh độc lập (version `1.0.1+2`), viết lại sạch từ kiến trúc & API contract của bản gốc nhưng **tách biệt hoàn toàn** (không AdMob, không Firebase, không OneSignal, không WebView nặng).

## Những lỗi bản gốc đã được sửa
1. **Lỗi `LateInitializationError` ở `GlobalData.config`**: thay `static late Map` bằng `AppConfigService` có cache cục bộ + tải nền an toàn + `try/catch`.
2. **Cache JSON lớn vào `SharedPreferences`**: chuyển sang **SQLite (`LocalCacheDb`)** có TTL, đồng thời lưu lịch sử đọc cục bộ tức thì.
3. **Lệch key `fromJson`/`toJson` ở `DetailComicModel`**: bản gốc đọc `name/imageUrl/genres/description` nhưng ghi `title/thumbnail/genre/desc`; bản v1.0.1 đã đồng bộ hoàn toàn.
4. **Gọi chồng API khi tìm kiếm**: thêm debounce 350ms + `CancelToken`.
5. **Thiếu retry / log bừa**: dùng 1 `Dio` singleton với Bearer token interceptor, retry 1 lần khi timeout/5xx, bỏ `print()` trong release.
6. **Tối ưu đọc truyện**: `ListView.builder` + `cacheExtent: 1200` + `memCacheWidth` theo độ phân giải màn hình + preload 2 ảnh tiếp theo + prefetch chương kế.

## Cách build APK
Môi trường Termux hiện không có Flutter/Android SDK nên không thể biên dịch APK trực tiếp trên máy này. Bạn có 2 cách:

### Cách 1: Build trên GitHub Actions (khuyên dùng, không cần cài gì)
1. Push thư mục `comic_reader_v1/` lên repo GitHub mới.
2. Workflow `.github/workflows/build_apk.yml` sẽ tự động tạo wrapper Android, cài Flutter 3.27 và build file APK release (`--split-per-abi`).
3. Tải APK trong mục **Actions → Artifacts**.

### Cách 2: Build trên máy tính có Flutter
```bash
cd comic_reader_v1
flutter create --org com.custom.comicreader --project-name comic_reader --platforms android .
flutter pub get
flutter build apk --release --split-per-abi
```
