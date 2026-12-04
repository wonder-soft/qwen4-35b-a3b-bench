#!/usr/bin/env bash
# Copy to serving/env.sh (gitignored) and adjust. Sourced by every script here.
# Host-specific values go only in the gitignored env.sh.
# CHANGING A VALUE: edit the assignment in place. Do not append overrides at the end.

# --- where things live -------------------------------------------------------
export HF_HOME=${HF_HOME:-/root/.cache/huggingface}
export MODEL_DIR=${MODEL_DIR:-/root/models}
export BENCH_REPO=${BENCH_REPO:-/root/qwen4-35b-a3b-bench}
export BENCH_OUT=${BENCH_OUT:-/root/results}

# --- model -------------------------------------------------------------------
# 35B total / 3B active MoE (256 experts, 8 routed + 1 shared), hybrid Gated
# DeltaNet + sparse attention, plus a 20B-parameter n-gram embedding table and
# a 2B MTP head. BF16 is 106 GiB, so a 32 GB card needs a quantized GGUF.
#
#   UD-Q4_K_M  22.0 + 10.7 GB = 32.7 GB  <- baseline-matching (Q4_K_M class)
#   UD-Q4_K_S  21.1 + 10.7 GB
#   UD-IQ4_XS  19.1 + 10.7 GB
#   UD-Q3_K_XL 18.0 + 10.7 GB
# The 10.7 GB second shard is constant across quants: it is the n-gram
# embedding table, which is a lookup and can live in host RAM (see OT_ARGS).
export GGUF_REPO=${GGUF_REPO:-unsloth/Qwen4-35B-A3B-GGUF}
export GGUF_QUANT=${GGUF_QUANT:-UD-Q4_K_M}
export GGUF_FILE=${GGUF_FILE:-Qwen4-35B-A3B-${GGUF_QUANT}-00001-of-00002.gguf}
export SERVED_NAME=${SERVED_NAME:-qwen4-35b-a3b}
export MMPROJ_FILE=${MMPROJ_FILE:-mmproj-F16.gguf}
export WANT_MMPROJ=${WANT_MMPROJ:-0}

# --- serving -----------------------------------------------------------------
export PORT=${PORT:-8000}
export NGL=${NGL:-99}
# Tensors forced to host RAM, as llama.cpp --override-tensor pairs. The exact
# tensor name of the n-gram table is UNVERIFIED until read from the GGUF
# (00_preflight.sh / `gguf-dump`); fix it here once known.
export OT_ARGS=${OT_ARGS:-}
export CTX=${CTX:-131072}
export KV_TYPE_K=${KV_TYPE_K:-q8_0}
export KV_TYPE_V=${KV_TYPE_V:-q8_0}
export FLASH_ATTN=${FLASH_ATTN:-on}
export N_PARALLEL=${N_PARALLEL:-1}

# --- thinking ----------------------------------------------------------------
# reasoning_effort is a string: off | low | high (default) | xhigh. Sent per
# request via chat_template_kwargs, so a sweep needs no server restart.
# The card notes the model may skip thinking on simple tasks even when not off.
export REASONING_EFFORT=${REASONING_EFFORT:-high}
export REASONING_FORMAT=${REASONING_FORMAT:-deepseek}

# --- sampling (identical across every run being compared) --------------------
# Comparison table used cab's coding preset (0.6 / 0.95 / 20). The card's
# thinking-mode values are temp 1.0 / top_p 0.95 / top_k 20 / presence 0.0.
# MODEL_CARD_SAMPLING=1 is a separate, labelled run. Never mix in one table.
if [ "${MODEL_CARD_SAMPLING:-0}" = "1" ]; then
  export TEMP=1.0 TOP_P=0.95 TOP_K=20 MIN_P=0.0
else
  export TEMP=${TEMP:-0.6}
  export TOP_P=${TOP_P:-0.95}
  export TOP_K=${TOP_K:-20}
  export MIN_P=${MIN_P:-0.0}
fi
export MAX_TOKENS=${MAX_TOKENS:-24000}

# --- binary ------------------------------------------------------------------
# Qwen4 support must be in the llama.cpp build. Record the build in
# results/*/environment.txt; 00_preflight.sh only warns, it cannot know the
# minimum. Verify by perplexity (M0-6) before trusting any number.
export LLAMA_MIN_BUILD=${LLAMA_MIN_BUILD:-0}
export LLAMA_SERVER=${LLAMA_SERVER:-llama-server}
export LLAMA_CLI=${LLAMA_CLI:-llama-cli}
export LLAMA_PPL=${LLAMA_PPL:-llama-perplexity}

# --- vLLM (native checkpoints) -----------------------------------------------
export HF_REPO_NATIVE=${HF_REPO_NATIVE:-Qwen/Qwen4-35B-A3B-FP8}
export VLLM_PORT=${VLLM_PORT:-8001}
