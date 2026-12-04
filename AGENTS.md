# AGENTS.md

## Git コミットルール

コミットを作成する際は、自身が動作しているエージェントハーネスおよびモデルに応じて、コミットメッセージの末尾に以下の `Co-Authored-By` トレーラーを必ず付与すること。

- 自身のハーネス以外のトレーラーを付与しないこと。
- `<モデル名>` には、実際に動作しているモデル名（バージョン等を含む可読な名称）を記載すること。

| ハーネス                     | トレーラー形式                                                               | 記載例                                                                           |
| ---------------------------- | ---------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| Claude Code                  | `Co-Authored-By: <モデル名> <noreply@anthropic.com>`                         | `Co-Authored-By: Claude Opus 4.6 <noreply@anthropic.com>`                        |
| Antigravity CLI / Gemini CLI | `Co-Authored-By: <モデル名> <218195315+gemini-cli@users.noreply.github.com>` | `Co-Authored-By: Gemini 2.5 Pro <218195315+gemini-cli@users.noreply.github.com>` |
| その他のハーネス             | `Co-Authored-By: <モデル名> <ハーネス固有のメールアドレス>`                  | 使用しているハーネス固有の標準メールアドレスを使用                               |
