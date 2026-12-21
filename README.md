# Local AI Stack

A local, single-host AI stack defined by the committed Docker Compose configuration. All four Compose services use `network_mode: host`; `compose.yaml` does not define any `ports` mappings.

## Services

| Service | Source | Endpoint | Key configuration |
| --- | --- | --- | --- |
| llama-server | Local image built from `llama.Dockerfile` | `127.0.0.1:9931` | `LLAMA_API_KEY` from `.env.secrets`; configuration from `llama/config/` |
| Open WebUI | `OPEN_WEBUI_IMAGE` from `.env` (currently `ghcr.io/open-webui/open-webui:v0.14.3`) | `127.0.0.1:3000` | `WEBUI_AUTH=False`; SearXNG-backed web search |
| SearXNG | `SEARXNG_IMAGE` from `.env` (currently `searxng/searxng:2026.12.22-3d7dbb6a3`) | Port `8080` | `SEARXNG_SECRET`; default settings with HTML and JSON output |
| OpenCode | Local image built from `opencode.Dockerfile` | `127.0.0.1:4096` | `OPENCODE_PASSWORD` and `LLAMA_API_KEY` from `.env.secrets` |
| Chromium (debug) | Host command via `make chromium` | `127.0.0.1:9222` | Optional browser automation for the OpenCode `browse` MCP server |

## Prerequisites

- Docker with the Compose plugin, and Make.
- The GGUF model files referenced by `llama/config/models.ini`, placed under `models/`. Model files are not committed.
- For the optional OpenCode `browse` MCP integration, the host must provide:
  - `~/.local/bin/browse` (the `browse` executable);
  - Chromium and the opencode browse extension data under `~/.local/share/browse`.

  These paths are bind-mounted by the `opencode` service. Create them before starting the stack if you want to avoid Docker creating empty root-owned directories.

## Quick start

1. Review the committed build and image settings in `.env`. This file is tracked and is intended for non-secret configuration.
2. Create the local secrets file and fill in all four values (for example, generate random values with `openssl rand -hex 32`):

   ```sh
   cp .env.secrets.example .env.secrets
   ```

   Required variables are `WEBUI_SECRET_KEY`, `SEARXNG_SECRET`, `LLAMA_API_KEY`, and `OPENCODE_PASSWORD`.

3. Add the model files expected by `llama/config/models.ini` under `models/`.
4. Build the images and start the stack:

   ```sh
   make build
   make run
   ```

   `make run` runs Compose in the foreground. To build and start in the background instead, use:

   ```sh
   docker compose --env-file .env.secrets --env-file .env up -d --build
   ```

5. Open WebUI at <http://127.0.0.1:3000>.

## Environment files

| File | Purpose |
| --- | --- |
| `.env` | Tracked build arguments and image selections: `OPENCODE_VERSION`, `OPENCODE_BASE_IMAGE`, `LLAMA_BASE_IMAGE`, `SEARXNG_IMAGE`, and `OPEN_WEBUI_IMAGE` |
| `.env.secrets` | Local, gitignored credentials; created from `.env.secrets.example` |
| `.env.secrets.example` | Template containing the four required secret variable names |
| `webui.env` | Open WebUI settings for the llama.cpp API and SearXNG web search |

The Makefile loads both `.env.secrets` and `.env` for Compose commands. Use `.env` for image settings, including `OPEN_WEBUI_IMAGE`, even though one Compose error message refers to `.env.secrets`.

## Secrets

`.env.secrets` is excluded by both `.gitignore` and `.dockerignore`. Keep credentials there rather than adding them to the tracked `.env` file. Compose's required-variable syntax will report missing values when the stack is configured or started.

To rotate credentials, edit `.env.secrets` and recreate the containers with the same Compose command used to start the stack.

## Models and application configuration

- `models/` is gitignored except for `models/.gitkeep`; it is mounted read-only at `/models` in `llama-server`.
- `llama/config/models.ini` defines two model aliases:
  - `qwen4-35b` (Qwen 4 35B GGUF);
  - `mistralai5-95b` (NemoChonk Nano 95B Preview GGUF), with a draft model for speculative decoding.
- `llama/config/config.ini` configures the server on `127.0.0.1:9931`, lazy loading, a maximum of one loaded model, 32 threads, and draft-MTP settings.
- `opencode/config/opencode.json` defines the `llama-server` provider at `http://127.0.0.1:9931/v1`, both model aliases, and the local `browse` MCP command.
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
| `searxng/` | SearXNG settings, mounted read-write |

For the data directories covered by `.gitignore`, generated files are kept out of Git while the tracked configuration and `.gitkeep` files remain.

## Current build inputs

The committed `.env` selects these versions and base images:

| Setting | Committed value |
| --- | --- |
| `OPENCODE_VERSION` | `2.6.7` |
| `OPENCODE_BASE_IMAGE` | `python:3.15-slim` |
| `LLAMA_BASE_IMAGE` | `debian:trixie-slim` |
| `SEARXNG_IMAGE` | `searxng/searxng:2026.12.22-3d7dbb6a3` |
| `OPEN_WEBUI_IMAGE` | `ghcr.io/open-webui/open-webui:v0.14.3` |

`llama.Dockerfile` pins the llama.cpp source commit to `80ca635e13fe0baadbb82861e5937b0400ce7ba2`, which includes the NemoChonk support needed by `mistralai5-95b`. OpenCode is downloaded from its release archive using `OPENCODE_VERSION`; the version is supplied by `.env`, not by a default in the Dockerfile.

## Makefile targets

- `make build` — build the images with both environment files loaded.
- `make run` — run `docker compose ... up` in the foreground.
- `make clean` — run `docker compose down --rmi local --remove-orphans`, then `docker builder prune -a -f`. Bind-mounted data is kept, but the builder prune can remove more than this stack's cached images.
- `make chromium` — launch host Chromium with remote debugging on `127.0.0.1:9222` for the optional browse integration.

## Runtime notes

- OpenCode and Open WebUI wait for a healthy `llama-server`; Open WebUI also waits for a healthy SearXNG service. All Compose services have healthchecks and are configured with `restart: no`.
- Because the services use host networking, review their bind addresses and authentication settings before exposing the host to other machines or untrusted networks. In particular, the committed Open WebUI configuration disables WebUI authentication.
