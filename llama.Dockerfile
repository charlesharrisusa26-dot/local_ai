ARG LLAMA_BASE_IMAGE=${LLAMA_BASE_IMAGE:?}

# ---- build stage: compile llama-server from a pinned source commit ----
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

# Pinned to the commit adding NemoChonk (mistralai5) support:
# https://github.com/ggml-org/llama.cpp/commit/80ca635e13fe0baadbb82861e5937b0400ce7ba2
# Bump deliberately with: docker build --build-arg LLAMA_CPP_REF=<full-sha>
ARG LLAMA_CPP_REF=80ca635e13fe0baadbb82861e5937b0400ce7ba2
RUN git init /src/llama.cpp \
    && git -C /src/llama.cpp remote add origin https://github.com/ggml-org/llama.cpp \
    && git -C /src/llama.cpp fetch --depth 1 origin "${LLAMA_CPP_REF}" \
    && git -C /src/llama.cpp checkout --detach FETCH_HEAD

RUN cmake /src/llama.cpp -B /src/llama.cpp/build \
        -DBUILD_SHARED_LIBS=OFF -DGGML_CUDA=OFF \
    && cmake --build /src/llama.cpp/build --config Release -j --target llama-server

# ---- runtime stage: only the binary and its shared libraries ----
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

COPY --from=build --chown=1000:1000 /src/llama.cpp/build/bin/llama-server /usr/local/bin/llama-server

# Fail the build loudly if any shared library is missing (catches package drift)
RUN if ldd /usr/local/bin/llama-server | grep -q 'not found'; then \
        ldd /usr/local/bin/llama-server; exit 1; \
    fi

EXPOSE 9931

ENTRYPOINT ["llama-server", "--host", "127.0.0.1", "--port", "9931"]
