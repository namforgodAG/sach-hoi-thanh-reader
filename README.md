# Sách Hội Thánh — Đọc chuẩn Apple Books • Nghe chuẩn LaziBook

Ứng dụng đọc sách và nghe sách đa nền tảng (**Android, iOS & Web**) viết bằng **Flutter**, kết hợp trải nghiệm đọc sách tinh tế chuẩn **Apple Books** với hệ thống nghe sách đa tính năng chuẩn **LaziBook**, tối ưu riêng cho cộng đồng Hội Thánh Việt Nam.

## Tính năng nổi bật

### 1. Trải nghiệm Đọc sách chuẩn Apple Books
- **Thư viện & Đang đọc:** Hiển thị trọn vẹn trang bìa (`BoxFit.contain`, không cắt xén, không đè chữ), vòng tròn mục tiêu đọc & nghe mỗi ngày, nút **Nhập sách** góc trên phải (`.epub`, `.pdf`, `.docx`, `.md`, `.txt`) và gỡ bỏ sách tự thêm có xác nhận.
- **Lật trang 3D & 2 trang song song (iPad):** Hỗ trợ 3 chế độ (*Lật trang 3D có bóng giấy*, *Trượt ngang*, *Cuộn dọc*), tự động mở 2 trang song song có rãnh gáy sách khi xoay ngang màn hình rộng (`>= 768dp`), giữ nguyên đoạn văn đang đọc khi đổi cỡ chữ.
- **Bảng `Aa` & Chuẩn tiếng Việt:** 5 chủ đề nền (*Sáng, Giấy ấm, Sepia, Tĩnh lặng, Tối*), font chữ an toàn dấu tiếng Việt, giãn dòng `1.35–2.0`, căn đều / căn trái.
- **Đọc sâu:** Mục lục nhiều cấp, số chú thích gọn + popup chú thích nền đặc không tiêu đề thừa, tô sáng 5 màu Apple Books, ghi chú cá nhân, đánh dấu trang, thẻ trích dẫn, tìm kiếm & tham chiếu chéo thư viện + Wikipedia.

### 2. Trải nghiệm Nghe sách chuẩn LaziBook
- **Tô sáng câu & từ theo thời gian thực**, tự động lật trang theo giọng đọc, nhấn đúp đoạn bất kỳ để **Nghe từ đây**.
- **Giọng đọc tiếng Việt đa nguồn:** Hỗ trợ 4 giọng miền Nam Sài Gòn qua server **VieNeu-TTS** cục bộ (*Minh Triết, Thái Sơn, Mỹ Duyên, Thục Đoan*) và tự động chuyển mượt sang 4 giọng offline trên máy khi ngoại tuyến.
- **Giọng riêng cho lời thoại (`“...”`)**: Tự nhận diện lời thoại trong ngoặc kép để đọc bằng giọng thứ hai.
- **Trình trộn âm thanh nền thư giãn (100% offline):** Mưa nhẹ, Suối chảy, Lửa trại, Đêm tĩnh lặng, Nhạc thiền dịu với thanh âm lượng độc lập + chuông chuyển chương.
- **Tốc độ `0.5x – 2.0x` lưu riêng từng cuốn**, hẹn giờ tắt ngủ (`5–60 phút` hoặc *Hết chương này*) và **Mini-Player** nổi xuyên suốt 4 tab.

### 3. Cộng đồng Hội Thánh & Tư liệu / Video
- **4 tab chính:** Thư viện • Đọc sách • Cộng đồng (*Nhóm nhỏ có vai trò tùy biến, Cầu thay, Thảo luận, Đố Kinh Thánh*) • Tư liệu / Video.
- **Offline-first & Sao lưu cá nhân:** Lưu cục bộ toàn bộ dữ liệu, đồng bộ đa thiết bị và xuất/nhập bản sao lưu JSON.

## Chạy nhanh trên máy

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Để bật server giọng miền Nam **VieNeu-TTS** cục bộ:
```bash
cd vieneu_tts_server
pip install fastapi uvicorn pydantic
uvicorn server:app --host 0.0.0.0 --port 8123
```
