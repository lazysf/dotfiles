#Requires -Version 5.1
$ErrorActionPreference = 'Stop'

function Format-IdentifierWorkerArguments {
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

function Test-IdentifierFullyQualifiedPath {
    param([string]$PathValue)
    if (-not $PathValue) { return $false }
    if ([IO.Path].GetMethod('IsPathFullyQualified', [type[]]@([string]))) {
        return [IO.Path]::IsPathFullyQualified($PathValue)
    }
    return ($PathValue -match '^(?:[A-Za-z]:[\\/]|[\\/]{2}[^\\/]+[\\/]+[^\\/])')
}

try {
    # EOF では起動しない。controller が Job に所属させてから指示を送る。
    $stdinReader = [IO.StreamReader]::new([Console]::OpenStandardInput(), [Text.UTF8Encoding]::new($false, $true))
    $line = $stdinReader.ReadLine()
    if (-not $line) { exit 1 }
    # ISO-8601 や \/Date(...)\/ も文字列のまま読む。ConvertFrom-Json は 5.1 と 7.0〜7.4 で日付変換が入るため使わない。
    if ('System.Text.Json.JsonDocument' -as [type]) {
        $document = [System.Text.Json.JsonDocument]::Parse($line)
        try {
            $request = $document.RootElement
            $executable = $request.GetProperty('Executable').GetString()
            $workingDirectory = $request.GetProperty('WorkingDirectory').GetString()
            $arguments = $request.GetProperty('Arguments')
            if ($arguments.ValueKind -ne [System.Text.Json.JsonValueKind]::Array) { throw 'invalid arguments' }
            $argumentList = [string[]]@($arguments.EnumerateArray() | ForEach-Object {
                if ($_.ValueKind -ne [System.Text.Json.JsonValueKind]::String) { throw 'invalid argument' }
                $_.GetString()
            })
        } finally { $document.Dispose() }
    } else {
        Add-Type -AssemblyName System.Runtime.Serialization
        $jsonReader = [Runtime.Serialization.Json.JsonReaderWriterFactory]::CreateJsonReader([Text.Encoding]::UTF8.GetBytes($line), [Xml.XmlDictionaryReaderQuotas]::Max)
        try {
            $xml = [Xml.XmlDocument]::new()
            $xml.Load($jsonReader)
        } finally { $jsonReader.Close() }
        $rootNode = $xml.DocumentElement
        if (-not $rootNode -or $rootNode.GetAttribute('type') -ne 'object') { throw 'invalid request' }
        $exeNode = $rootNode['Executable']
        $wdNode = $rootNode['WorkingDirectory']
        $argsNode = $rootNode['Arguments']
        if (-not $exeNode -or $exeNode.GetAttribute('type') -ne 'string') { throw 'invalid executable' }
        if (-not $wdNode -or $wdNode.GetAttribute('type') -ne 'string') { throw 'invalid working directory' }
        if (-not $argsNode -or $argsNode.GetAttribute('type') -ne 'array') { throw 'invalid arguments' }
        $executable = $exeNode.InnerText
        $workingDirectory = $wdNode.InnerText
        $argumentList = [string[]]@(foreach ($item in $argsNode.ChildNodes) {
            if ($item.GetAttribute('type') -ne 'string') { throw 'invalid argument' }
            $item.InnerText
        })
    }
    if (-not (Test-IdentifierFullyQualifiedPath $executable) -or -not (Test-IdentifierFullyQualifiedPath $workingDirectory)) { exit 1 }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo.FileName = $executable
    $process.StartInfo.WorkingDirectory = $workingDirectory
    $process.StartInfo.UseShellExecute = $false
    $process.StartInfo.Arguments = Format-IdentifierWorkerArguments $argumentList
    $null = $process.Start()
    # この worker ごと controller の Job と期限で管理する。stream は byte のまま継承する。
    $process.WaitForExit()
    $code = $process.ExitCode
    $process.Dispose()
    exit $code
} catch { exit 1 }
