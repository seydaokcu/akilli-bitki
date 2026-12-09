# Akıllı Bitki yapay zekâ sunucusu (bitki tanıma, hastalık tespiti, Çiko sohbeti) için Cloud Run imajı.
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    YOLO_CONFIG_DIR=/tmp/Ultralytics

WORKDIR /app

# Önce CPU'ya özel torch (GPU sürümü imajı gereksiz büyütür), sonra diğer paketler.
RUN pip install torch==2.13.0 torchvision==0.28.0 --index-url https://download.pytorch.org/whl/cpu
COPY requirements-cloud.txt .
# ultralytics opencv-python'ı da çekiyor; sunucuda ekran kütüphanesi (libGL) yok. İkisi aynı cv2 klasörünü
# paylaştığı için opencv-python kaldırılınca headless de bozulur: ikisini kaldırıp headless'i yeniden kur.
RUN pip install -r requirements-cloud.txt \
    && pip uninstall -y opencv-python opencv-python-headless \
    && pip install opencv-python-headless==4.13.0.92

COPY main.py predict.py disease_predict.py filiz_chat.py ./
COPY model/tanima_best.pt model/hastalik_best.pt model/class_names.json ./model/

# Cloud Run istek gönderilen portu PORT ortam değişkeniyle verir (varsayılan 8080).
CMD exec uvicorn main:app --host 0.0.0.0 --port ${PORT:-8080}
