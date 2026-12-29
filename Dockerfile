# syntax=docker/dockerfile:1

FROM python:3.13.18-slim-trixie

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Create non-root user and group
RUN set -ex; \
    groupadd -r kafka_mgmt --gid 1000; \
    useradd -r -m -g kafka_mgmt --uid 1000 kafka_mgmt

# Install minimal OS deps
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Install uv
COPY --from=ghcr.io/astral-sh/uv:0.14.0@sha256:63f073253f2826c7776cfd6072c08003422c4ada0ed87c7edc734ad2358f2c7f /uv /uvx /usr/local/bin/
# Install into the image's Python instead of a .venv
ENV UV_PROJECT_ENVIRONMENT=/usr/local

# Install Python dependencies from uv.lock
COPY pyproject.toml uv.lock ./
RUN uv sync --locked --no-dev --no-install-project

# Copy application source (owned by non-root user)
COPY --chown=kafka_mgmt:kafka_mgmt sentry_kafka_management/ sentry_kafka_management/

# Install the package
RUN uv sync --locked --no-dev --no-editable

# Ensure workspace ownership
RUN chown -R kafka_mgmt:kafka_mgmt /app

# Switch to non-root user
USER kafka_mgmt

# Default entrypoint is the unified CLI router
ENTRYPOINT ["python", "-m", "sentry_kafka_management.cli"]
CMD ["--help"]
