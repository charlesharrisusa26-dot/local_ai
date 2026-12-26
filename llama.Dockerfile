ARG LLAMA_BASE_IMAGE=${LLAMA_BASE_IMAGE:?}

FROM ${LLAMA_BASE_IMAGE} AS build

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        cmake \
        git \
        ca-certificates \
        pkg-config \
        libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

ARG LLAMA_BUILD_TAG=${LLAMA_BUILD_TAG:?}
RUN git clone --depth 1 --branch "${LLAMA_BUILD_TAG}" --single-branch https://github.com/ggml-org/llama.cpp

RUN cmake llama.cpp -B /llama.cpp/build \
        -DBUILD_SHARED_LIBS=OFF \
        -DGGML_CUDA=OFF \
    && cmake --build /llama.cpp/build --config Release -j --target llama-server


ARG LLAMA_BASE_IMAGE
FROM ${LLAMA_BASE_IMAGE} AS llama-server

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        libcurl4t64 \
        libgomp1 \
        libstdc++6 \
        pciutils \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd -g 1000 llama \
    && useradd -m -u 1000 -g 1000 -s /bin/bash llama

USER 1000:1000

COPY --from=build --chown=1000:1000 /llama.cpp/build/bin/llama-server /usr/local/bin/llama-server

# Fail the build loudly if any shared library is missing (catches package drift)
RUN if ldd /usr/local/bin/llama-server | grep -q 'not found'; then \
        ldd /usr/local/bin/llama-server; exit 1; \
    fi

EXPOSE 9931

ENTRYPOINT ["llama-server", "--host", "127.0.0.1", "--port", "9931"]
