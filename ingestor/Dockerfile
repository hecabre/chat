FROM python:3.11-slim

# Instalamos dependencias del sistema para psycopg2 y compilación
RUN apt-get update && apt-get install -y \
    build-essential \
    libpq-dev \
    gcc \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copiamos primero solo los requerimientos para aprovechar la caché de Docker
COPY requirements.txt .

# Actualizamos pip e instalamos las librerías
RUN pip install --no-cache-dir --upgrade pip && \
    pip install --no-cache-dir -r requirements.txt


COPY . .

CMD ["python", "main.py"]
