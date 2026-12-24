FROM python:3.13-slim
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*
WORKDIR /srv
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt && pip uninstall -y pip
COPY app ./app
RUN useradd --system appuser && mkdir /data && chown appuser /data
USER appuser
ARG APP_VERSION=dev
ENV APP_VERSION=$APP_VERSION DB_PATH=/data/expenses.db
EXPOSE 8000
CMD ["gunicorn", "--no-control-socket", "--bind", "0.0.0.0:8000", "app.main:create_app()"]
