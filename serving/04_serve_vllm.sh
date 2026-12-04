#!/usr/bin/env bash
# Serve the NATIVE-format checkpoint (default FP8, 56 GiB; needs a 96 GB card or 2 GPUs)
# with vLLM. The GGUF path is the comparable one; the GGUF-vs-native gap is
# itself a measurement. If the model class is not registered in the installed
# vLLM, record the version and stop: do not patch around it inside a run.
set -uo pipefail
cd "$(dirname "$0")"
[ -f env.sh ] && . ./env.sh || . ./env.example.sh

CKPT="$MODEL_DIR/$(basename "$HF_REPO_NATIVE")"
[ -d "$CKPT" ] || { echo "missing $CKPT — NATIVE=1 ./01_download_model.sh"; exit 1; }

ARGS=(
  serve "$CKPT"
  --served-model-name "$SERVED_NAME"
  --host 127.0.0.1 --port "$VLLM_PORT"
  --max-model-len "$CTX"
  --gpu-memory-utilization 0.92
  --enable-auto-tool-choice
  --trust-remote-code
)
echo "== vllm =="
python3 -c 'import vllm; print("  vllm", vllm.__version__)' || { echo "vllm not installed"; exit 1; }
printf '  vllm\n'; printf '    %s\n' "${ARGS[@]}"
echo
echo "NOTE: add the tool-call / reasoning parser names from the vLLM recipe for this model."
exec vllm "${ARGS[@]}"
