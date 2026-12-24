# Contenedor pequeño solo para las pruebas de modelos (no es parte de la app).
FROM python:3.13-slim
WORKDIR /pruebas
RUN pip install --no-cache-dir httpx==0.29.0 sympy
ENTRYPOINT ["python", "-u", "comparar_modelos.py"]
