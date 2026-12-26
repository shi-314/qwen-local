#!/bin/sh
set -eu
cd "$(dirname "$0")"
prompt=${1:-${PROMPT:-}}
if [ -z "$prompt" ]; then
    echo 'Usage: ./generate-image.sh "A lighthouse on a rocky coast at dusk"' >&2
    exit 2
fi
if ! command -v uvx >/dev/null; then
    echo 'Install uv first with: brew install uv' >&2
    exit 1
fi
mkdir -p images
output="images/$(date +%Y%m%d-%H%M%S)-$$.png"
uvx --python 3.12 --from 'mflux==0.25.0' mflux-generate-qwen-2.1 \
    --model mflux-community/qwen-image-2-1-turbo-mflux-q4 \
    --base-model qwen-image-2.1-turbo --steps 8 --width 1024 --height 1024 \
    --seed "${SEED:-42}" --prompt "$prompt" --output "$output"
test -s "$output"
echo "Saved $output"
