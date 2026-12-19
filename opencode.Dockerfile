FROM python:3.15-slim AS opencode

COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        curl \
        ca-certificates \
        git \
        bash \
    && rm -rf /var/lib/apt/lists/* \
    && curl -fsSL https://opencode.ai/install | bash

ENV PATH="/root/.opencode/bin:${PATH}" \
    OPENCODE_DISABLE_FREE_MODELS=1 \
    OPENCODE_PASSWORD=password

WORKDIR /workspace

EXPOSE 4096

ENTRYPOINT ["opencode", "serve"]
