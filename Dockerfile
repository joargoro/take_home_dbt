FROM python:3.11-slim

WORKDIR /app

# dbt core + adapter para Postgres
RUN pip install --no-cache-dir dbt-postgres==1.8.2

COPY . /app
