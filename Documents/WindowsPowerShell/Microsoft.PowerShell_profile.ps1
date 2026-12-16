# The PowerShell 7 profile (Documents/PowerShell) includes this file.
# Keep it working on both Windows PowerShell 5.1 and PowerShell 7.

# -----------------------------
# Editors
# -----------------------------
$env:EDITOR = "nvim"
$env:CVSEDITOR = $env:EDITOR
$env:SVN_EDITOR = $env:EDITOR
$env:GIT_EDITOR = $env:EDITOR

# -----------------------------
# XDG Base Directory
# -----------------------------
$env:XDG_CACHE_HOME = if ($env:XDG_CACHE_HOME) { $env:XDG_CACHE_HOME } else { (Join-Path $HOME ".cache") }
$env:XDG_CONFIG_HOME = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { (Join-Path $HOME ".config") }
$env:XDG_DATA_HOME = if ($env:XDG_DATA_HOME) { $env:XDG_DATA_HOME } else { (Join-Path $HOME ".local/share") }
$env:XDG_STATE_HOME = if ($env:XDG_STATE_HOME) { $env:XDG_STATE_HOME } else { (Join-Path $HOME ".local/state") }

# -----------------------------
# yazi environment
# -----------------------------
$env:YAZI_FILE_ONE = "C:\Program Files\Git\usr\bin\file.exe"
$env:YAZI_CONFIG_HOME = Join-Path $HOME ".config/yazi"

# -----------------------------
# PSReadLine options (history / completion)
# -----------------------------
if (-not $global:ProfilePSReadLineOptionsRegistered) {
  Register-EngineEvent -SourceIdentifier PowerShell.OnIdle -MaxTriggerCount 1 -Action {
    try {
      Set-PSReadLineOption -HistoryNoDuplicates
      Set-PSReadLineOption -BellStyle None
      try {
        Set-PSReadLineOption -PredictionSource History
      } catch {
        # Ignore when the installed PSReadLine does not support prediction.
      }
    } catch {
      # Ignore when PSReadLine is unavailable in this host.
    }
  } | Out-Null
  $global:ProfilePSReadLineOptionsRegistered = $true
}

# -----------------------------
# Prompt (starship)
# -----------------------------
$starship = Get-Command -Name starship -CommandType Application -ErrorAction SilentlyContinue
if ($starship) {
  # Initialize starship prompt only when executable is available.
  Invoke-Expression (& $starship.Source init powershell --print-full-init | Out-String)
}

# -----------------------------
# zoxide
# -----------------------------
$zoxide = Get-Command -Name zoxide -CommandType Application -ErrorAction SilentlyContinue
if ($zoxide) {
  Invoke-Expression (& $zoxide.Source init powershell | Out-String)
}

# -----------------------------
# Aliases / wrappers
# -----------------------------
if (Get-Command eza -ErrorAction SilentlyContinue) {
  @("ls", "la", "ll", "lt") | ForEach-Object {
    Remove-Item -LiteralPath ("Alias:" + $_) -Force -ErrorAction SilentlyContinue
  }

  function ls {
    eza --icons --git @args
  }

  function la {
    eza --icons --git -la @args
  }

  function ll {
    eza --icons --git -l @args
  }

  function lt {
    eza --icons --git --tree @args
  }
}

if (Get-Command nvim -ErrorAction SilentlyContinue) {
  @("vi", "vim") | ForEach-Object {
    Remove-Item -LiteralPath ("Alias:" + $_) -Force -ErrorAction SilentlyContinue
  }

  Set-Alias -Name vi -Value nvim
  Set-Alias -Name vim -Value nvim
}

# -----------------------------
# yazi wrapper
# -----------------------------
if (Get-Command yazi -ErrorAction SilentlyContinue) {
  function y {
    param(
      [Parameter(ValueFromRemainingArguments = $true)]
      [string[]]$YaziArgs
    )

    $tmp = [System.IO.Path]::GetTempFileName()
    try {
      & yazi @YaziArgs --cwd-file="$tmp"
      if (Test-Path -LiteralPath $tmp) {
        $cwd = (Get-Content -Raw -LiteralPath $tmp).Trim()
        if ($cwd -and $cwd -ne (Get-Location).Path) {
          Set-Location -LiteralPath $cwd
        }
      }
    } finally {
      Remove-Item -LiteralPath $tmp -ErrorAction SilentlyContinue
    }
  }
}

# -----------------------------
# ghq + fzf
# -----------------------------
if ((Get-Command ghq -ErrorAction SilentlyContinue) -and (Get-Command fzf -ErrorAction SilentlyContinue)) {
  function g {
    $root = ghq root
    if (-not $root) {
      return
    }

    $src = ghq list | fzf
    if ($src) {
      $dest = Join-Path $root $src
      if (Test-Path -LiteralPath $dest) {
        Set-Location -LiteralPath $dest
      }
    }
  }
}

# -----------------------------
# Project template
# -----------------------------
function mkproj {
  $usage = "Usage: mkproj [--no-git] <name|path>"
  if ($args.Count -eq 1 -and ([string]$args[0] -ceq "-h" -or [string]$args[0] -ceq "--help")) {
    Write-Output $usage
    return
  }

  $initGit = $true
  $Target = $null
  foreach ($arg in $args) {
    $argStr = [string]$arg
    if ($argStr -ceq "--no-git") {
      $initGit = $false
    } else {
      if ($null -ne $Target -or [string]::IsNullOrWhiteSpace($argStr)) {
        throw $usage
      }
      $Target = $argStr
    }
  }

  if ($null -eq $Target) {
    throw $usage
  }

  $raw = $Target.TrimEnd('\', '/')
  $leafCheck = ($raw -split '[\\/]')[-1]
  if ([string]::IsNullOrWhiteSpace($raw) -or $raw -eq "~" -or $raw -match '^[A-Za-z]:(?![\\/])' -or [string]::IsNullOrWhiteSpace($leafCheck) -or $leafCheck -eq "." -or $leafCheck -eq "..") {
    throw "mkproj: invalid target: $Target"
  }

  $isPath = ($raw.IndexOfAny([char[]]@('\', '/')) -ge 0) -or [System.IO.Path]::IsPathRooted($raw)
  if (-not $isPath -and $raw.StartsWith("-")) {
    throw "mkproj: target name cannot start with '-' (use .\$raw for explicit path)"
  }

  $rawDest = if ($isPath) {
    $raw
  } else {
    [System.IO.Path]::Combine($HOME, "projects", $raw)
  }

  $provider = $null
  $drive = $null
  try {
    $dest = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($rawDest, [ref]$provider, [ref]$drive)
  } catch {
    throw "mkproj: invalid target path: $Target ($($_.Exception.Message))"
  }
  if ($null -eq $provider -or $provider.Name -ne "FileSystem") {
    throw "mkproj: target must be a FileSystem path: $Target"
  }

  $projectName = [System.IO.Path]::GetFileName($dest.TrimEnd('\', '/'))
  if ([string]::IsNullOrWhiteSpace($projectName)) {
    throw "mkproj: invalid project name in target: $Target"
  }

  $configHome = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { [System.IO.Path]::Combine($HOME, ".config") }
  $templateDir = [System.IO.Path]::Combine($configHome, "project-templates", "base")
  if (-not [System.IO.Directory]::Exists($templateDir)) {
    throw "mkproj: template directory not found: $templateDir"
  }

  if (Test-Path -LiteralPath $dest) {
    throw "mkproj: destination already exists: $dest"
  }

  $created = $false
  try {
    $null = [System.IO.Directory]::CreateDirectory($dest)
    $created = $true

    $templateRoot = [System.IO.Path]::GetFullPath($templateDir).TrimEnd('\', '/')
    foreach ($item in (Get-ChildItem -LiteralPath $templateRoot -Recurse -Force -ErrorAction Stop)) {
      $rel = $item.FullName.Substring($templateRoot.Length).TrimStart('\', '/')
      $targetPath = [System.IO.Path]::Combine($dest, $rel)
      if ($item.PSIsContainer) {
        $null = [System.IO.Directory]::CreateDirectory($targetPath)
      } else {
        $parentDir = [System.IO.Path]::GetDirectoryName($targetPath)
        if ($parentDir) {
          $null = [System.IO.Directory]::CreateDirectory($parentDir)
        }
        [System.IO.File]::Copy($item.FullName, $targetPath, $false)
      }
    }

    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    foreach ($relFile in @("README.md", "docs\spec.md")) {
      $filePath = [System.IO.Path]::Combine($dest, $relFile)
      if ([System.IO.File]::Exists($filePath)) {
        $content = [System.IO.File]::ReadAllText($filePath, $utf8NoBom)
        $updated = $content.Replace("{{PROJECT_NAME}}", $projectName)
        [System.IO.File]::WriteAllText($filePath, $updated, $utf8NoBom)
      }
    }
  } catch {
    if ($created -and [System.IO.Directory]::Exists($dest)) {
      Remove-Item -LiteralPath $dest -Recurse -Force -ErrorAction SilentlyContinue
    }
    throw "mkproj: failed to initialize project: $($_.Exception.Message)"
  }

  if ($initGit) {
    $git = Get-Command -Name git -CommandType Application -ErrorAction SilentlyContinue
    if (-not $git) {
      Write-Warning "mkproj: git not found; skipped git init and initial commits."
    } else {
      & {
        $ErrorActionPreference = "Continue"
        $PSNativeCommandUseErrorActionPreference = $false
        try {
          & $git.Source -C $dest init
          if ($LASTEXITCODE -ne 0) {
            Write-Warning "mkproj: git init failed; created directory without git repository."
            return
          }

          & $git.Source -C $dest commit --allow-empty -m "Initial commit"
          if ($LASTEXITCODE -ne 0) {
            Write-Warning 'mkproj: initial empty commit failed; run git commit --allow-empty -m "Initial commit" manually.'
            return
          }

          & $git.Source -C $dest add -A
          if ($LASTEXITCODE -ne 0) {
            Write-Warning "mkproj: git add failed; stage and commit template files manually."
            return
          }

          & $git.Source -C $dest diff --cached --quiet
          if ($LASTEXITCODE -eq 0) {
            return
          }
          if ($LASTEXITCODE -ne 1) {
            Write-Warning "mkproj: failed to check staged template files; commit manually."
            return
          }

          & $git.Source -C $dest commit -m "chore: add base project template"
          if ($LASTEXITCODE -ne 0) {
            Write-Warning 'mkproj: template commit failed; run git commit -m "chore: add base project template" manually.'
          }
        } catch {
          Write-Warning "mkproj: git initialization failed: $($_.Exception.Message)"
        }
      }
    }
  }

  Set-Location -LiteralPath $dest
}
