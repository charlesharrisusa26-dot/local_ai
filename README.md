# Local AI Development Stack

A local AI development stack for an **Ubuntu LTS desktop**, defined by the committed Docker Compose configuration. All four Compose services use `network_mode: host`; `compose.yaml` does not define any `ports` mappings. Services configured for loopback, are reachable only through the host's `127.0.0.1` interface.

## Services

| Service | Source | Endpoint | Key configuration |
| --- | --- | --- | --- |
| llama-server | Local image built from `llama.Dockerfile` | `127.0.0.1:9931` | `LLAMA_API_KEY` from `.env.secrets`; configuration from `llama/config/` |
| Open WebUI | `OPEN_WEBUI_IMAGE` from `.env` (currently `ghcr.io/open-webui/open-webui:v0.14.3`) | `127.0.0.1:3000` | `WEBUI_AUTH=False`; SearXNG-backed web search |
| SearXNG | `SEARXNG_BASE_IMAGE` from `.env` (currently `searxng/searxng:2026.12.22-3d7dbb6a3`) | `127.0.0.1:8080` | `SEARXNG_SECRET`; loopback-only binding; HTML and JSON output |
| OpenCode | Local image built from `opencode.Dockerfile` | `127.0.0.1:4096` | `OPENCODE_PASSWORD` and `LLAMA_API_KEY` from `.env.secrets`; required OpenCode Browse MCP integration |
| Chromium (debug) | Required host command via `make chromium` | `127.0.0.1:9222` | Required browser automation for the OpenCode `browse` MCP server |

## Prerequisites

| Requirement | Details |
| --- | --- |
| Host | Ubuntu LTS desktop with Docker, the Compose plugin, and Make. Configured models require 128GB or more system RAM, no VRAM required. |
| Models | The GGUF model files referenced by `llama/config/models.ini`, placed under `models/`. Model files are not committed. |
| OpenCode Browse | Install OpenCode Browse on the host and provide `~/.local/bin/browse` (the `browse` executable). |
| Chromium | Install Chromium on the host. OpenCode Browse also requires its extension data under `~/.local/share/browse`. |
| Browser process | Start Chromium with `make chromium` and keep it running when using OpenCode browser automation. |

## Quick start

1. Review the committed build and image settings in `.env`. This file is tracked and is intended for non-secret configuration.
2. Create the local secrets file and fill in all four values (for example, generate random values with `openssl rand -hex 32`):

   ```sh
   cp .env.secrets.example .env.secrets
   ```

   Required variables are `WEBUI_SECRET_KEY`, `SEARXNG_SECRET`, `LLAMA_API_KEY`, and `OPENCODE_PASSWORD`.

3. Install and configure the required OpenCode Browse and Chromium prerequisites described above. In a separate terminal, start the debug browser:

   ```sh
   make chromium
   ```

   Keep this process running for browser automation.

4. Place the GGUF files expected by `llama/config/models.ini` under `models/`, preserving the paths in that file. All shards of each multi-file GGUF model, its draft model, multimodal projector, and chat template must be present.

5. Adjust `threads` in `llama/config/config.ini` to your processor's core count.

6. Build the images and start the stack:

   ```sh
   make build
   make run
   ```

   `make run` runs Compose in the foreground. To build and start in the background instead, use:

   ```sh
   docker compose --env-file .env.secrets --env-file .env up -d --build
   ```

7. Open WebUI at <http://127.0.0.1:3000> and OpenCode at <http://127.0.0.1:4096>.

## Environment files

| File | Purpose |
| --- | --- |
| `.env` | Tracked build arguments and image selections: `OPENCODE_VERSION`, `OPENCODE_BASE_IMAGE`, `LLAMA_BASE_IMAGE`, `SEARXNG_BASE_IMAGE`, and `OPEN_WEBUI_IMAGE` |
| `.env.secrets` | Local, gitignored credentials; created from `.env.secrets.example` |
| `.env.secrets.example` | Template containing the four required secret variable names |
| `webui.env` | Open WebUI settings for the llama.cpp API and SearXNG web search |

The Makefile loads both `.env.secrets` and `.env` for Compose commands. Use `.env` for image settings.

## Secrets

`.env.secrets` is excluded by both `.gitignore` and `.dockerignore`. Keep credentials there rather than adding them to the tracked `.env` file. Compose's required-variable syntax will report missing values when the stack is configured or started.

To rotate credentials, edit `.env.secrets` and recreate the containers with the same Compose command used to start the stack.

## Models and application configuration

- `models/` is gitignored except for `models/.gitkeep`; it is mounted read-only at `/models` in `llama-server`.
- `llama/config/models.ini` defines two model aliases:
  - `qwen4-35b` (Qwen 4 35B GGUF), including a draft model, multimodal projector, and chat template;
  - `mistralai5-95b` (NemoChonk Nano 95B Preview GGUF), including a draft model, multimodal projector, and chat template.
- The paths in `models.ini` are authoritative. Ensure all referenced files and the companion shards for multi-file GGUF models are present under `models/`.
- `llama/config/config.ini` configures the server on `127.0.0.1:9931`, lazy loading, a maximum of one loaded model, 32 threads (adjust as needed), and draft-MTP settings.
- `opencode/config/opencode.json` defines the `llama-server` provider at `http://127.0.0.1:9931/v1`, both model aliases, and the required local `browse` MCP command.
- `webui.env` connects Open WebUI to the same llama.cpp API and to SearXNG at `http://127.0.0.1:8080/search`.

## Persistent paths

| Host path | Use |
| --- | --- |
| `llama/config/` | llama-server configuration, mounted read-only |
| `models/` | GGUF models, mounted read-only at `/models` |
| `open-webui/` | Open WebUI backend data, mounted read-write |
| `opencode/data/` | OpenCode data, mounted read-write |
| `opencode/config/` | OpenCode configuration, mounted read-only |
| `workspace/` | OpenCode working directory, mounted at `/workspace` in the committed Compose file |
| `searxng/config/` | SearXNG settings, mounted read-only |
| `searxng/data/` | SearXNG cache, mounted read-write |

For the data directories covered by `.gitignore`, generated files are kept out of Git while the tracked configuration and `.gitkeep` files remain.

## Current build inputs

The committed `.env` selects these versions and base images:

| Setting | Committed value |
| --- | --- |
| `OPENCODE_VERSION` | `2.6.7` |
| `OPENCODE_BASE_IMAGE` | `python:3.15-slim` |
| `LLAMA_BASE_IMAGE` | `debian:trixie-slim` |
| `SEARXNG_BASE_IMAGE` | `searxng/searxng:2026.12.22-3d7dbb6a3` |
| `OPEN_WEBUI_IMAGE` | `ghcr.io/open-webui/open-webui:v0.14.3` |

`llama.Dockerfile` pins the llama.cpp source commit to `80ca635e13fe0baadbb82861e5937b0400ce7ba2`, which includes the NemoChonk support needed by `mistralai5-95b`. OpenCode is downloaded from its release archive using `OPENCODE_VERSION`; the version is supplied by `.env`, not by a default in the Dockerfile.

## Makefile targets

- `make build` — build the images with both environment files loaded.
- `make run` — run `docker compose ... up` in the foreground.
- `make clean` — run `docker compose down --rmi local --remove-orphans`, then `docker builder prune -a -f`. Bind-mounted data is kept, but the builder prune can remove more than this stack's cached images.
- `make chromium` — launch the required host Chromium with remote debugging on `127.0.0.1:9222` for OpenCode Browse; leave it running for browser automation.

## Runtime notes

- OpenCode and Open WebUI wait for a healthy `llama-server`; Open WebUI also waits for a healthy SearXNG service. All Compose services have healthchecks and are configured with `restart: no`.
- SearXNG uses `127.0.0.1:8080` in both `searxng/config/settings.yml` and the Compose `GRANIAN_HOST` setting. Open WebUI accesses it through the same loopback address.
- Because the services use host networking, review their bind addresses and authentication settings before exposing the host to other machines or untrusted networks. In particular, the committed Open WebUI configuration disables WebUI authentication.
