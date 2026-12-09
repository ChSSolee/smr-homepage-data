# Cloud Run Job 이미지: main.py <job_name> [start_date] [end_date]
FROM python:3.14-slim

ENV PYTHONUNBUFFERED=1 TZ=Asia/Seoul
WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

ENTRYPOINT ["python", "main.py"]
