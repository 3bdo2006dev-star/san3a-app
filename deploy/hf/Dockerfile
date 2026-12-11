# Combined San3a Backend + Python AI Microservice for Hugging Face Spaces (Docker, 24/7 free, no credit card)
# Required Secrets in HF Space Settings: DATABASE_URL (from Neon.tech), JWT_ACCESS_SECRET, JWT_REFRESH_SECRET, OTP_HMAC_SECRET
# Optional Secrets for Gmail Email OTP: SMTP_USER, SMTP_PASS
FROM node:22-bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    python3 python3-pip python3-venv \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY . .

# 1. Python AI Service venv
RUN python3 -m venv /app/ai_venv \
    && /app/ai_venv/bin/pip install --no-cache-dir -r /app/ai_service/requirements.txt

# 2. Node.js Express Backend build
WORKDIR /app/backend
RUN npm install && npm run build

ENV NODE_ENV=production
ENV PORT=7860
ENV AUTO_MIGRATE_DB=true
ENV USE_IN_MEMORY_REDIS=true
ENV CORS_ORIGIN=*
ENV AI_SERVICE_URL=http://127.0.0.1:8001
ENV AI_INTERNAL_API_KEY=san3a_prod_internal_ai_key
ENV SMTP_HOST=smtp.gmail.com
ENV SMTP_PORT=465

EXPOSE 7860

WORKDIR /app
CMD ["/bin/sh", "-c", "/app/ai_venv/bin/uvicorn ai_service.main:app --host 127.0.0.1 --port 8001 & exec node /app/backend/dist/server.js"]
