Set-StrictMode -Version Latest

function Get-XdDataFile {
    if (-not [string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
        return Join-Path $env:LOCALAPPDATA 'xd\aliases.json'
    }

    return Join-Path ([Environment]::GetFolderPath('UserProfile')) '.xd\aliases.json'
}

function Read-XdAliases {
    $aliases = [System.Collections.Specialized.OrderedDictionary]::new(
        [System.StringComparer]::OrdinalIgnoreCase
    )
    $dataFile = Get-XdDataFile

    if (-not (Test-Path -LiteralPath $dataFile -PathType Leaf)) {
        return $aliases
    }

    try {
        $content = Get-Content -LiteralPath $dataFile -Raw -ErrorAction Stop
        if ([string]::IsNullOrWhiteSpace($content)) {
            return $aliases
        }

        $savedAliases = ConvertFrom-Json -InputObject $content -ErrorAction Stop
        foreach ($property in $savedAliases.PSObject.Properties) {
            $aliases[$property.Name] = [string]$property.Value
        }
    }
    catch {
        throw "xd kayit dosyasi okunamadi: $dataFile`n$($_.Exception.Message)"
    }

    return $aliases
}

function Write-XdAliases {
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary] $Aliases
    )

    $dataFile = Get-XdDataFile
    $dataDirectory = Split-Path -Parent $dataFile
    New-Item -ItemType Directory -Path $dataDirectory -Force -ErrorAction Stop | Out-Null

    $serializable = [ordered]@{}
    foreach ($key in $Aliases.Keys) {
        $serializable[[string]$key] = [string]$Aliases[$key]
    }

    $json = ConvertTo-Json -InputObject $serializable -Depth 3
    $temporaryFile = "$dataFile.$PID.tmp"

    try {
        Set-Content -LiteralPath $temporaryFile -Value $json -Encoding UTF8 -ErrorAction Stop
        Move-Item -LiteralPath $temporaryFile -Destination $dataFile -Force -ErrorAction Stop
    }
    finally {
        if (Test-Path -LiteralPath $temporaryFile) {
            Remove-Item -LiteralPath $temporaryFile -Force -ErrorAction SilentlyContinue
        }
    }
}

function Resolve-XdAliasPath {
    param(
        [Parameter(Mandatory)]
        [ValidateNotNullOrEmpty()]
        [string] $Name
    )

    $aliases = Read-XdAliases
    if (-not $aliases.Contains($Name)) {
        throw "Kayit bulunamadi: $Name. Kayitlari gormek icin 'xd -list' yazin."
    }

    $destination = [string]$aliases[$Name]
    if (-not (Test-Path -LiteralPath $destination -PathType Container)) {
        throw "'$Name' icin kayitli klasor artik bulunamiyor: $destination"
    }

    return $destination
}

# Konumu cagiranin oturum durumunda degistirir. Set-Location modulun icinden
# cagrilsaydi konum gecmisi modulde kalirdi; boylece 'cd -' xd'nin gectigi
# klasorden geri doner, 'xd -' de cd ile gelinen klasorden.
function Set-XdCallerLocation {
    param(
        [Parameter(Mandatory)]
        [System.Management.Automation.SessionState] $SessionState,

        [Parameter(Mandatory)]
        [string] $Path,

        [switch] $Literal
    )

    $parameter = if ($Literal) { '-LiteralPath' } else { '-Path' }
    $scriptBlock = [scriptblock]::Create(
        "param(`$p) Microsoft.PowerShell.Management\Set-Location $parameter `$p -ErrorAction Stop"
    )

    try {
        $SessionState.InvokeCommand.InvokeScript($SessionState, $scriptBlock, @($Path)) | Out-Null
    }
    catch [System.Management.Automation.MethodInvocationException] {
        $inner = $_.Exception.InnerException
        if ($inner -is [System.Management.Automation.ActionPreferenceStopException] -and $inner.ErrorRecord) {
            throw $inner.ErrorRecord
        }
        throw $inner
    }
}

function Show-XdHelp {
    @'
Kullanim:
  xd <ad>                 Kayitli klasore git
  xd <yol>                Kayit yoksa cd gibi klasore git (xd .., xd C:\proje, xd -)
  xd -o <ad>              Kayitli klasoru Dosya Gezgini'nde ac
  xd -add <ad> <yol>      Yeni bir klasor adi kaydet veya guncelle
  xd -atf <ad>            Bulunulan klasoru kaydet (add this folder)
  xd -pwd <ad>            Bulunulan klasoru kaydet
  xd -remove <ad>         Kaydi sil
  xd -list                Tum kayitlari goster
  xd -help                Yardimi goster

Ornek:
  xd -add GDRS D:\Workspaces\EWARM_FS\GDRS_SERIE\GDRS
  xd -atf GDRS
  xd GDRS
  xd ..
  xd -o GDRS
'@
}

function xd {
    [CmdletBinding(DefaultParameterSetName = 'Go')]
    param(
        [Parameter(ParameterSetName = 'Go', Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Name,

        [Parameter(Mandatory, ParameterSetName = 'Open')]
        [Alias('o', 'open')]
        [ValidateNotNullOrEmpty()]
        [string] $OpenName,

        [Parameter(Mandatory, ParameterSetName = 'Add')]
        [Alias('add')]
        [ValidateNotNullOrEmpty()]
        [string] $AddName,

        [Parameter(Mandatory, ParameterSetName = 'Add', Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [Parameter(Mandatory, ParameterSetName = 'AddCurrent')]
        [Alias('atf', 'pwd')]
        [ValidateNotNullOrEmpty()]
        [string] $AddCurrentName,

        [Parameter(Mandatory, ParameterSetName = 'Remove')]
        [Alias('remove', 'rm')]
        [ValidateNotNullOrEmpty()]
        [string] $RemoveName,

        [Parameter(Mandatory, ParameterSetName = 'List')]
        [Alias('list', 'ls')]
        [switch] $ShowList,

        [Parameter(Mandatory, ParameterSetName = 'Help')]
        [Alias('help', 'h')]
        [switch] $ShowHelp
    )

    switch ($PSCmdlet.ParameterSetName) {
        'Add' {
            $resolvedPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
            if (-not (Test-Path -LiteralPath $resolvedPath -PathType Container)) {
                throw "Klasor bulunamadi: $resolvedPath"
            }

            $resolvedPath = (Resolve-Path -LiteralPath $resolvedPath -ErrorAction Stop).ProviderPath
            $aliases = Read-XdAliases
            $aliases[$AddName] = $resolvedPath
            Write-XdAliases -Aliases $aliases
            Write-Host "Kaydedildi: $AddName -> $resolvedPath"
            return
        }

        'AddCurrent' {
            $currentLocation = Get-Location
            if ($currentLocation.Provider.Name -ne 'FileSystem') {
                throw 'Bulunulan konum bir dosya sistemi klasoru degil.'
            }

            $resolvedPath = $currentLocation.ProviderPath
            $aliases = Read-XdAliases
            $aliases[$AddCurrentName] = $resolvedPath
            Write-XdAliases -Aliases $aliases
            Write-Host "Kaydedildi: $AddCurrentName -> $resolvedPath"
            return
        }

        'Remove' {
            $aliases = Read-XdAliases
            if (-not $aliases.Contains($RemoveName)) {
                throw "Kayit bulunamadi: $RemoveName"
            }

            $aliases.Remove($RemoveName)
            Write-XdAliases -Aliases $aliases
            Write-Host "Silindi: $RemoveName"
            return
        }

        'List' {
            $aliases = Read-XdAliases
            if ($aliases.Count -eq 0) {
                Write-Host 'Henuz kayitli klasor yok.'
                return
            }

            foreach ($key in $aliases.Keys) {
                [PSCustomObject]@{
                    Name = $key
                    Path = $aliases[$key]
                }
            }
            return
        }

        'Help' {
            Show-XdHelp
            return
        }

        'Open' {
            $destination = Resolve-XdAliasPath -Name $OpenName
            Invoke-Item -LiteralPath $destination
            Write-Host "Aciliyor: $destination"
            return
        }

        'Go' {
            if (-not $PSBoundParameters.ContainsKey('Name')) {
                Show-XdHelp
                return
            }

            # Once kayitli ad, yoksa cd gibi davran.
            if ((Read-XdAliases).Contains($Name)) {
                Set-XdCallerLocation -SessionState $PSCmdlet.SessionState -Path (Resolve-XdAliasPath -Name $Name) -Literal
                return
            }

            if ($Name -eq '-' -or $Name -eq '+') {
                if ($PSVersionTable.PSVersion -lt [version]'6.2') {
                    throw "'xd $Name' (konum gecmisi) PowerShell 6.2 veya uzerini gerektirir."
                }
                Set-XdCallerLocation -SessionState $PSCmdlet.SessionState -Path $Name
                return
            }

            if (-not (Test-Path -Path $Name -PathType Container)) {
                throw "Kayit veya klasor bulunamadi: $Name. Kayitlari gormek icin 'xd -list' yazin."
            }

            Set-XdCallerLocation -SessionState $PSCmdlet.SessionState -Path $Name
        }
    }
}

# Tab tamamlama: kayitli adlar, 'xd <...>' icin ayrica cd gibi klasorler.
function Get-XdNameCompletions {
    param([string] $WordToComplete)

    $word = $WordToComplete.Trim([char]39, [char]34)
    try {
        $aliases = Read-XdAliases
    }
    catch {
        return
    }

    foreach ($key in $aliases.Keys) {
        if ($key.StartsWith($word, [System.StringComparison]::OrdinalIgnoreCase)) {
            $text = if ($key -match '[\s''"`$;,(){}@#&|<>]') { "'" + ($key -replace "'", "''") + "'" } else { $key }
            [System.Management.Automation.CompletionResult]::new(
                $text, $key, 'ParameterValue', "$key -> $($aliases[$key])"
            )
        }
    }
}

$xdNameCompleter = {
    param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)
    Get-XdNameCompletions -WordToComplete $wordToComplete
}

$xdGoCompleter = {
    param($commandName, $parameterName, $wordToComplete, $commandAst, $fakeBoundParameters)

    $names = @(Get-XdNameCompletions -WordToComplete $wordToComplete)
    $names

    $seen = @{}
    foreach ($name in $names) { $seen[$name.CompletionText] = $true }

    # cd ile ayni klasor tamamlamasi (goreli yol, ~, tirnaklama dahil).
    [System.Management.Automation.CompletionCompleters]::CompleteFilename($wordToComplete) |
        Where-Object { $_.ResultType -eq 'ProviderContainer' -and -not $seen.ContainsKey($_.CompletionText) }
}

Register-ArgumentCompleter -CommandName xd -ParameterName Name -ScriptBlock $xdGoCompleter
foreach ($parameterName in 'OpenName', 'RemoveName', 'AddName', 'AddCurrentName') {
    Register-ArgumentCompleter -CommandName xd -ParameterName $parameterName -ScriptBlock $xdNameCompleter
}

Export-ModuleMember -Function xd
