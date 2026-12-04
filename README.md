# qwen4-35b-a3b-bench

**Qwen4-35B-A3B** を、手元の 1 枚の GPU で、コーディングエージェントのバックエンドとして使えるかを測るベンチです。

> **状況: 第1回を RTX 5090 で計測済み（2026-12-04）。** レポート: [`docs/reports/2026-12-04-first-pass-rtx5090.ja.md`](docs/reports/2026-12-04-first-pass-rtx5090.ja.md)。要点: 5090 1枚に載り約 185 tok/s。pass@1 は Go 5/5・Python 5/5・Rust 1/5・Scala 0/5（失敗の大半は思考で上限を使い切る）。perplexity による検証は未実施。

## 対象

| | |
|---|---|
| モデル | `Qwen/Qwen4-35B-A3B`（Apache 2.0、2026-12-04 時点で公開直後） |
| 構成 | 35B 総パラメータ / 3B アクティブの MoE（256 エキスパート、ルーティング 8 + 共有 1）。Gated DeltaNet と疎な attention のハイブリッド。別枠で 20B パラメータの n-gram embedding と 2B の MTP ヘッド。ビジョンエンコーダ付き。コンテキスト 1,048,576（開発元の主張） |
| 重み | BF16 106 GiB、FP8 56 GiB、NVFP4 約 43 GiB、GGUF `UD-Q4_K_M` 32.7 GB（うち n-gram テーブルが 10.7 GB） |
| ハードウェア | **RTX 5090 32GB ×1**（基準）。BF16 / FP8 の参照は RTX PRO 6000 96GB |
| サーバ | llama.cpp（Qwen4 対応ビルド）。ネイティブ形式は vLLM |
| クライアント | OpenCode（OpenAI 互換） |

## 問い

| | 問い | 場所 |
|---|---|---|
| A | コーディング（特に Rust）で、同じタスクの既存の数値（Qwen3.8-27B、Qwen3.6-27B、DeepSeek-V4-Flash、Inkling 2 Mini）と並べてどうか | `bench/` |
| B | 日本語の OCR・帳票の読み取り（ビジョン）はどうか | `ocr/` |
| C | OpenCode での日常使いに耐えるか（tool calling、エージェント完走、安全性） | `opencode/` |
| D | 1 枚の 32GB カードに載せるための量子化と n-gram テーブルのホスト RAM 配置で、どれだけ落ちるか | `docs/PLAN.ja.md` |

`bench/tasks/` は [coding-agent-bench](https://github.com/letusfly85/coding-agent-bench) から**無改変**で持ってきています。数値を既存のモデルと直接並べるためです。変えたのはスクリプトの既定のモデル名と、推論の強さの渡し方だけです。

## このモデル特有の点

- **推論の強さは文字列。** `reasoning_effort` は `off` / `low` / `high`（既定）/ `xhigh`。リクエストごとに `chat_template_kwargs` で渡す。`enable_thinking=false` は `off` と同じ。カードは、`off` 以外でも簡単な課題では考えずに答えることがあると書いている。
- **カードの推奨サンプリング。** 思考モード: temperature 1.0 / top_p 0.95 / top_k 20。既存の比較表は cab のコーディング用設定（0.6 / 0.95 / 20）なので、既定はそちらにそろえる。カードの値は `MODEL_CARD_SAMPLING=1` の別ラベルの実行にする。
- **多ターンでは低い effort が速いとは限らない**（カードの注記）。A5 で実測する。
- **n-gram embedding（20B）** は参照テーブルなので、ホスト RAM に置ける見込み。ただしテンソル名は GGUF を読むまで未確認で、載せ方（`OT_ARGS`）が結果の速度を左右する。

## 構成

```
serving/   00_preflight  01_download_model  02_serve_llamacpp  03_smoke  04_serve_vllm
bench/     tasks/（cab、無改変）  scripts/
ocr/       gen_synthetic.py  run_ocr.py  score.py  fixtures/
opencode/  opencode.json.example
docs/      PLAN.ja.md  SETUP.md  reports/
```

## ライセンス

このリポジトリのコードとドキュメントは Apache License 2.0 です。モデルの重みはそれぞれのライセンス（Qwen4-35B-A3B は Apache 2.0）に従い、このリポジトリでは再配布しません。
