# Qwen on Apple silicon

Run a local coding assistant, analyze screenshots, and generate PNGs from text.
The reference machine is an M4 MacBook Air with 24 GB of unified memory.

| Task | Model | Runtime |
| --- | --- | --- |
| Chat, code and image input | [Qwen4-35B-A3B](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/tree/main/UD-IQ2_XXS), UD-IQ2_XXS with the F16 vision projector | llama.cpp |
| Text to image | [Qwen-Image-2.1-Turbo](https://huggingface.co/Qwen/Qwen-Image-2.1-Turbo) | MFLUX 0.25.0 with MLX |

On a 24 GB Mac, run one model at a time. The repo contains scripts and
checksums. Each machine downloads its own weights.

## Start Qwen4

Install [Homebrew](https://brew.sh/) on an Apple silicon Mac. Run these
commands in the cloned repo. Allow about 25 GB for the three Qwen4 files
and additional space for applications and swap.

```sh
brew install llama.cpp
make download
make start
open http://127.0.0.1:8080
```

Try asking “What is the difference between a process and a thread?” Then
attach a screenshot in the web UI and ask it to describe the visible controls.
The server binds to loopback without an API key. Keep it local.

`make download` resumes partial files and checks SHA-256 against
`models.sha256`. It reuses existing files. Both GGUF shards must be in
`models/` alongside `mmproj-F16.gguf`. The launcher selects the first
shard and llama.cpp finds the second automatically. It reads the token
embedding table from the SSD on demand. The reference build is llama.cpp
1.2.0 (build 13368). If your build rejects the flags, check
`llama-server --version` and `llama-server --help`.

### Verify the context window

```sh
make status
grep 'n_ctx_slot' server.log | tail -1
```

Look for `n_ctx_slot = 131072`. This is the configured capacity shared by
the prompt, images, conversation and generated answer. The 128K setting
is experimental on 24 GB. The previous 64K configuration ran on the
reference Mac. Check Activity Monitor → Memory during a long conversation.

| Command | Purpose |
| --- | --- |
| `make restart CTX=65536` | Return to 64K if memory pressure or swap rises |
| `make restart CTX=131072 UBATCH=128` | Try 128K with smaller prompt processing batches |
| `make logs` | Follow the log. Ctrl-C exits the viewer |
| `make stop` | Release the model before generating an image |
| `make run` | Run in the foreground for debugging. Stop with Ctrl-C |
| `make verify` | Recheck the three GGUF files without downloading anything |

Overrides apply to one launch. The defaults are one slot, port 8080,
a 128-token microbatch, and up to three MTP draft tokens. Smaller
microbatches can reduce temporary memory use and slow prompt processing.

## Connect OpenCode (optional)

```sh
brew install anomalyco/tap/opencode-v2
opencode
```

Start [OpenCode v2](https://opencode.ai/docs/) in this folder with the server running.
In the model picker, choose **Qwen4 35B-A3B (local, 128K)**. The included
`opencode.json` sets the local provider, image input, tool support and an
8,192-token output limit. Review tool requests before approving them.

Other OpenAI-compatible clients can use `http://127.0.0.1:8080/v1` and
model ID `qwen4-35b-a3b`. When changing `CTX` or `PORT`, match the
provider's `limit.context` or `settings.baseURL` in `opencode.json` and
restart the client. A 64K launch uses `65536`.

## Generate a PNG

Image generation uses its own model and runs independently of the chat
server. Skip this section if you only need chat and screenshot analysis.
Read the [Qwen Research License](https://huggingface.co/Qwen/Qwen-Image-2.1-Turbo/blob/main/LICENSE)
before using the image weights. Budget roughly another 35 GB for model
files plus space for dependencies and swap.

```sh
make stop
brew install uv
make image PROMPT='A lighthouse above a rocky coast at dusk, watercolor on textured paper' SEED=42
open images
```

On the first run, `uvx` sets up Python 3.12 and [MFLUX 0.25.0](https://pypi.org/project/mflux/0.25.0/).
MFLUX downloads the Turbo weights into the Hugging Face cache. Future runs
reuse the caches. Each run writes a new 1024 × 1024 PNG to `images/` using
eight steps. Earlier runs with these settings took about 3–3½ minutes per
image on the reference Mac, excluding downloads.

For a prompt containing dollar signs or other Make syntax, use the script directly.

```sh
SEED=7 ./generate-image.sh 'An old ticket stub marked $5, vintage letterpress'
```

See the [MFLUX Qwen 2.1 guide](https://github.com/mflux-community/mflux/blob/main/src/mflux/models/qwen21/README.md)
for additional options. Generated PNGs can include the prompt in metadata.
Check before sharing. Run `make start` to return to chat.

## Sharing

Git ignores local weights, generated images, caches, virtual environments,
logs, PID files and environment files. Review `git status --short` before
committing. Share the repo or a Git bundle so each person can run
`make download` on their own Mac.
