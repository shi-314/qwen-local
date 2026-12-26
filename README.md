# Qwen on Apple silicon

| Task | Model | Runtime |
| --- | --- | --- |
| Chat, coding and image input | [Qwen4-35B-A3B](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/tree/main/UD-IQ2_XXS), UD-IQ2_XXS with the F16 vision projector | llama.cpp 1.2.0 (build 13368) |
| Text to image | [Qwen-Image-2.1-Turbo](https://huggingface.co/Qwen/Qwen-Image-2.1-Turbo) | MFLUX 0.25.0 with MLX |

Reference hardware is an M4 MacBook Air with 24 GB of unified memory.
Run one model at a time on this configuration. Allow 25 GB of disk space for
Qwen4 and another 35 GB for image generation, plus space for dependencies and swap.

## Qwen4

Install [Homebrew](https://brew.sh/), then run from the repo root.

```sh
brew install llama.cpp
make download
make start
open http://127.0.0.1:8080
```

`make download` resumes partial downloads and verifies both GGUF shards and
the vision projector against `models.sha256`. The launcher reads the token
embedding table from the SSD on demand.

### Server commands

| Command | Effect |
| --- | --- |
| `make status` | Show the PID, resident memory and context size |
| `make logs` | Follow the server log |
| `make restart CTX=65536` | Switch to 64K context |
| `make restart` | Restart with the defaults |
| `make stop` | Stop the background server |
| `make run` | Run in the foreground |
| `make verify` | Recheck the local model files |

The default 128K context is experimental on 24 GB. The 64K configuration
ran on the reference Mac. Overrides apply to one launch.

| Setting | Default | Description |
| --- | ---: | --- |
| `CTX` | 131072 | Tokens shared by the prompt, images, conversation and response |
| `UBATCH` | 128 | Prompt processing microbatch size |
| `DRAFT` | 3 | Maximum MTP draft tokens |
| `PORT` | 8080 | Local HTTP port |

## OpenCode

```sh
brew install anomalyco/tap/opencode-v2
opencode
```

With the server running, select **Qwen4 35B-A3B (local, 128K)** in
[OpenCode v2](https://opencode.ai/docs/). The project configuration enables
image input and tool calls with an 8,192-token output limit.

If you change `CTX` or `PORT`, update `limit.context` or `settings.baseURL`
in `opencode.json` and restart OpenCode.

| OpenAI-compatible API | Value |
| --- | --- |
| Base URL | `http://127.0.0.1:8080/v1` |
| Model ID | `qwen4-35b-a3b` |

## Image generation

```sh
make stop
brew install uv
make image PROMPT='A lighthouse above a rocky coast at dusk, watercolor on textured paper' SEED=42
open images
```

The first run sets up Python 3.12 and [MFLUX 0.25.0](https://pypi.org/project/mflux/0.25.0/)
through `uvx` and downloads the Turbo weights to the Hugging Face cache.
The model uses the [Qwen Research License](https://huggingface.co/Qwen/Qwen-Image-2.1-Turbo/blob/main/LICENSE).

Each run writes a 1024 × 1024 PNG to `images/` using eight steps.
Generation took 3–3½ minutes per image on the reference Mac.
PNGs may include the prompt in their metadata.

For prompts containing dollar signs or other Make syntax, call the script directly.

```sh
SEED=7 ./generate-image.sh 'An old ticket stub marked $5, vintage letterpress'
```
