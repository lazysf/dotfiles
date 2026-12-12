# DEVELOPMENT

この repo の source を直す時の手順。

## 前提と環境構築

commit 時の hook を入れる。hook は lint、作業機の識別子（home の絶対パス、ユーザー名、ホスト名）の検査、commit message の title が `<type>: <description>` の形かの検査を走らせる。commit-msg の hook を足す前に入れた clone でも、もう一度打つ:

```sh
prek install
```

手で lint する時の道具（`rumdl`、`tombi`）を入れる:

```sh
npm install
```

repo の保守用 Python を用意する。版は `pyproject.toml` の `requires-python` に従う:

```sh
uv sync
```

## 変更の確かめ方

Markdown を変えたら lint する。`npm run lint:fix` で直せるものは直す:

```sh
npm run lint
```

TOML を変えたら lint する。`npm run lint:toml:fix` で整形も直す:

```sh
npm run lint:toml
```

commit 時にも、prek の hook が同じ設定で走る。2 つの経路の違いは [`docs/notes/lint-and-pre-commit-execution.md`](docs/notes/lint-and-pre-commit-execution.md) にある。

シェルスクリプトや PowerShell スクリプトを変えたら、構文や BOM を確かめる:

```sh
bash -n scripts/macos/setup.sh
bash scripts/check-ps1-bom.sh scripts/windows/setup.ps1
```

chezmoi の `modify_` テンプレートや `.chezmoitemplates/` を変えたら、`execute-template` だけでなく一時ディレクトリを `--destination` にした `chezmoi apply` で展開を確かめる（`execute-template` 単体では `.chezmoitemplates/` の解決漏れを見落とす）:

```sh
printf '[data]\n  profile = "personal"\n' > /tmp/chezmoi-test.toml
mkdir -p /tmp/chezmoi-dest
chezmoi --config /tmp/chezmoi-test.toml --source . --destination /tmp/chezmoi-dest --persistent-state /tmp/chezmoi-test.boltdb apply --parent-dirs "/tmp/chezmoi-dest/<target-relative-path>"
rm -rf /tmp/chezmoi-dest /tmp/chezmoi-test.toml /tmp/chezmoi-test.boltdb
```

この repo の保守で踏みやすい制約と実測のまとめは [`docs/notes/repo-development-gotchas.md`](docs/notes/repo-development-gotchas.md) にある。
