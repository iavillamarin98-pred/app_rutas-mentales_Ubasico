# Receta para construir el contenedor del backend.
FROM python:3.13-slim

WORKDIR /codigo

# Primero las librerías: si solo cambias código, Docker no las vuelve a descargar.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app ./app

# El backend no necesita permisos de administrador dentro del contenedor.
RUN useradd --create-home aristoteles
USER aristoteles

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
