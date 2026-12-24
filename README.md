# dotfiles

[chezmoi](https://www.chezmoi.io/) で管理する dotfiles リポジトリです。

## セットアップ

セットアップスクリプトでパッケージを入れてから、chezmoi で dotfiles を展開します。スクリプトは machine profile（`personal` か `work`）を聞きます。`personal` では 1Password を入れ、サインインと CLI 連携、SSH agent の設定が済むまで待ちます。

### macOS（Apple Silicon）

Intel の mac は対象外です。

セットアップスクリプトを取得する:

```sh
curl -fsSLo setup.sh https://raw.githubusercontent.com/lazysf/dotfiles/main/scripts/macos/setup.sh
```

実行して、終わったら削除する:

```sh
bash setup.sh; rm setup.sh
```

Homebrew を、このターミナルの PATH に通す:

```sh
eval "$(/opt/homebrew/bin/brew shellenv)"
```

dotfiles を展開する:

```sh
chezmoi init --apply lazysf
```

### Windows

winget が無い場合は、先に <https://aka.ms/getwinget> から App Installer を入れます。シェルは Windows PowerShell（`powershell`）を使います。PowerShell 7（`pwsh`）も並べて入れ、同じプロファイルを配ります。`pwsh` から `winget upgrade` すると使用中の `pwsh` を更新できないため、更新は `powershell` から実行し、開いている `pwsh` は閉じておきます。プロファイルを読めるよう、スクリプトは現在のユーザーの実行ポリシーが未設定なら RemoteSigned にします。

セットアップスクリプトを取得する:

```powershell
irm https://raw.githubusercontent.com/lazysf/dotfiles/main/scripts/windows/setup.ps1 -OutFile setup.ps1
```

実行して、終わったら削除する:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1; Remove-Item .\setup.ps1
```

新しいターミナルを開き、dotfiles を展開する:

```powershell
chezmoi init --apply lazysf
```

### work のマシン

git の identity は `~/.config/git/config.local` に書きます。1Password、Zotero、Parsec、SolidCraft は入りません。macOS では Logicool G HUB も入りません。Windows では Steam、Gemini、Antigravity、Antigravity CLI も入りません。

### セットアップスクリプト

選んだ profile は chezmoi の設定ファイル（`~/.config/chezmoi/chezmoi.toml`）に保存され、`chezmoi init` やスクリプトの再実行では聞かれません。引数（`personal` / `work`）でも渡せます。スクリプトが変わると、次の `chezmoi apply` で、そのマシンの profile で実行し直されます。

Windows では .NET SDK と、Native AOT の publish に要る C++ のビルドツール（Visual Studio Build Tools の C++ workload）が入ります。Build Tools の導入では UAC の確認が出ます。C++ workload を含む Visual Studio が既にあれば Build Tools は入れません。workload の無い Build Tools が既にある時は、Visual Studio Installer で Desktop development with C++ を追加します。

## 更新

リモートの変更を取り込んで適用する:

```sh
chezmoi update
```

適用前に差分を見る:

```sh
chezmoi diff
```

手元で変えた source を適用する:

```sh
chezmoi apply
```

## 手作業が要るもの

- Antigravity の権限設定: `~/.gemini/config/config.json` の既定の権限設定と表示設定は決めたキーだけを chezmoi で上書きします（`chezmoi apply` は Antigravity を終了した状態で実行します）。Permission Grants / Command Denylist の拒否対象（`.env`、`secrets`、`git push`）は、実機の Settings（または CLI の `/permissions`）で追加します。
- macOS の Terminal プロファイル: [`dot_config/terminal/Main.terminal`](dot_config/terminal/Main.terminal) は配布されますが、Terminal への import は手で行います。
- macOS の Parsec のクライアント設定（`personal`）: Parsec が設定と同じファイルに状態値を書き込むため、`~/.parsec/config.json` は配布しません。Parsec の Settings で Window Mode を Windowed、Immersive Mode を Keyboard、Swap Command and Ctrl for MacOS を Off にします。
- macOS の Meltype: Apple 未公証のため、初回起動時はシステム設定 > プライバシーとセキュリティの「このまま開く」で許可します。システム設定 > キーボード > テキスト入力の編集から日本語 > Meltype を追加します（一覧に出ない場合は再ログイン）。求められたらアクセシビリティ権限も許可します。
- macOS の Wox: 初回起動時に権限を求められたら許可します。自動起動がシステム設定 > 一般 > ログイン項目と拡張機能に登録されない場合は、Wox の設定画面で自動起動を一度切り替え直します。
- macOS の Logicool G HUB（`personal`）: 導入時に管理者パスワードを求められます。導入後はシステム設定 > プライバシーとセキュリティの入力監視・アクセシビリティと、システム設定 > 一般 > ログイン項目と拡張機能で許可します。
- macOS の SolidCraft（`personal`）: Apple 未公証のため、初回起動時はシステム設定 > プライバシーとセキュリティの「このまま開く」で許可します。
- Windows の VB-CABLE（`personal`）: winget に無いため、<https://vb-audio.com/Cable/> から Driver Pack の zip を取得し、展開した `VBCABLE_Setup_x64.exe` を管理者として実行します。導入後に再起動します。未導入ならセットアップスクリプトが手順を表示し、このページを開きます。
- Windows の DLsiteNest（`personal`）: winget に無いため、<https://www.dlsite.com/home/guide/dlnest> から Windows 版インストーラーを取得して導入します。未導入ならセットアップスクリプトが手順を表示し、このページを開きます。
- Windows の Parsec の仮想ディスプレイ（`personal`）: ドライバ（`Parsec.ParsecVDD`）はセットアップスクリプトが入れます。物理ディスプレイが無い時に仮想ディスプレイを使うには、Parsec の Settings > Host で Fallback To Virtual Display をオンにします。無料プランで使えるのはこの 1 枚だけです。
- Windows の Parsec のバーチャルマウス（`personal`）: ドライバ（`Parsec.ParsecVUD`）はセットアップスクリプトが入れます。物理マウスが無いと Windows がカーソルを消すので、Parsec の Settings > Host で Virtual Mouse をオンにします。

## mole の週次チェック (macOS)

毎週月曜 12:00 に `mo clean --dry-run` を実行し、解放できる容量を通知します。通知の「クリーンアップ」ボタンで `mo clean` を実行できます。離席中はキーボードかマウスの操作が戻るまで待ってから実行し、18 時まで操作が無ければその週は通知しません。初回のみ、システム設定の「通知」で `terminal-notifier` の通知を許可してください。

すぐ実行する:

```sh
launchctl kickstart -k "gui/$(id -u)/local.mole.weekly-check"
```

止める:

```sh
launchctl bootout "gui/$(id -u)/local.mole.weekly-check"
```

ログは `~/Library/Logs/mole/` にあります。

## 構成

- [`dot_claude/`](dot_claude/): `~/.claude/` へ配布する Claude Code の設定、hook、skills、mod。
- [`dot_codex/`](dot_codex/): `~/.codex/` へ配布する Codex の設定。`config.toml` はファイルごとには配布せず、決めたキーだけを上書きします。
- [`dot_gemini/`](dot_gemini/): `~/.gemini/config/` へ配布する Antigravity の設定と skills。`config.json` はファイルごとには配布せず、決めたキーだけを上書きします。
- [`dot_config/project-templates/base/`](dot_config/project-templates/base/): `~/.config/project-templates/base/` へ配布する個人開発プロジェクトの共通雛形。zsh と PowerShell の `mkproj` 関数で展開します。
- [`.chezmoitemplates/meltype-config.json`](.chezmoitemplates/meltype-config.json): macOS と Windows へ配布する Meltype の `config.json` 設定。ファイルごとには配布せず、決めたキーだけを上書きし、変更時は Meltype を再起動します。
- [`AppData/Local/Microsoft/PowerToys/`](AppData/Local/Microsoft/PowerToys/)・[`AppData/Local/Packages/Microsoft.CommandPalette_8wekyb3d8bbwe/LocalState/`](AppData/Local/Packages/Microsoft.CommandPalette_8wekyb3d8bbwe/LocalState/): Windows へ配布する PowerToys（本体・Keyboard Manager・Command Palette）の設定。各 `settings.json` は決めたキーだけを上書きし、変更時は PowerToys を再起動します。
- [`scripts/wox-settings.json`](scripts/wox-settings.json): macOS と Windows へ適用する Wox の設定。`~/.wox/wox-user/wox.db` はファイルごとには配布せず、決めたキーだけを上書きします。
- [`scripts/`](scripts/): セットアップスクリプトと、commit 時の hook が呼ぶスクリプト。chezmoi は配布しません。
- [`docs/`](docs/): 設計の理由（notes）と判断の記録（ADR）。一覧は [`docs/README.md`](docs/README.md)。
- [`DEVELOPMENT.md`](DEVELOPMENT.md): source を直す時の環境構築と、変更の確かめ方。

## 助けと貢献

個人の dotfiles のため、issue と pull request は受け付けていません。

## ライセンス

MIT。[`LICENSE`](LICENSE) を参照してください。
