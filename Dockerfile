FROM python:3.14-trixie
FROM ghcr.io/astral-sh/uv:debian

COPY apps/ /app/apps
COPY prompts/ /app/prompts
COPY src/ /app/src
COPY pyproject.toml /app/

WORKDIR /app

RUN uv sync

ENTRYPOINT ["uv", "run", "marimo", "run", "apps/gui/demo.py", "--host", "0.0.0.0"]