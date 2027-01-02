# The API. It is built from the project folder, because it also needs the model and the demo messages.
FROM python:3.12-slim
WORKDIR /app
ENV PYTHONPATH=/app/backend PYTHONUNBUFFERED=1 PYTHONDONTWRITEBYTECODE=1

# The packages come first. They rarely change, so Docker can reuse this step after a change in the code.
COPY backend/pyproject.toml backend/
RUN python -c "import tomllib; print(*tomllib.load(open('backend/pyproject.toml', 'rb'))['project']['dependencies'], sep='\n')" > /tmp/packages.txt \
    && pip install --no-cache-dir --root-user-action=ignore -r /tmp/packages.txt

COPY backend/alembic.ini backend/
COPY backend/alembic backend/alembic
COPY backend/messagesafe backend/messagesafe
COPY artifacts artifacts
COPY data/processed data/processed
COPY data/samples data/samples

RUN useradd --system app
USER app
EXPOSE 8000
CMD ["sh", "-c", "python -m messagesafe.api.seed && exec python -m uvicorn messagesafe.api.main:app --host 0.0.0.0 --port 8000"]
