#Requires -Version 5.1
if (-not ('IdentifierCheck.ProcessJob' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot 'IdentifierProcess.cs') -ErrorAction Stop }

# Windows PowerShell 5.1 には ProcessStartInfo.ArgumentList が無いため、CommandLineToArgvW の逆変換で組み立てる。
function Format-IdentifierArguments {
    param([string[]]$Arguments)
    if (-not $Arguments -or $Arguments.Count -eq 0) { return '' }
    $parts = foreach ($arg in $Arguments) {
        if ($arg.Length -gt 0 -and $arg -notmatch '[\s"]') {
            $arg
            continue
        }
        $builder = [Text.StringBuilder]::new('"')
        $slashes = 0
        foreach ($character in $arg.ToCharArray()) {
            if ($character -eq '\') {
                $slashes++
            } elseif ($character -eq '"') {
                $null = $builder.Append('\', $slashes * 2 + 1).Append('"')
                $slashes = 0
            } else {
                if ($slashes -gt 0) { $null = $builder.Append('\', $slashes); $slashes = 0 }
                $null = $builder.Append($character)
            }
        }
        if ($slashes -gt 0) { $null = $builder.Append('\', $slashes * 2) }
        $builder.Append('"').ToString()
    }
    return ($parts -join ' ')
}

function Invoke-IdentifierProcess {
    param([string]$Executable, [string[]]$Arguments, [string]$WorkingDirectory, [int]$TimeoutMilliseconds = 30000)
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $job = [IdentifierCheck.ProcessJob]::new()
    $process = [Diagnostics.Process]::new()
    $started = $false
    $assigned = $false
    $stdout = [IO.MemoryStream]::new()
    $stderr = [IO.MemoryStream]::new()
    try {
        $shellName = if ($PSVersionTable.PSEdition -eq 'Core') { 'pwsh.exe' } else { 'powershell.exe' }
        $process.StartInfo.FileName = Join-Path $PSHOME $shellName
        $process.StartInfo.WorkingDirectory = $WorkingDirectory
        $process.StartInfo.UseShellExecute = $false
        $process.StartInfo.CreateNoWindow = $true
        $process.StartInfo.RedirectStandardInput = $true
        $process.StartInfo.RedirectStandardOutput = $true
        $process.StartInfo.RedirectStandardError = $true
        $process.StartInfo.Arguments = Format-IdentifierArguments @('-NoProfile', '-NonInteractive', '-File', (Join-Path $PSScriptRoot 'identifier-worker.ps1'))
        $null = $process.Start()
        $started = $true
        $outTask = $process.StandardOutput.BaseStream.CopyToAsync($stdout)
        $errTask = $process.StandardError.BaseStream.CopyToAsync($stderr)
        $job.Assign($process)
        $assigned = $true
        $payload = (@{ Executable = $Executable; Arguments = @($Arguments); WorkingDirectory = $WorkingDirectory } | ConvertTo-Json -Compress) + "`n"
        $payloadBytes = [Text.Encoding]::UTF8.GetBytes($payload)
        $sendTask = $process.StandardInput.BaseStream.WriteAsync($payloadBytes, 0, $payloadBytes.Length)
        $remaining = [Math]::Max(0, $TimeoutMilliseconds - [int]$clock.ElapsedMilliseconds)
        if (-not $sendTask.Wait($remaining)) { throw 'worker instruction timeout' }
        $process.StandardInput.Close()
        $remaining = [Math]::Max(0, $TimeoutMilliseconds - [int]$clock.ElapsedMilliseconds)
        if (-not $process.WaitForExit($remaining)) { throw 'process timeout' }
        $remaining = [Math]::Max(0, $TimeoutMilliseconds - [int]$clock.ElapsedMilliseconds)
        if (-not [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($outTask, $errTask), $remaining)) { throw 'stream timeout' }
        if ($process.ExitCode -ne 0) { throw 'process failed' }
        return ,$stdout.ToArray()
    } finally {
        $cleanup = [Diagnostics.Stopwatch]::StartNew()
        try {
            if ($started -and -not $assigned -and -not $process.HasExited) {
                if ($PSVersionTable.PSEdition -eq 'Core') { $process.Kill($true) } else { $process.Kill() }
                if (-not $process.WaitForExit(5000)) { throw 'worker cleanup timeout' }
            }
        } finally {
            try {
                $remaining = [Math]::Max(0, 5000 - [int]$cleanup.ElapsedMilliseconds)
                $job.Stop($remaining)
                if ($started) {
                    $remaining = [Math]::Max(0, 5000 - [int]$cleanup.ElapsedMilliseconds)
                    if (-not [Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($outTask, $errTask), $remaining)) { throw 'stream cleanup timeout' }
                }
            } finally {
                $job.Dispose()
                $process.Dispose()
                $stdout.Dispose()
                $stderr.Dispose()
            }
        }
    }
}
