FROM debian:trixie-slim AS llama-server

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        cmake \
        git \
        ca-certificates \
        pciutils \
        pkg-config \
        libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

RUN git clone https://github.com/ggml-org/llama.cpp

RUN cmake llama.cpp -B llama.cpp/build -DBUILD_SHARED_LIBS=OFF -DGGML_CUDA=OFF \
    && cmake --build llama.cpp/build --config Release -j --clean-first --target llama-server \
    && cp llama.cpp/build/bin/llama-server /usr/local/bin/ \
    && chmod +x /usr/local/bin/llama-server

EXPOSE 9931

ENTRYPOINT ["llama-server"]
