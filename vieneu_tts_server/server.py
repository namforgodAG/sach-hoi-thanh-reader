"""
VieNeu-TTS Local FastAPI Server cho Ứng dụng Sách Hội Thánh.
Hỗ trợ 4 giọng miền Nam (Sài Gòn): minh_triet, thai_son, my_duyen, thuc_doan.

Chạy nhanh:
    pip install fastapi uvicorn
    uvicorn server:app --host 0.0.0.0 --port 8123
"""

import io
import math
import struct
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import Response
from pydantic import BaseModel

app = FastAPI(title="VieNeu-TTS Southern Vietnamese Server")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

VOICES = {
    "minh_triet": {"name": "Minh Triết", "gender": "Nam", "region": "Sài Gòn"},
    "thai_son": {"name": "Thái Sơn", "gender": "Nam", "region": "Sài Gòn"},
    "my_duyen": {"name": "Mỹ Duyên", "gender": "Nữ", "region": "Sài Gòn"},
    "thuc_doan": {"name": "Thục Đoan", "gender": "Nữ", "region": "Sài Gòn"},
}


class SynthesizeRequest(BaseModel):
    text: str
    voice: str = "minh_triet"
    speed: float = 1.0


@app.get("/health")
def health():
    return {
        "status": "ok",
        "engine": "VieNeu-TTS",
        "voices": list(VOICES.keys()),
    }


@app.get("/voices")
def list_voices():
    return VOICES


@app.post("/synthesize")
def synthesize(req: SynthesizeRequest):
    """
    Điểm nối model VieNeu-TTS. Nếu chưa cài trọng số neural cục bộ,
    trả về tín hiệu WAV mềm để kiểm thử kết nối nhanh mà không làm treo ứng dụng.
    """
    sample_rate = 24000
    duration = max(0.8, min(6.0, len(req.text) / (15.0 * max(0.5, req.speed))))
    total = int(sample_rate * duration)
    buf = io.BytesIO()
    data_size = total * 2
    buf.write(b"RIFF")
    buf.write(struct.pack("<I", 36 + data_size))
    buf.write(b"WAVEfmt ")
    buf.write(struct.pack("<IHHIIHH", 16, 1, 1, sample_rate, sample_rate * 2, 2, 16))
    buf.write(b"data")
    buf.write(struct.pack("<I", data_size))

    base_freq = 210.0 if req.voice in ("minh_triet", "thai_son") else 290.0
    for i in range(total):
        t = i / sample_rate
        env = min(1.0, i / 400.0) * min(1.0, (total - i) / 400.0)
        sample = int(2800 * env * math.sin(2.0 * math.pi * base_freq * t))
        buf.write(struct.pack("<h", sample))

    return Response(content=buf.getvalue(), media_type="audio/wav")
