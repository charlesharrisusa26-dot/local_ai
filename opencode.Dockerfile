ARG OPENCODE_VERSION=${OPENCODE_VERSION:?}
ARG OPENCODE_BASE_IMAGE=${OPENCODE_BASE_IMAGE:?}

FROM ${OPENCODE_BASE_IMAGE} AS opencode

ARG OPENCODE_VERSION
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        curl \
        ca-certificates \
        git \
        tar \
        bash \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd -g 1000 opencode \
    && useradd -m -u 1000 -g 1000 -s /bin/bash opencode

USER 1000:1000

RUN mkdir -p /home/opencode/.opencode/bin \
    && mkdir -p /home/opencode/.local/share/opencode \
    && mkdir -p /home/opencode/.config/opencode \
    && mkdir -p /home/opencode/.local/state \
    && curl -L -o /home/opencode/opencode-linux-x64.tar.gz https://github.com/anomalyco/opencode/releases/download/v${OPENCODE_VERSION}/opencode-linux-x64.tar.gz \
    && tar -xvzf /home/opencode/opencode-linux-x64.tar.gz -C /home/opencode \
    && rm /home/opencode/opencode-linux-x64.tar.gz \
    && install -m 755 /home/opencode/opencode /home/opencode/.opencode/bin/opencode \
    && rm /home/opencode/opencode



ENV HOME=/home/opencode \
    PATH="/home/opencode/.opencode/bin:${PATH}" \
    OPENCODE_DISABLE_FREE_MODELS=1

WORKDIR /workspace

EXPOSE 4096

ENTRYPOINT ["opencode", "serve", "--hostname", "127.0.0.1", "--port", "4096"]
