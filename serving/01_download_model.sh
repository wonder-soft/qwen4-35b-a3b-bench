#!/usr/bin/env bash
# Fetch the GGUF shards (both) and optionally the vision projector.
#   NATIVE=1 ./01_download_model.sh   also fetches the native checkpoint for vLLM
set -euo pipefail
cd "$(dirname "$0")"
[ -f env.sh ] && . ./env.sh || . ./env.example.sh
command -v hf >/dev/null || pip install -q --break-system-packages "huggingface_hub[cli,hf_transfer]" \
  || pip install -q "huggingface_hub[cli,hf_transfer]"
export HF_HUB_ENABLE_HF_TRANSFER=${HF_HUB_ENABLE_HF_TRANSFER:-1}
mkdir -p "$MODEL_DIR"
echo "== $GGUF_REPO :: $GGUF_QUANT/* =="
hf download "$GGUF_REPO" --include "$GGUF_QUANT/*" --local-dir "$MODEL_DIR"
if [ "${WANT_MMPROJ:-0}" = "1" ]; then
  hf download "$GGUF_REPO" "$MMPROJ_FILE" --local-dir "$MODEL_DIR"
fi
if [ "${NATIVE:-0}" = "1" ]; then
  hf download "$HF_REPO_NATIVE" --local-dir "$MODEL_DIR/$(basename "$HF_REPO_NATIVE")"
fi
echo; ls -lh "$MODEL_DIR/$GGUF_QUANT"/*.gguf | sed 's/^/  /'
echo "Next: ./02_serve_llamacpp.sh   (WANT_MMPROJ=1 for vision runs)"
