# syntax=docker/dockerfile:1
FROM python:3.13-slim

ENV PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1
WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt && mkdir -m 755 /app/swagger

ADD --checksum=sha256:62df541529080464a7660adc793eab7128c6193ce3be24ddc1e0e0a4a63edc2f \
    --chmod=644 https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.33.0/swagger-ui-bundle.js /app/swagger/swagger-ui-bundle.js
ADD --checksum=sha256:1ac324f7dcd27e4b9386b4bd6421271ec147e922a22c05ba24b11515e9aa6321 \
    --chmod=644 https://cdn.jsdelivr.net/npm/swagger-ui-dist@5.33.0/swagger-ui.css /app/swagger/swagger-ui.css
COPY app.py .

USER 10001:10001
CMD ["uvicorn", "app:app", "--host", "0.0.0.0", "--port", "8000"]
