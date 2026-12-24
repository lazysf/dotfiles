# Windows 環境セットアップ (chezmoi 配布対象外。手動、または chezmoi apply の run_onchange_after_install-packages から実行)。
# 用途別 Install-*Stack ブロックで「何のためか」「他に何が依存か」を表す。
# 同じパッケージが複数ブロックに出てよい（既導入 skip で 2 重実行コストはほぼ無い）。
# 引数の machine profile は chezmoi の `.profile` と同じ値を取る。work では 1Password（会社管理の
# パスワード管理ツール想定）、Zotero（仕事環境では不要）、Parsec（会社のマシンを外から操作させない）、
# Steam（個人用途）、SolidCraft（個人用の 3D CAD）、Gemini、Antigravity、Antigravity CLI を入れない。
# profile は 引数 → chezmoi の設定ファイル → 選択 の順で決める。既定値を持たせないのは、指定漏れで
# 仕事のマシンに 1Password が入るのを防ぐため。
# 設定ファイルが無ければ選んだ profile を書いておく。chezmoi init の promptChoiceOnce がこれを見つけ、
# 同じ profile をもう一度聞かない。init は .chezmoi.toml.tmpl から設定ファイルを作り直す。
# 変数名を $Profile にしないのは、PowerShell の自動変数 $PROFILE と衝突するため。
#Requires -Version 5.1
param(
    [Parameter(Position = 0)]
    [ValidateSet('personal', 'work')]
    [string]$MachineProfile
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$chezmoiConfig = Join-Path $HOME '.config/chezmoi/chezmoi.toml'
if (-not $MachineProfile -and (Test-Path $chezmoiConfig)) {
    # .chezmoi.toml.tmpl が書く形の行だけを読む。TOML を解釈するわけではない。
    $match = Select-String -Path $chezmoiConfig -Pattern '^\s*profile = "(personal|work)"\s*$' | Select-Object -First 1
    if ($match) {
        $MachineProfile = $match.Matches[0].Groups[1].Value
    }
}
if (-not $MachineProfile) {
    if ([Console]::IsInputRedirected) {
        Write-Error 'Usage: setup.ps1 [personal|work]'
        exit 1
    }
    $choices = [System.Management.Automation.Host.ChoiceDescription[]]@('&personal', '&work')
    $index = $Host.UI.PromptForChoice('Machine profile', 'Machine profile を選んでください', $choices, -1)
    $MachineProfile = @('personal', 'work')[$index]
}
if (-not (Test-Path $chezmoiConfig)) {
    New-Item -ItemType Directory -Force -Path (Split-Path $chezmoiConfig) | Out-Null
    Set-Content -Path $chezmoiConfig -Encoding ascii -Value @('[data]', "  profile = `"$MachineProfile`"")
}

# winget (App Installer) は Windows 10/11 に標準同梱だが、無い環境では自動導入が脆いため手動導入を促す。
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Error 'winget が見つかりません。Microsoft Store の "App Installer" を導入してください: https://aka.ms/getwinget'
    exit 1
}

# Windows PowerShell 5.1 は既定の Restricted ではプロファイルを読まない。現在のユーザーだけ RemoteSigned にする。
# 利用者や管理者が既に決めた値（CurrentUser の設定、グループポリシー、AllSigned など）は変えない。
# このスクリプトは -ExecutionPolicy Bypass で起動されるので、Process スコープを含む Get-ExecutionPolicy では判定できない。
$policyUnset = (Get-ExecutionPolicy -Scope MachinePolicy) -eq 'Undefined' -and
    (Get-ExecutionPolicy -Scope UserPolicy) -eq 'Undefined' -and
    (Get-ExecutionPolicy -Scope CurrentUser) -eq 'Undefined' -and
    (Get-ExecutionPolicy -Scope LocalMachine) -in @('Restricted', 'Undefined')
if ($policyUnset) {
    Write-Host '==> 現在のユーザーの実行ポリシーを RemoteSigned にします'
    try {
        Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned -Force
    } catch {
        # グループポリシーが上書きしている時は、設定は保存されても効かず、エラーになる。
        Write-Warning "実行ポリシーを変更できませんでした: $($_.Exception.Message)"
    }
}

# winget list は ID も列に出るので、空白で区切られた ID 単位の一致で skip 判定する。
# 部分文字列だと Parsec.Parsec が Parsec.ParsecVDD の行に当たる。
# 表形式が改行で折れる可能性に備え Out-String で 1 文字列に潰す。
Write-Host '==> 既導入パッケージを照会します'
$installedList = (winget list --accept-source-agreements 2>$null | Out-String)

function Install-WingetPackage {
    param(
        [Parameter(Mandatory = $true)][string]$Id,
        [ValidateSet('winget', 'msstore')]
        [string]$Source = 'winget',
        # 省略時は winget の選択に任せる。
        [ValidateSet('machine', 'user')]
        [string]$Scope,
        # installer へそのまま渡す引数。manifest の既定の引数を置き換える。
        [string]$Override
    )
    if ($installedList -match "(?<!\S)$([regex]::Escape($Id))(?!\S)") {
        Write-Host "  - $Id (skip)"
        return
    }
    Write-Host "  + $Id"
    $scopeArgs = @()
    if ($Scope) {
        $scopeArgs = @('--scope', $Scope)
    }
    $overrideArgs = @()
    if ($Override) {
        $overrideArgs = @('--override', $Override)
    }
    winget install --id $Id --source $Source --exact @scopeArgs @overrideArgs --accept-package-agreements --accept-source-agreements --silent
    # $ErrorActionPreference='Stop' は native command (winget.exe) の非ゼロ exit を例外化しないため、明示確認する。
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "    winget install '$Id' が exit code $LASTEXITCODE で終了しました"
        return
    }
    # 同じ ID が後の stack にも出るので、照会結果へ足して 2 回目を skip させる。
    # 足さないと winget が既導入として非ゼロ exit を返し、上の警告が出る。
    $script:installedList += "`n$Id"
}

function Install-ShellStack {
    Write-Host '==> shell (プロンプト)'
    Install-WingetPackage Starship.Starship
    # 既定のシェルは OS 標準の Windows PowerShell 5.1 のまま。PowerShell 7 (pwsh) は並べて入れる。
    # pwsh から winget upgrade すると使用中の pwsh.exe を更新できないため、更新は 5.1 から行う。
    Install-WingetPackage Microsoft.PowerShell
}

function Install-ModernCliStack {
    Write-Host '==> modern CLI utilities (汎用)'
    Install-WingetPackage sharkdp.bat              # cat 代替
    Install-WingetPackage eza-community.eza        # ls 代替
    Install-WingetPackage junegunn.fzf             # 汎用ファジー検索 (PowerShell g() / fzf-lua)
    Install-WingetPackage BurntSushi.ripgrep.MSVC  # 高速 grep
    Install-WingetPackage sharkdp.fd               # 高速 find
    Install-WingetPackage jqlang.jq                # JSON parser
    Install-WingetPackage ajeetdsouza.zoxide       # cd 代替 (z コマンド)
}

function Install-GitStack {
    Write-Host '==> git workflow'
    Install-WingetPackage Git.Git
    Install-WingetPackage x-motemen.ghq
    Install-WingetPackage JesseDuffield.lazygit
    Install-WingetPackage j178.Prek      # pre-commit 互換 hook ランナー (Rust 製)
    Install-WingetPackage junegunn.fzf   # PowerShell profile の g() 関数 (ghq + fzf) で使用
}

function Install-NeovimStack {
    Write-Host '==> neovim (純粋テキストエディタ運用)'
    Install-WingetPackage Neovim.Neovim
    Install-WingetPackage tree-sitter.tree-sitter-cli   # nvim-treesitter main branch の parser ビルダ
}

function Install-YaziStack {
    Write-Host '==> yazi (terminal file manager) + プレビュー依存'
    Install-WingetPackage sxyazi.yazi
    Install-WingetPackage Gyan.FFmpeg                # 動画プレビュー
    Install-WingetPackage ImageMagick.ImageMagick    # 画像プレビュー
    Install-WingetPackage oschwartz10612.Poppler     # PDF プレビュー
    Install-WingetPackage 7zip.7zip                  # アーカイブプレビュー
    Install-WingetPackage jqlang.jq                  # 構造化データプレビュー
    Install-WingetPackage sharkdp.fd                 # ファイル検索連携
    Install-WingetPackage BurntSushi.ripgrep.MSVC    # grep 連携
    Install-WingetPackage junegunn.fzf               # ファジー連携
    Install-WingetPackage ajeetdsouza.zoxide         # cd 履歴連携
    Install-WingetPackage Git.Git                    # YAZI_FILE_ONE = Git 同梱の file.exe (PowerShell profile)
}

function Install-LanguageRuntimesStack {
    Write-Host '==> 言語ランタイム/版管理'
    Install-WingetPackage AuthorSoftware.NVMWindows    # Node.js
    Install-WingetPackage astral-sh.uv  # Python
}

function Install-DotnetStack {
    Write-Host '==> .NET'
    Install-WingetPackage Microsoft.DotNet.SDK.10
    Install-VcBuildTools
}

# winget list の ID では workload の有無が分からないので、vswhere で C++ のツールがあるかを見る。
# C++ workload 入りの Visual Studio が既にあれば、それで足りるので Build Tools は入れない。
function Install-VcBuildTools {
    $id = 'Microsoft.VisualStudio.BuildTools'
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (Test-Path $vswhere) {
        $found = & $vswhere -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
        if ($found) {
            Write-Host '  - C++ build tools (skip)'
            return
        }
    }
    # 入っている Build Tools に workload を足す処理は持たないので、手順を示す。
    if ($installedList -match "(?<!\S)$([regex]::Escape($id))(?!\S)") {
        Write-Warning "  $id はありますが C++ workload がありません。Visual Studio Installer で Desktop development with C++ を追加してください"
        return
    }
    # Native AOT の dotnet publish は、Windows では MSVC と Windows SDK でリンクするので、Build Tools が要る。
    # 引数:
    # - --add: Build Tools は workload を指定しないと C++ のツールが入らないので、C++ workload を足す。
    # - --includeRecommended: Native AOT は workload の既定の component (MSVC と Windows SDK) を求める。
    # - --wait --passive --norestart: --override は manifest の既定の引数を置き換えるので、ここで渡す。
    #   --passive は進み具合を出すだけで操作を求めない。--wait が無いと winget が終了を待てない。
    Install-WingetPackage $id -Override '--wait --passive --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'
}

function Install-DotfilesStack {
    Write-Host '==> dotfiles'
    Install-WingetPackage twpayne.chezmoi
}

function Install-PasswordStack {
    Write-Host '==> パスワード管理'
    Install-WingetPackage AgileBits.1Password
    Install-WingetPackage AgileBits.1Password.CLI
}

# winget で入れたコマンドは、この session の PATH に入らない。レジストリから読み直して op を見つける。
function Update-SessionPath {
    $machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machinePath;$userPath"
}

# CLI 連携が有効なら、op はアプリでサインインしているアカウントを返す。
function Test-OnePasswordCli {
    # PowerShell 5.1 は native command の stderr を ErrorRecord にし、Stop の下では例外にするため緩める。
    $ErrorActionPreference = 'Continue'
    if (-not (Get-Command op -ErrorAction SilentlyContinue)) {
        return $false
    }
    $json = (op account list --format=json 2>$null | Out-String)
    if ($LASTEXITCODE -ne 0 -or -not $json.Trim()) {
        return $false
    }
    # パイプで渡すと 5.1 は配列を 1 つのまとまりとして返し、空でも 1 件に数えるため -InputObject で渡す。
    $accounts = ConvertFrom-Json -InputObject $json
    return (@($accounts).Count -gt 0)
}

# 0 だけを設定済みとみなす。Windows の OpenSSH Authentication Agent が鍵の無い状態で答えると 1 になる。
function Test-OnePasswordAgent {
    $ErrorActionPreference = 'Continue'
    if (-not (Get-Command ssh-add -ErrorAction SilentlyContinue)) {
        return $false
    }
    ssh-add -l *> $null
    return ($LASTEXITCODE -eq 0)
}

# CLI 連携と SSH agent は 1Password のアプリの設定画面でしか有効にできないため、画面を開いて待つ。
# chezmoi apply から実行された時 (CHEZMOI=1) は、利用者が画面の前にいるとは限らないので待たない。
function Wait-OnePassword {
    if ($env:CHEZMOI -eq '1') {
        return
    }
    $opened = $false
    while ($true) {
        Update-SessionPath
        $missing = @()
        if (-not (Test-OnePasswordCli)) { $missing += 'CLI 連携' }
        if (-not (Test-OnePasswordAgent)) { $missing += 'SSH agent' }
        if ($missing.Count -eq 0) {
            Write-Host '  1Password は設定済みです'
            return
        }
        if ([Console]::IsInputRedirected) {
            Write-Warning "1Password の設定が済んでいません: $($missing -join ', ')"
            return
        }
        if (-not $opened) {
            try {
                Start-Process 'onepassword://settings/developers'
            } catch {
                Write-Warning '1Password の設定画面を開けませんでした。アプリから Settings > Developer を開いてください'
            }
            $opened = $true
            Write-Host '  1Password で次を設定してください'
            Write-Host '    - アカウントにサインインする'
            Write-Host '    - Security: Windows Hello を有効にする'
            Write-Host '    - Windows のサービス OpenSSH Authentication Agent が動いていれば止める'
            Write-Host '    - Developer: Integrate with 1Password CLI'
            Write-Host '    - Developer: Use the SSH Agent'
            Write-Host '    - General: Keep 1Password in the notification area'
        }
        Write-Host "  未設定: $($missing -join ', ')"
        Read-Host '  設定したら Enter を押してください (中断は Ctrl+C)' | Out-Null
    }
}

function Install-AiStack {
    Write-Host '==> AI ツール'
    Install-WingetPackage Anthropic.Claude
    Install-WingetPackage Anthropic.ClaudeCode
    if ($MachineProfile -eq 'personal') {
        Install-WingetPackage Google.Antigravity
        Install-WingetPackage Google.AntigravityCLI
        Install-WingetPackage Google.GeminiDesktop
    }
}

function Install-FontStack {
    Write-Host '==> フォント (Nerd Font)'
    Install-WingetPackage DEVCOM.JetBrainsMonoNerdFont
    # font-symbols-only-nerd-font は winget manifest 無し。
}

function Start-WoxAfterInstall {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA 'Wox\Wox.exe')
        (Join-Path $env:LOCALAPPDATA 'Wox\wox.exe')
        (Join-Path $env:LOCALAPPDATA 'Programs\Wox\Wox.exe')
        (Join-Path $env:LOCALAPPDATA 'Programs\Wox\wox.exe')
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\wox.exe')
        (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\wox-windows-amd64.exe')
    )
    $woxDir = Join-Path $env:LOCALAPPDATA 'Wox'
    if (Test-Path -LiteralPath $woxDir -PathType Container) {
        $appDirs = Get-ChildItem -LiteralPath $woxDir -Directory -Filter 'app-*' -ErrorAction SilentlyContinue |
            Sort-Object -Property Name -Descending
        foreach ($dir in $appDirs) {
            $candidates += (Join-Path $dir.FullName 'Wox.exe')
        }
    }
    if ($env:ProgramFiles) {
        $candidates += (Join-Path $env:ProgramFiles 'Wox\Wox.exe')
        $candidates += (Join-Path $env:ProgramFiles 'Wox\wox.exe')
    }
    $woxExe = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if (-not $woxExe) {
        Write-Warning '  Wox の実行ファイルが見つからないため初回起動をスキップしました'
        return
    }
    try {
        Start-Process -FilePath $woxExe
    } catch {
        Write-Warning "  Wox の初回起動に失敗しました: $($_.Exception.Message)"
    }
}

function Install-GuiUtilityStack {
    Write-Host '==> GUI ユーティリティ'
    $woxWasInstalled = $installedList -match '(?<!\S)Wox\.Wox(?!\S)'
    Install-WingetPackage Wox.Wox               # ランチャー
    if (-not $woxWasInstalled -and ($installedList -match '(?<!\S)Wox\.Wox(?!\S)')) {
        Start-WoxAfterInstall
    }
    # mos (macOS 専用) は Windows 非対応。
}

function Install-ResearchStack {
    Write-Host '==> 研究 / 文献管理'
    Install-WingetPackage DigitalScholar.Zotero
}

function Install-RemoteDesktopStack {
    Write-Host '==> リモートデスクトップ (host)'
    # host として使うので machine scope にする。user scope ではサインイン前の画面と UAC を操作できない。
    Install-WingetPackage Parsec.Parsec -Scope machine
    # 仮想ディスプレイ用のドライバ。manifest に scope の指定が無いので -Scope は付けない。
    Install-WingetPackage Parsec.ParsecVDD
    # Virtual Mouse 設定が使う USB ドライバ。物理マウスが無いと Windows がカーソルを消すため。
    Install-WingetPackage Parsec.ParsecVUD
}

function Install-GamingStack {
    Write-Host '==> ゲーム'
    Install-WingetPackage Valve.Steam
}

function Install-CadStack {
    Write-Host '==> 3D CAD'
    Install-WingetPackage bherbruck.SolidCraft
}

function Install-PeripheralStack {
    Write-Host '==> 周辺機器'
    Install-WingetPackage Logitech.GHUB
}

# 自動導入できない項目（VB-CABLE、DLsiteNest など）は途中のログに埋もれないよう、最後にまとめて案内する。
function Show-ManualTasks {
    if ($MachineProfile -ne 'personal') {
        return
    }
    $tasks = @()
    # VB-CABLE (仮想オーディオデバイス) は winget manifest も公式の silent 導入手段も無い。導入には管理者権限と再起動が要る。
    if (-not (Get-CimInstance Win32_SoundDevice -Filter "Name LIKE 'VB-Audio Virtual Cable%'")) {
        $tasks += [pscustomobject]@{
            Name  = 'VB-CABLE'
            Url   = 'https://vb-audio.com/Cable/'
            Steps = @(
                'https://vb-audio.com/Cable/ から Driver Pack の zip を取得して展開する'
                'VBCABLE_Setup_x64.exe を管理者として実行し、Install Driver を押す'
                '再起動する'
            )
        }
    }
    # DLsiteNest は winget manifest が無い。
    $dlsiteNestInstalled = (Test-Path 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\DLsiteNest') -or
        (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\DLsiteNest') -or
        (Test-Path -LiteralPath (Join-Path $env:ProgramFiles 'DLsiteNest'))
    if (-not $dlsiteNestInstalled) {
        $tasks += [pscustomobject]@{
            Name  = 'DLsiteNest'
            Url   = 'https://www.dlsite.com/home/guide/dlnest'
            Steps = @(
                'https://www.dlsite.com/home/guide/dlnest から Windows 版インストーラーを取得する'
                'インストーラーを実行して導入する'
            )
        }
    }
    if ($tasks.Count -eq 0) {
        return
    }
    Write-Host '==> 手動対応が必要'
    foreach ($task in $tasks) {
        Write-Host "  ! $($task.Name)"
        foreach ($step in $task.Steps) {
            Write-Host "    - $step"
        }
        # chezmoi apply から実行された時 (CHEZMOI=1) は、利用者が画面の前にいるとは限らないので開かない。
        if ($env:CHEZMOI -ne '1' -and $task.Url) {
            try {
                Start-Process $task.Url
            } catch {
                Write-Warning "ブラウザを開けませんでした: $($task.Url)"
            }
        }
    }
}

function Install-ImeStack {
    Write-Host '==> IME'
    Install-Meltype
}

# Meltype は winget manifest 無し。GitHub Releases から最新インストーラーを取得してサイレント実行する。
# 導入後の更新は Meltype の自動更新が担うため、既導入なら通信せず skip する。
function Install-Meltype {
    $meltypeExe = Join-Path $env:LOCALAPPDATA 'Programs\Meltype\Meltype.exe'
    if (Test-Path $meltypeExe) {
        Write-Host '  - Meltype (skip)'
        return
    }
    Write-Host '  + Meltype (GitHub Releases)'
    $headers = @{
        'User-Agent' = 'dotfiles-setup'
        Accept       = 'application/vnd.github+json'
    }
    $release = Invoke-RestMethod -Uri 'https://api.github.com/repos/yksr-melt/Meltype/releases/latest' -Headers $headers -TimeoutSec 30
    $asset = $release.assets | Where-Object { $_.name -match '^Meltype-[0-9A-Za-z._-]+-setup\.exe$' } | Select-Object -First 1
    if (-not $asset) {
        throw 'Meltype の最新リリースに setup.exe が見つかりません'
    }
    $downloadUrl = [string]$asset.browser_download_url
    if ($downloadUrl -notlike 'https://github.com/yksr-melt/Meltype/releases/download/*') {
        throw "想定外のダウンロード URL です: $downloadUrl"
    }
    $tempPath = Join-Path ([IO.Path]::GetTempPath()) "meltype-setup-$PID.exe"
    try {
        Invoke-WebRequest -Uri $downloadUrl -OutFile $tempPath -UseBasicParsing -TimeoutSec 180
        if ($asset.PSObject.Properties['digest'] -and [string]$asset.digest -match '^sha256:([0-9a-fA-F]{64})$') {
            $expected = $Matches[1].ToLowerInvariant()
            $actual = (Get-FileHash -LiteralPath $tempPath -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($actual -ne $expected) {
                throw "Meltype インストーラーの SHA-256 が一致しません (expected: $expected, actual: $actual)"
            }
        }
        # インストーラーが起動する Meltype は常駐し続けるため、子孫プロセスまで待つ Start-Process -Wait は使わない。
        $process = Start-Process -FilePath $tempPath -ArgumentList @('/SILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -PassThru
        # Windows PowerShell 5.1 は Handle を一度参照しないと終了後の ExitCode が $null になる。
        $null = $process.Handle
        $process.WaitForExit()
        if ($process.ExitCode -ne 0) {
            throw "Meltype インストーラーが exit code $($process.ExitCode) で終了しました"
        }
    } finally {
        if (Test-Path -LiteralPath $tempPath) {
            Remove-Item -LiteralPath $tempPath -Force -ErrorAction SilentlyContinue
        }
    }
}

Install-ShellStack
Install-ModernCliStack
Install-GitStack
Install-NeovimStack
Install-YaziStack
Install-LanguageRuntimesStack
Install-DotnetStack
Install-DotfilesStack
if ($MachineProfile -eq 'personal') {
    Install-PasswordStack
    Wait-OnePassword
}
Install-AiStack
Install-FontStack
Install-GuiUtilityStack
if ($MachineProfile -eq 'personal') {
    Install-ResearchStack
    Install-RemoteDesktopStack
    Install-GamingStack
    Install-CadStack
}
Install-PeripheralStack
Install-ImeStack
Show-ManualTasks

Write-Host '==> 完了しました'
