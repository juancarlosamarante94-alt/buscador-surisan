$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$releaseZip = Join-Path $repoRoot 'Turnero_Surisan_Actualizacion.zip'
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('SurisanInstallerTest_' + [Guid]::NewGuid().ToString('N'))
$unpacked = Join-Path $fixture 'zip-extraido'
Expand-Archive -LiteralPath $releaseZip -DestinationPath $unpacked
$package = Join-Path $unpacked 'Turnero_Surisan'
$installer = Join-Path $package 'Instalar.ps1'
$smokeDir = Join-Path $fixture 'proceso-aislado'
New-Item -ItemType Directory -Path $smokeDir | Out-Null
Copy-Item -LiteralPath (Join-Path $repoRoot 'InstalledSmoke.exe') -Destination $smokeDir
[xml]$manifest = Get-Content -Raw -LiteralPath (Join-Path $package 'paquete.xml')
$version = [string]$manifest.SurisanPackage.version
# Reproduce Windows marking downloaded ZIP contents as coming from Internet.
foreach ($file in @($manifest.SurisanPackage.File)) {
    $name = [string]$file.name
    $relative = if ([IO.Path]::GetExtension($name) -eq '.dll') { 'lib\' + $name } else { $name }
    Set-Content -LiteralPath (Join-Path $package $relative) -Stream Zone.Identifier -Value "[ZoneTransfer]`r`nZoneId=3"
}
$root = Join-Path $fixture 'Turnero Surisan'
$desktop = Join-Path $fixture 'Desktop'
$old = Join-Path $root 'app'
$datos = Join-Path $root 'datos'
$locks = @()
function Assert($condition,[string]$message) { if (!$condition) { throw $message } }
function Run-Installer([string]$script,[string]$target,[string]$links,[bool]$success) {
    $previousPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $output = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script -SinInteraccion -NoIniciar -DirectorioInstalacion $target -DirectorioEscritorio $links 2>&1
    $result = $LASTEXITCODE
    $ErrorActionPreference = $previousPreference
    $script:lastInstallOutput = ($output | Out-String)
    Write-Output $script:lastInstallOutput
    if ($success) { Assert ($result -eq 0) 'El instalador devolvio error' }
    else { Assert ($result -ne 0) 'Se esperaba fallo de preparacion' }
}
function Test-Installed([string]$exe) {
    Push-Location $smokeDir
    try {
        & (Join-Path $smokeDir 'InstalledSmoke.exe') $exe $version
        Assert ($LASTEXITCODE -eq 0) 'Falla el programa instalado en proceso aislado'
    } finally { Pop-Location }
    $directory = Split-Path -Parent $exe
    foreach ($file in @($manifest.SurisanPackage.File)) {
        Assert ((Get-FileHash -LiteralPath (Join-Path $directory ([string]$file.name))).Hash -eq [string]$file.sha256) ('Archivo instalado incorrecto: ' + $file.name)
        Assert (!(Get-Item -LiteralPath (Join-Path $directory ([string]$file.name)) -Stream Zone.Identifier -ErrorAction SilentlyContinue)) 'La copia instalada sigue marcada como descarga bloqueada'
    }
}
function Read-Active {
    $shell = New-Object -ComObject WScript.Shell
    return $shell.CreateShortcut((Join-Path $desktop 'Turnero Surisan.lnk'))
}
function Check-Data {
    Assert ((Get-FileHash -LiteralPath (Join-Path $root 'agenda-config.xml')).Hash -eq $configHash) 'Se modifico la configuracion de agenda'
    foreach ($name in $expected.Keys) {
        Assert ((Get-FileHash -LiteralPath (Join-Path $datos $name)).Hash -eq $expected[$name]) ('Se modificaron datos: ' + $name)
    }
}
try {
    New-Item -ItemType Directory -Force -Path $old,$datos,$desktop | Out-Null
    $rootExe = Join-Path $root 'Turnero Surisan.exe'
    $oldExe = Join-Path $old 'Turnero Surisan.exe'
    Copy-Item -LiteralPath (Join-Path $package 'Turnero Surisan.exe') -Destination $rootExe
    Copy-Item -LiteralPath $rootExe -Destination $oldExe
    # Synthetic history, settings and credentials only.
    $expected = @{}
    foreach ($name in @('objetivos.xml','github-access.bin','calendario.xml')) {
        [IO.File]::WriteAllText((Join-Path $datos $name), 'SYNTHETIC_' + $name)
        $expected[$name] = (Get-FileHash -LiteralPath (Join-Path $datos $name)).Hash
    }
    [IO.File]::WriteAllText((Join-Path $root 'agenda-config.xml'),'<AgendaConfig folder="T:\DEMO\surisan" actor="DEMO" />')
    $configHash = (Get-FileHash -LiteralPath (Join-Path $root 'agenda-config.xml')).Hash
    $locks += [IO.File]::Open($rootExe,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    $locks += [IO.File]::Open($oldExe,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    $blocked = $false
    try { $handle = [IO.File]::Open($rootExe,[IO.FileMode]::Create,[IO.FileAccess]::Write,[IO.FileShare]::None);$handle.Dispose() } catch { $blocked = $true }
    Assert $blocked 'No se reprodujo ejecutable bloqueado'
    Write-Output 'OK acceso denegado al reemplazar ejecutable antiguo en raiz, como en el error informado'
    Run-Installer $installer $root $desktop $true
    $first = Read-Active
    $firstDirectory = Split-Path -Parent $first.TargetPath
    Assert (Test-Path -LiteralPath $first.TargetPath) 'Falta ejecutable nuevo'
    Assert ($firstDirectory -ne $root -and $firstDirectory -ne $old) 'Reutiliza carpeta bloqueada'
    Assert ($first.WorkingDirectory -eq $firstDirectory) 'Acceso directo sin directorio de trabajo'
    Assert (Test-Path -LiteralPath (Join-Path $firstDirectory 'feriados-2026.txt')) 'Falta calendario'
    Assert ((Test-Path -LiteralPath $rootExe) -and (Test-Path -LiteralPath $oldExe)) 'Se altero una instalacion anterior'
    Check-Data
    Test-Installed $first.TargetPath
    Write-Output 'OK instala con ejecutables bloqueados en raiz y app; conserva historial, objetivos y acceso de GitHub'
    $locks += [IO.File]::Open($first.TargetPath,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    Run-Installer $installer $root $desktop $true
    $second = Read-Active
    $secondDirectory = Split-Path -Parent $second.TargetPath
    Assert ($secondDirectory -ne $firstDirectory) 'Reutiliza version bloqueada'
    Check-Data
    Assert ((Get-Content -Raw -LiteralPath (Join-Path $root 'instalacion-actual.txt')).Trim() -eq $secondDirectory) 'Indicador de version incorrecto'
    Write-Output 'OK actualizacion sucesiva con anteriores bloqueadas; mismo acceso directo y datos intactos'
    $brokenSource = Join-Path $fixture 'broken-source'
    Copy-Item -LiteralPath $package -Destination $brokenSource -Recurse
    Remove-Item -LiteralPath (Join-Path $brokenSource 'lib/UglyToad.PdfPig.dll')
    Run-Installer (Join-Path $brokenSource 'Instalar.ps1') $root $desktop $false
    Assert ($script:lastInstallOutput.Contains('UglyToad.PdfPig.dll')) 'No identifica la DLL faltante'
    Assert ((Read-Active).TargetPath -eq $second.TargetPath) 'Fallo cambio el acceso directo activo'
    Check-Data
    Write-Output 'OK paquete sin PdfPig detectado antes de instalar; conserva version activa, acceso directo, agenda y objetivos'
    Copy-Item -LiteralPath (Join-Path $package 'lib/UglyToad.PdfPig.dll') -Destination (Join-Path $brokenSource 'lib/UglyToad.PdfPig.dll')
    [IO.File]::WriteAllText((Join-Path $brokenSource 'lib/UglyToad.PdfPig.dll'),'DLL INCOMPLETA DEMO')
    Run-Installer (Join-Path $brokenSource 'Instalar.ps1') $root $desktop $false
    Assert ((Read-Active).TargetPath -eq $second.TargetPath) 'Paquete alterado cambio instalacion activa'
    Check-Data
    Remove-Item -LiteralPath (Join-Path $brokenSource 'paquete.xml')
    Run-Installer (Join-Path $brokenSource 'Instalar.ps1') $root $desktop $false
    Assert ($script:lastInstallOutput.Contains('Source code')) 'No explica que se necesita el ZIP de release'
    Assert ((Read-Active).TargetPath -eq $second.TargetPath) 'Source code cambio instalacion activa'
    Check-Data
    Write-Output 'OK rechaza DLL alterada y paquete Source code sin tocar instalacion anterior'
    # Source files are not needed to install: reproduce PCs without compiler dependencies.
    Get-ChildItem -LiteralPath $package -Filter '*.cs' -Recurse | Remove-Item

    $freshRoot = Join-Path $fixture 'fresh'
    $freshDesktop = Join-Path $fixture 'fresh-desktop'
    Run-Installer $installer $freshRoot $freshDesktop $true
    $shell = New-Object -ComObject WScript.Shell
    $fresh = $shell.CreateShortcut((Join-Path $freshDesktop 'Turnero Surisan.lnk'))
    Assert (Test-Path -LiteralPath $fresh.TargetPath) 'Falla primera instalacion'
    Assert (!(Test-Path -LiteralPath (Join-Path $freshRoot 'datos'))) 'La instalacion crea o pisa datos comerciales'
    Test-Installed $fresh.TargetPath
    Write-Output 'OK primera instalacion desde ZIP extraido, sin codigo fuente, compilacion local, version previa ni DAT'
    Write-Output 'Pruebas reales del instalador Surisan aprobadas.'
}
finally {
    foreach ($handle in $locks) { $handle.Dispose() }
    Remove-Item -LiteralPath $fixture -Recurse -Force -ErrorAction SilentlyContinue
}
exit 0

