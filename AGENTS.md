# AGENTS.md — Quy tắc làm việc cho dự án Ứng dụng Đọc sách Hội Thánh (Flutter)

Tài liệu này là quy tắc xuyên suốt cho mọi tác vụ phát triển trên dự án Flutter đa nền tảng (**Android & iOS**). Trước khi thêm tính năng hoặc chỉnh sửa lớn, luôn đối chiếu với [MVP_SPEC.md](./MVP_SPEC.md).

---

## 1. Phong cách thiết kế & Trải nghiệm người dùng
- **Tối giản, trang nhã, tĩnh tại, đi trước thời đại:** Giao diện sạch sẽ, nhiều khoảng trắng hợp lý, không quảng cáo, không hiệu ứng chói hoặc chuyển động rối mắt.
- **Dễ dùng cho nhiều lứa tuổi của Hội Thánh:**
  - Nút bấm rõ ràng, vùng chạm đủ rộng (ưu tiên tối thiểu `48x48dp`) để người lớn tuổi dễ thao tác.
  - Nhãn nút ngắn gọn, dùng tiếng Việt tự nhiên, gần gũi; tránh thuật ngữ kỹ thuật khó hiểu.
  - Điều hướng giữ gọn trong **4 tab chính** (`Thư viện`, `Đọc sách`, `Cộng đồng`, `Tư liệu / Video`) cùng các ngăn/màn hình phụ theo [MVP_SPEC.md](./MVP_SPEC.md).
- **Hiển thị trọn vẹn trang bìa sách trong Thư viện (`BoxFit.contain`):**
  - Trích xuất/hiển thị ảnh bìa gốc thực tế của sách mẫu và file nhập vào (ví dụ `.epub`), giữ nguyên tỉ lệ gốc, tuyệt đối **không cắt xén mất chữ hoặc minh họa** trên bìa.
  - Đặt ảnh bìa trong khung nền đệm dịu mắt, bo góc nhẹ, đồng bộ cả 3 chế độ **Sáng / Sepia / Tối**.
  - Thông tin tên sách, tác giả, mô tả ngắn, % tiến độ đọc đặt tách biệt rõ ràng bên cạnh/bên dưới; **không chèn chữ đè lên trang bìa**.
  - Cho phép **xóa / gỡ bỏ sách người dùng tự thêm vào** (có xác nhận an toàn, dọn dẹp tệp cục bộ và bảo vệ sách mẫu hệ thống).
- **Ưu tiên trải nghiệm đọc mượt:**
  - Tối ưu tốc độ mở sách, lật/cuộn trang mượt mà trên cả máy cấu hình trung bình.
  - Tự động lưu và khôi phục chính xác cả chương/mục lẫn vị trí cuộn/đoạn đọc của từng cuốn sách.

---

## 2. Chuẩn hiển thị tiếng Việt, Giữ bố cục gốc & Đọc sâu
- **Hỗ trợ đầy đủ dấu tiếng Việt:**
  - Chọn font chữ hiển thị rõ, cân đối dấu thanh/dấu mũ (tránh font bị cắt dấu, lệch dấu hoặc lỗi ký tự trên Android & iOS).
  - Giữ giãn dòng thoáng mặc định trong khoảng **`1.48` – `1.55`** (cho phép người đọc tự tăng/giảm cỡ chữ và giãn dòng).
  - Hỗ trợ chuyển nhanh giữa **Căn trái** và **Căn đều**, lưu theo cài đặt người dùng.
  - Hạn chế chiều rộng dòng quá dài trên màn hình lớn để mắt đọc thoải mái.
- **3 chế độ nền an toàn: Sáng / Tối / Sepia:**
  - Quản lý toàn bộ màu sắc qua bảng màu/theme tập trung; **không viết cứng màu đen/trắng** trực tiếp trong widget nội dung.
  - Đảm bảo độ tương phản dễ chịu ở cả 3 chế độ — đặc biệt trong **Chế độ Tối**, tuyệt đối tránh chữ chìm vào nền hoặc trắng lóa gắt gây mỏi mắt.
  - Mọi thành phần như viền hộp, khung đệm bìa sách, nền trích dẫn, chú thích, biểu tượng, thanh công cụ đều phải đổi màu đồng bộ theo Sáng / Tối / Sepia.
- **Giữ đúng thiết kế gốc & phân biệt rõ các khối văn bản:**
  - **Đoạn văn thường:** Canh lề theo lựa chọn **Căn trái / Căn đều**, khoảng cách đoạn vừa phải.
  - **Trích dẫn (`blockquote`):** Thụt lề, đường kẻ dọc mảnh bên trái, nền dịu tách bạch.
  - **Khung Kinh Thánh (`scripture-box`):** Đóng khung trang nhã tương thích đủ 3 chế độ màu, hiển thị rõ địa chỉ câu Kinh Thánh.
  - **Thơ / ngắt dòng, bảng và hình ảnh:** Tôn trọng bố cục gốc của tài liệu.
  - **Chú thích cuối chương / cuối sách & Popup Footnote:** Lập bảng tra `footnoteMap` khi phân tích sách (kể cả chú thích cuối sách); bắt chạm mọi ký hiệu `<a href="#...">`, `sup`, số mũ `¹²³` và `[1]`, `[2]`. Popup dùng **thẻ nổi nền đặc 100%** theo **Sáng / Tối / Sepia** (tuyệt đối không trong suốt), **bỏ hẳn chữ "Chú thích"/"Ghi chú" ở tiêu đề trên**, chỉ hiện thẳng nội dung và đóng bằng chạm ra ngoài hoặc nút `X`.
- **Chế độ Cuộn dọc & Lật trang (2 trang song song trên iPad ngang):**
  - Cho phép chuyển rõ ràng giữa **Cuộn dọc** và **Lật trang** trong bảng `Aa`.
  - Ở chế độ **Lật trang**, phân trang vừa khít khung đọc (không cắt nửa dòng/khối), hỗ trợ vuốt ngang hoặc chạm mép trái/phải.
  - Trên iPad/màn hình rộng xoay ngang (`width > height` và `width >= 768`), tự động hiển thị **2 trang song song** có rãnh gáy sách tinh tế ở giữa; khi xoay màn hình, đổi cỡ chữ hoặc giãn dòng thì tự phân trang lại nhưng giữ nguyên đúng đoạn văn đang đọc.
- **Mục lục đa cấp:** Hỗ trợ cấu trúc **Phần → Chương → Mục con**, nhảy thẳng đến đúng vị trí đọc.
- **Hỗ trợ đọc sâu:** Tô sáng đoạn hay, ghi chú cá nhân, đánh dấu trang (Bookmark), tìm kiếm trong sách & toàn thư viện, tạo thẻ trích dẫn sạch để chia sẻ vào nhóm/thảo luận.

---

## 3. Kiến trúc mã nguồn (Offline-first & Sẵn sàng nối Backend)
Tách rõ 3 lớp để dễ triển khai từng giai đoạn và dễ thay thế dữ liệu cục bộ bằng backend đám mây (như **Supabase** hoặc **Firebase**) về sau:

```text
lib/
├── core/         # Theme (Sáng/Tối/Sepia), typography tiếng Việt, hằng số, tiện ích chung
├── models/       # Lớp dữ liệu/mô hình (Book, Chapter, ContentBlock, SmallGroup, PrayerRequest, BibleQuiz, ...)
├── services/     # Lớp dịch vụ (lưu tiến độ offline, nhập đa định dạng, TTS Nam/Nữ miền Nam & chạy ngầm, tham chiếu chéo, kiểm tra mạng, repository/API)
└── ui/           # Lớp giao diện (các màn hình theo tính năng, widget dùng chung, điều hướng 4 tab)
```

### Nguyên tắc kiến trúc
- **Offline-first & Đồng bộ đa thiết bị:**
  - Mọi sách cục bộ/đã nhập, tiến độ đọc, cài đặt giao diện (Sáng/Tối/Sepia, cỡ chữ, giãn dòng, căn lề), ghi chú/tô sáng/bookmark, tham chiếu chéo nội bộ, dữ liệu nhóm/cầu thay/thảo luận và nghe đọc đều lưu cục bộ trước để chạy **100% khi không có Internet**.
  - Khi có mạng trở lại, lớp đồng bộ (`SyncService`) tự động đẩy/kéo thay đổi giữa các thiết bị (không làm mất dữ liệu mới tạo/chỉnh sửa), hiển thị trạng thái đồng bộ rõ ràng và có nút **Đồng bộ ngay** thủ công.
  - Không bắt đăng nhập hay chặn màn hình đọc khi mất mạng; các phần cần mạng (liên kết web, video trực tuyến, đồng bộ đám mây) báo nhẹ nhàng khi đang ngoại tuyến.
- **Lớp giao diện (`ui/`):** Chỉ lo hiển thị và nhận thao tác người dùng; không chứa logic gọi API, giải nén file hay xử lý lưu trữ dữ liệu trực tiếp.
- **Lớp dữ liệu/mô hình (`models/`):** Định nghĩa cấu trúc dữ liệu rõ ràng, sẵn sàng chuyển đổi JSON/Map khi nối Supabase hoặc Firebase và khi xuất/nhập sao lưu cá nhân.
- **Lớp dịch vụ (`services/`):** Đóng gói logic nghiệp vụ và truy cập dữ liệu qua interface/contract rõ ràng.
- **Nhập file đa định dạng:** Hỗ trợ `.epub`, `.pdf`, `.txt`, `.md`, `.docx`, sao lưu cục bộ trong thư mục riêng của ứng dụng để đọc offline bền vững; báo lỗi tiếng Việt rõ nếu file hỏng hoặc PDF scan không có lớp chữ.
- **Nghe tiếng Việt VieNeu-TTS miền Nam (Sài Gòn):**
  - Đã dọn sạch toàn bộ mô hình `.onnx` cũ; dùng server cục bộ **VieNeu-TTS** (`vieneu_tts_server/`) qua FastAPI với **4 giọng miền Nam**: **Minh Triết**, **Thái Sơn**, **Mỹ Duyên**, **Thục Đoan**.
  - Cho phép cấu hình địa chỉ server (`localhost` / IP LAN máy tính) trong Cài đặt, có nút **Nghe thử** và **Kiểm tra** kết nối; báo rõ nếu server chưa bật (không treo app).
  - **Bôi đen chữ chạy theo giọng đọc** theo thời gian thực khi màn hình mở và cho phép **chọn đọc ở bất kỳ vị trí nào** (chạm chọn từ/đoạn hoặc nút *"Nghe từ đây"*).
  - Hỗ trợ tốc độ `0.8x – 1.5x` và hướng tới **chạy ngầm & điều khiển trên màn hình khóa** trên Android & iOS (Phát/Tạm dừng, Tới/Lùi đoạn).
- **Cộng đồng mở rộng (4 mục):** **Nhóm nhỏ** (tạo, chỉnh sửa, xóa nhóm có xác nhận + tùy biến/chỉ định vai trò linh hoạt theo từng Hội Thánh), **Cầu thay**, **Thảo luận** và **Đố Kinh Thánh**.
- **Cá nhân, Cài đặt & Đồng bộ:** Thông tin người dùng, trạng thái đồng bộ đa thiết bị (**Đồng bộ ngay** / đang chờ mạng / đã đồng bộ), vai trò nhóm, trạng thái giọng đọc ONNX Nam/Nữ miền Nam, xuất/nhập sao lưu dữ liệu cá nhân (ghi chú, tô sáng, bookmark, cầu thay).
- **Không làm phức tạp hóa sớm:** Chia chặng triển khai rõ ràng, kiểm thử kỹ từng giai đoạn trước khi sang giai đoạn kế tiếp; chưa tự dựng hạ tầng lưu trữ video riêng ở bản MVP.

---

## 4. Quy tắc kiểm tra chất lượng & tương thích
- Code phải chạy sạch trên cả **Android** và **iOS** (tôn trọng `SafeArea`, kích thước màn hình khác nhau và cử chỉ quay lại hệ thống).
- Ưu tiên giữ code gọn gàng, chia nhỏ widget hợp lý, đặt tên file/hàm rõ nghĩa.
- Trước khi báo hoàn thành một bước có viết/sửa code, chạy kiểm tra tĩnh (`flutter analyze`) và kiểm thử liên quan (`flutter test`).

---

## 5. Cách làm việc & Giao tiếp với người dùng
- Mỗi khi hoàn thành một bước, **giải thích ngắn gọn bằng tiếng Việt dễ hiểu cho người không biết lập trình** (tránh lạm dụng thuật ngữ kỹ thuật; nếu buộc phải nhắc tên file hay khái niệm kỹ thuật thì kèm giải thích ngắn).
- Luôn nêu rõ 2 phần sau khi kết thúc mỗi bước:
  1. **Những gì đã làm:** Tóm tắt rõ thay đổi nào vừa được thực hiện và mang lại ích lợi gì cho ứng dụng.
  2. **Cách chạy kiểm thử:** Hướng dẫn từng bước cụ thể, dễ làm theo để người dùng tự mở ứng dụng, bấm thử hoặc chạy lệnh kiểm tra xem tính năng hoạt động đúng chưa.
- Nếu gặp yêu cầu chưa rõ hoặc có nhiều phương án ảnh hưởng đến trải nghiệm đọc/cấu trúc dữ liệu, chủ động hỏi lại ngắn gọn trước khi triển khai.
