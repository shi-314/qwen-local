#!/bin/sh
set -eu
cd "$(dirname "$0")"
for file in Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf Qwen4-35B-A3B-UD-IQ2_XXS-00002-of-00002.gguf mmproj-F16.gguf; do
    if [ ! -s "models/$file" ]; then
        echo "Missing $file. Run make download first." >&2
        exit 1
    fi
done

# Read the token embedding table on demand and share a single context slot.
exec llama-server \
    -m "$PWD/models/Qwen4-35B-A3B-UD-IQ2_XXS-00001-of-00002.gguf" \
    --mmproj "$PWD/models/mmproj-F16.gguf" \
    --alias qwen4-35b-a3b \
    --load-mode mmap --lazy-mode on -ot per_layer_token_embd=CPU \
    --spec-type draft-mtp --spec-draft-n-max "${DRAFT:-3}" \
    --ctx-size "${CTX:-131072}" --ubatch-size "${UBATCH:-${LLAMA_ARG_UBATCH:-128}}" --parallel 1 \
    --host 127.0.0.1 --port "${PORT:-8080}"
