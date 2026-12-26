#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
mkdir -p models
cd models
base=https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF/resolve/main
while read -r sha name; do
    case "$name" in
        Qwen4-*.gguf) url="$base/UD-IQ2_XXS/$name" ;;
        mmproj-F16.gguf) url="$base/$name" ;;
        *) echo "Unexpected model file: $name" >&2; exit 1 ;;
    esac
    if [ -f "$name" ]; then
        printf '%s  %s\n' "$sha" "$name" | shasum -a 256 -c -
        continue
    fi
    echo "Downloading $name"
    curl -fL --retry 3 --continue-at - --output "$name.part" "$url"
    if ! printf '%s  %s\n' "$sha" "$name.part" | shasum -a 256 -c -; then
        echo "Checksum mismatch. Check the upstream revision before retrying $name.part." >&2
        exit 1
    fi
    mv "$name.part" "$name"
done < ../models.sha256
