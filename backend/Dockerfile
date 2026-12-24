# Receta para construir el contenedor del backend. Tiene tres etapas:
#   base        lo que comparten las otras dos
#   pruebas     agrega pytest; solo se usa con "docker compose run --rm pruebas-backend"
#   produccion  el backend normal
FROM python:3.13-slim AS base

WORKDIR /codigo

# Primero las librerías: si solo cambias código, Docker no las vuelve a descargar.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# El backend no necesita permisos de administrador dentro del contenedor.
RUN useradd --create-home aristoteles


FROM base AS pruebas
COPY requirements-pruebas.txt .
RUN pip install --no-cache-dir -r requirements-pruebas.txt
COPY app ./app
COPY tests ./tests
USER aristoteles
CMD ["python", "-m", "pytest", "-p", "no:cacheprovider", "tests"]


FROM base AS produccion
COPY app ./app
USER aristoteles
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
