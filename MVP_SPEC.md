# MVP_SPEC.md — Đặc tả sản phẩm tối thiểu (MVP) cho ứng dụng Đọc sách Hội Thánh

## 1. Mục tiêu sản phẩm
Xây dựng ứng dụng đọc sách cho Hội Thánh chạy trên **Android** và **iOS** bằng **Flutter**, điều khiển qua **Antigravity**, theo định hướng:
- **Đơn giản, tinh tế, tĩnh tại, đi trước thời đại:** Dễ thao tác cho cả người lớn tuổi lẫn người trẻ, không quảng cáo, không hiệu ứng rối mắt.
- **Chuẩn mực hiển thị & Trải nghiệm như Apple Books:**
  - Hình ảnh hiển thị trực tiếp không nằm trong lớp/khung bọc nào, không hiện tên file ảnh, chuẩn định dạng PNG và có nền đồng nhất với nền giao diện hiện tại (**Sáng / Tối / Sepia**).
  - Lật trang mượt mà y hệt Apple Books (hỗ trợ 2 trang liên tiếp khi xoay ngang màn hình lớn/iPad).
  - Mục lục thể hiện đầy đủ nhiều cấp theo đúng file gốc.
  - Thẻ `<p>` căn đều hai bên và thụt đầu dòng đúng như file gốc.
  - Phần **Tham khảo chọn lọc** thể hiện theo chuẩn học thuật (tên tác phẩm/ấn phẩm in nghiêng, thông tin xuất bản rõ ràng, thụt đầu dòng học thuật đồng nhất).
- **Offline-first, Đồng bộ đa thiết bị & Gắn kết Hội Thánh:** Chạy mượt khi không có internet và tự đồng bộ dữ liệu giữa các thiết bị khi có mạng; hỗ trợ nhập/xóa sách tự thêm (nút nhập sách ở phía trên bên phải màn hình), nghe tiếng Việt **Nam và Nữ miền Nam (Sài Gòn)** độc lập không lệ thuộc thiết bị (bôi đen chữ chạy theo giọng đọc, chọn nghe từ vị trí bất kỳ, chạy ngầm và điều khiển trên màn hình khóa), highlight khi bôi đen, tạo thẻ trích dẫn từ vùng bôi đen, tham chiếu chéo trong thư viện, liên kết Wikipedia (nếu có) & liên kết internet, **Nhóm nhỏ** (tạo, chỉnh sửa, xóa nhóm + tùy biến/chỉ định vai trò theo từng Hội Thánh), **Cầu thay**, **Thảo luận**, **Đố Kinh Thánh** và **Cổng Video**.

---

## 2. Phạm vi tính năng cốt lõi (MVP)

### A. Thư viện, Nút nhập sách góc trên phải & Trình đọc sách (Ưu tiên cao nhất)
1. **Thư viện sách, Nút nhập sách phía trên bên phải & Xóa sách nhập vào:**
   - Nút nhập sách (`.epub`, `.pdf`, `.txt`, `.md`, `.docx`) đặt ở **phía trên bên phải màn hình**.
   - Hiển thị trọn vẹn trang bìa (`BoxFit.contain`), nhãn **"Đang đọc"**, xóa sách tự thêm có xác nhận an toàn, tìm kiếm nhanh.
2. **Hình ảnh, Lật trang, Mục lục nhiều cấp, Thẻ `<p>` & Tham khảo chọn lọc:**
   - **Hình ảnh:** Render trực tiếp không nằm trong lớp/khung/viền nào; không hiện tên file ảnh; xuất/xử lý theo chuẩn PNG; nền đồng nhất với nền giao diện (**Sáng / Tối / Sepia**).
   - **Lật trang kiểu Apple Books:** Chuyển trang mượt mà y hệt Apple Books, phản hồi tức thì, lưu đúng vị trí và hỗ trợ 2 trang liên tiếp khi mở ngang màn hình rộng/iPad.
   - **Mục lục nhiều cấp:** Giữ nguyên cây mục lục nhiều cấp (Phần → Chương → Mục con...) theo đúng file gốc và điều hướng chính xác tới từng mục.
   - **Thẻ `<p>` chuẩn file gốc:** Căn đều hai bên và thụt đầu dòng theo đúng file gốc (giữ nguyên định dạng in đậm, in nghiêng, căn giữa theo thiết kế gốc và bỏ phần dư phía trên đường kẻ ngang).
   - **Tham khảo chọn lọc chuẩn học thuật:** Trình bày đúng phong cách học thuật (tên sách/tạp chí/công trình in nghiêng, định dạng thông tin xuất bản nhất quán, thụt đầu dòng chuẩn học thuật).
   - **Chú thích & Popup chú thích:** Số chú thích `1, 2, 3` nhô nhẹ sát chữ trước đó, không ngoặc vuông `[...]`, không gạch chân, đúng 1 khoảng trắng sau số chú thích; chạm vào mở popup gọn trong vùng đọc chính với nền trong suốt mờ dịu, giữ chữ in nghiêng trong nội dung, bỏ chữ "Chú thích" ở tiêu đề trên.
3. **Hỗ trợ đọc sâu:** Highlight khi bôi đen, tạo thẻ trích dẫn từ cụm từ/câu bôi đen, ghi chú cá nhân, bookmark, tìm kiếm từ khóa, tham chiếu chéo trong thư viện và liên kết Wikipedia (nếu có).

### B. Nghe tiếng Việt Độc Lập Thiết Bị (Nam/Nữ Miền Nam) & Liên kết Internet
- Chọn **Giọng Nam miền Nam (Sài Gòn)** và **Giọng Nữ miền Nam (Sài Gòn)** độc lập không lệ thuộc thiết bị, bôi đen chữ chạy theo giọng đọc, chọn nghe từ vị trí bất kỳ, tốc độ `0.8x–1.5x`, chạy ngầm và điều khiển trên màn hình khóa.
- Mở liên kết internet trong trình xem tích hợp kèm nút *"Quay lại trang sách"*.

### C. Cộng đồng Hội Thánh & Cổng Video
- **Nhóm nhỏ:** Tạo, sửa, xóa nhóm + tùy biến/gán vai trò theo Hội Thánh.
- **Cầu thay, Thảo luận, Đố Kinh Thánh & Cổng Video (nhận URL video).**

---

## 3. Cấu trúc màn hình & Điều hướng
- **4 Tab chính:** **Thư viện** • **Đọc sách** • **Cộng đồng** (*Nhóm nhỏ, Cầu thay, Thảo luận, Đố Kinh Thánh*) • **Tư liệu / Video** (+ màn hình phụ *Cá nhân, Cài đặt & Đồng bộ*).

---

## 4. Chế độ Offline-first, Đồng bộ đa thiết bị & Nguyên tắc triển khai
- Lưu cục bộ trước để chạy offline, tự đồng bộ đa thiết bị khi có mạng.
- Sửa triệt để đúng đặc tả, giải thích ngắn gọn bằng tiếng Việt dễ hiểu và hướng dẫn cách kiểm tra trên máy.

---

## 5. Các mục mở rộng sau khi bản MVP ổn định
1. Cập nhật nội dung sách mà vẫn giữ tiến độ đọc, đánh dấu trang, tô sáng và ghi chú cũ.
2. Phân loại phạm vi tài liệu (mở chung vs. nội bộ Hội Thánh/nhóm nhỏ).
3. Thông báo tiết chế, có thể bật/tắt từng loại.
4. Quản lý dung lượng lưu trữ cục bộ và gỡ bớt tệp offline không cần nữa.