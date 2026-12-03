$ErrorActionPreference = 'Stop'

$testRoot = Join-Path ([System.IO.Path]::GetTempPath()) "xd-tests-$PID"
$testLocalAppData = Join-Path $testRoot 'data'
$destination = Join-Path $testRoot 'destination'
$originalLocalAppData = $env:LOCALAPPDATA
$originalLocation = Get-Location

try {
    New-Item -ItemType Directory -Path $destination -Force | Out-Null
    $env:LOCALAPPDATA = $testLocalAppData
    Import-Module (Join-Path (Split-Path $PSScriptRoot -Parent) 'xd.psd1') -Force

    xd -add GDRS $destination

    $dataFile = Join-Path $testLocalAppData 'xd\aliases.json'
    if (-not (Test-Path -LiteralPath $dataFile -PathType Leaf)) {
        throw 'Kayit dosyasi olusturulmadi.'
    }

    xd gdrs
    if ((Get-Location).Path -ne (Resolve-Path -LiteralPath $destination).ProviderPath) {
        throw 'xd kayitli klasore gecemedi.'
    }

    $listed = @(xd -list)
    if ($listed.Count -ne 1 -or $listed[0].Name -ne 'GDRS') {
        throw 'xd -list beklenen kaydi dondurmedi.'
    }

    Set-Location -LiteralPath $destination
    xd -atf GDMP
    xd -pwd GDMP2

    Set-Location -LiteralPath $originalLocation
    xd gdmp
    if ((Get-Location).Path -ne (Resolve-Path -LiteralPath $destination).ProviderPath) {
        throw 'xd -atf bulunulan klasoru kaydedemedi.'
    }

    Set-Location -LiteralPath $originalLocation
    xd gdmp2
    if ((Get-Location).Path -ne (Resolve-Path -LiteralPath $destination).ProviderPath) {
        throw 'xd -pwd bulunulan klasoru kaydedemedi.'
    }

    $openFailed = $false
    try {
        xd -o kayitli-olmayan-ad
    }
    catch {
        $openFailed = $true
    }
    if (-not $openFailed) {
        throw 'xd -o bilinmeyen kayit icin hata vermedi.'
    }

    # Kayit yoksa cd gibi davranir
    $child = Join-Path $destination 'alt klasor'
    $sameName = Join-Path $destination 'gdrs'
    New-Item -ItemType Directory -Path $child, $sameName -Force | Out-Null
    $destinationPath = (Resolve-Path -LiteralPath $destination).ProviderPath

    Set-Location -LiteralPath $destination
    xd 'alt klasor'
    if ((Get-Location).Path -ne (Resolve-Path -LiteralPath $child).ProviderPath) {
        throw 'xd kayitsiz goreli klasore gecemedi.'
    }

    xd ..
    if ((Get-Location).Path -ne $destinationPath) {
        throw 'xd .. ust klasore gecemedi.'
    }

    Set-Location -LiteralPath $originalLocation
    xd $child
    if ((Get-Location).Path -ne (Resolve-Path -LiteralPath $child).ProviderPath) {
        throw 'xd kayitsiz tam yola gecemedi.'
    }

    # Ayni adli alt klasor varken kayit once gelir
    Set-Location -LiteralPath $destination
    xd gdrs
    if ((Get-Location).Path -ne $destinationPath) {
        throw 'xd kayitli adi ayni adli alt klasore tercih etmedi.'
    }

    $goFailed = $false
    try {
        xd kayitli-olmayan-ad
    }
    catch {
        $goFailed = $true
    }
    if (-not $goFailed) {
        throw 'xd bilinmeyen kayit/klasor icin hata vermedi.'
    }

    if (-not ((xd) -join "`n").StartsWith('Kullanim:')) {
        throw 'Argumansiz xd yardimi gostermedi.'
    }

    # cd - xd'nin gectigi klasorden geri doner, xd - de cd ile gelinenden
    if ($PSVersionTable.PSVersion -ge [version]'6.2') {
        Set-Location -LiteralPath $originalLocation
        xd gdrs
        Set-Location -
        if ((Get-Location).Path -ne $originalLocation.Path) {
            throw "cd - xd'nin gectigi klasorden geri donmedi."
        }

        Set-Location -LiteralPath $child
        xd -
        if ((Get-Location).Path -ne $originalLocation.Path) {
            throw 'xd - onceki klasore donmedi.'
        }
    }

    # Tab tamamlama: kayitli adlar ve klasorler
    Set-Location -LiteralPath $destination
    $completions = @((TabExpansion2 -inputScript 'xd g' -cursorColumn 4).CompletionMatches.CompletionText)
    if ($completions -notcontains 'GDRS' -or $completions -notcontains 'GDMP') {
        throw "xd tamamlama kayitli adlari onermedi: $($completions -join ', ')"
    }
    if (-not ($completions | Where-Object { $_ -like '*gdrs' -and $_ -ne 'GDRS' })) {
        throw "xd tamamlama klasorleri onermedi: $($completions -join ', ')"
    }

    $completions = @((TabExpansion2 -inputScript 'xd al' -cursorColumn 5).CompletionMatches.CompletionText)
    if (-not ($completions | Where-Object { $_ -like '*alt klasor*' })) {
        throw "xd tamamlama bosluklu klasoru onermedi: $($completions -join ', ')"
    }

    $completions = @((TabExpansion2 -inputScript 'xd -o g' -cursorColumn 7).CompletionMatches.CompletionText)
    if ($completions -notcontains 'GDRS' -or ($completions | Where-Object { $_ -like '*\*' })) {
        throw "xd -o tamamlama yalnizca kayitli adlari onermeli: $($completions -join ', ')"
    }

    Set-Location -LiteralPath $originalLocation

    xd -remove gdmp
    xd -remove gdmp2

    xd -remove gdrs
    if (@(xd -list).Count -ne 0) {
        throw 'xd -remove kaydi silemedi.'
    }

    Write-Host 'Tum xd testleri basarili.' -ForegroundColor Green
}
finally {
    Set-Location $originalLocation
    $env:LOCALAPPDATA = $originalLocalAppData
    Remove-Module xd -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force
    }
}
