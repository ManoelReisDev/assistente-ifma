FROM python:3.10-slim AS builder

COPY --from=ghcr.io/astral-sh/uv:0.12.11 /uv /uvx /bin/

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PROJECT_ENVIRONMENT=/opt/venv

WORKDIR /build

COPY pyproject.toml uv.lock uv.toml ./
RUN uv sync --locked --no-dev --extra web --no-install-project

COPY README.md ./
COPY src/ ./src/
RUN uv sync --locked --no-dev --extra web --no-editable

FROM python:3.10-slim AS runtime

RUN apt-get update \
    && apt-get install -y --no-install-recommends libgomp1 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system --gid 1000 app \
    && useradd --uid 1000 --gid app --create-home --home-dir /home/app app \
    && install -d -o app -g app \
        /app/data/documents \
        /app/data/index \
        /app/data/web \
        /app/evaluation

COPY --from=builder --chown=app:app /opt/venv /opt/venv

ENV PATH="/opt/venv/bin:${PATH}" \
    HOME=/home/app \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PORT=8000

WORKDIR /app
USER app

EXPOSE 8000

CMD ["sh", "-c", ": \"${NVIDIA_API_KEY:?Configure NVIDIA_API_KEY in .env}\"; exec uvicorn academic_assistant.web:app --host 0.0.0.0 --port \"${PORT:-8000}\" --no-access-log --proxy-headers --forwarded-allow-ips=172.30.0.2"]
