# VieNeu-TTS Local Server (4 giọng miền Nam Sài Gòn)

Server FastAPI phục vụ 4 giọng miền Nam cho ứng dụng **Sách Hội Thánh**:
- `minh_triet` (Nam – trầm ấm)
- `thai_son` (Nam – mạch lạc)
- `my_duyen` (Nữ – sâu lắng)
- `thuc_doan` (Nữ – trong trẻo)

## Cách chạy trên máy tính
```bash
pip install fastapi uvicorn pydantic
uvicorn server:app --host 0.0.0.0 --port 8123
```

Sau khi chạy, mở mục **Cài đặt → Giọng đọc VieNeu-TTS** trong ứng dụng, nhập địa chỉ `http://127.0.0.1:8123` (hoặc IP LAN của máy tính nếu mở trên điện thoại) rồi bấm **Kiểm tra**.
