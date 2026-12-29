# Hướng dẫn chạy thử, nối Backend & xuất bản ứng dụng Sách Hội Thánh

Tài liệu này tóm tắt ngắn gọn các bước vận hành dự án Flutter (`Android & iOS`) dựa trên [MVP_SPEC.md](./MVP_SPEC.md) và [AGENTS.md](./AGENTS.md).

---

## 1. Chạy thử nhanh (không cần server)
- **Kiểm tra tự động:**
  ```powershell
  C:\src\flutter\bin\flutter.bat analyze
  C:\src\flutter\bin\flutter.bat test
  ```
- **Chạy trên điện thoại Android cắm cáp USB (đã bật Gỡ lỗi USB) hoặc máy ảo:**
  ```powershell
  C:\src\flutter\bin\flutter.bat devices
  C:\src\flutter\bin\flutter.bat run
  ```
- **Chạy xem thử trên trình duyệt (máy tính / iPad / Android cùng Wi-Fi):**
  ```powershell
  C:\src\flutter\bin\flutter.bat run -d web-server --web-hostname 0.0.0.0 --web-port 8080
  ```
  - Máy tính: `http://localhost:8080`
  - Điện thoại / iPad cùng Wi-Fi: `http://<IP-máy-tính>:8080` *(nếu bị chặn, mở cổng `8080` tạm trong Windows Firewall)*.

---

## 2. Nối Backend thật (Supabase hoặc Firebase)
Toàn bộ lớp giao diện (`lib/ui/`) đã tách hoàn toàn khỏi nguồn dữ liệu. Khi Hội Thánh tạo dự án đám mây:
1. Điền cấu hình vào biến môi trường `--dart-define` theo mẫu [lib/services/backend_config_example.dart](./lib/services/backend_config_example.dart).
2. Viết các lớp mới thực thi đúng các interface sẵn có:
   - `LibraryRepository` ([lib/services/library_repository.dart](./lib/services/library_repository.dart))
   - `CommunityRepository` ([lib/services/community_repository.dart](./lib/services/community_repository.dart))
   - `ResourcesRepository` ([lib/services/resources_repository.dart](./lib/services/resources_repository.dart))
   - `SyncTransport` ([lib/services/sync_service.dart](./lib/services/sync_service.dart))
3. Bật đăng nhập nhẹ (Email/OTP) để đồng bộ vị trí đọc, ghi chú, tô sáng, bookmark, Nhóm nhỏ và Cầu thay giữa nhiều thiết bị của cùng một thành viên.

---

## 3. Nạp giọng đọc ONNX Nam / Nữ miền Nam (Sài Gòn) offline
Xem chi tiết tại [assets/tts_models/README.md](./assets/tts_models/README.md):
- Đặt 2 file `vi_south_male.onnx` và `vi_south_female.onnx` vào `assets/tts_models/`
- Khai báo thư mục `assets/tts_models/` trong `pubspec.yaml`
- Khi gắn engine native (ví dụ `sherpa_onnx`), cập nhật hàm `speakWithPack` trong [lib/services/onnx_voice_pack_provider.dart](./lib/services/onnx_voice_pack_provider.dart).

---

## 4. Xuất bản lên Android & iOS
- **Thay nhận diện chính thức:** Tên ứng dụng, biểu tượng App Icon, màn hình chờ (Splash Screen), và tên Hội Thánh trong [lib/core/constants/app_constants.dart](./lib/core/constants/app_constants.dart).
- **Android (Google Play):**
  ```powershell
  C:\src\flutter\bin\flutter.bat build appbundle --release
  ```
- **iOS / iPadOS (TestFlight / App Store):** Build trên máy Mac có Xcode (`flutter build ipa --release`) hoặc qua dịch vụ CI đám mây (Codemagic / GitHub Actions).
