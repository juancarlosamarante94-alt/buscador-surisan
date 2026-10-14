$ErrorActionPreference = "Stop"
$source = Split-Path -Parent $MyInvocation.MyCommand.Path
$installRoot = Join-Path $env:LOCALAPPDATA "Turnero Surisan"
$install = Join-Path $installRoot "app"
$stage = Join-Path $installRoot ("preparando_" + [Guid]::NewGuid().ToString("N"))
$backup = Join-Path $installRoot "respaldo_anterior"
$desktop = [Environment]::GetFolderPath("Desktop")

# Evita que PowerShell mantenga bloqueada la carpeta "app" por usarla como ubicacion actual.
Set-Location ([IO.Path]::GetTempPath())

function Stop-BuscadorAutosur {
    $deadline = (Get-Date).AddSeconds(20)
    do {
        $targets = @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
            $_.ProcessName -eq "Turnero Surisan" -or
            ($_.Path -and $_.Path.StartsWith($installRoot, [StringComparison]::OrdinalIgnoreCase))
        })
        if ($targets.Count -eq 0) { return }
        $targets | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 500
    } while ((Get-Date) -lt $deadline)

    throw "La aplicacion anterior no termino de cerrarse. Cerra Buscador Autosur y volve a intentar."
}

function Invoke-WithRetry {
    param(
        [Parameter(Mandatory=$true)][scriptblock]$Action,
        [Parameter(Mandatory=$true)][string]$Description,
        [int]$Attempts = 15
    )
    for ($attempt = 1; $attempt -le $Attempts; $attempt++) {
        try {
            & $Action
            return
        }
        catch {
            if ($attempt -eq $Attempts) {
                throw "$Description Windows mantuvo un archivo en uso despues de $Attempts intentos."
            }
            [GC]::Collect()
            [GC]::WaitForPendingFinalizers()
            Start-Sleep -Milliseconds 700
        }
    }
}

try {
    New-Item -ItemType Directory -Force -Path $installRoot | Out-Null
    Stop-BuscadorAutosur

    New-Item -ItemType Directory -Force -Path $stage | Out-Null
    Copy-Item -Force (Join-Path $source "feriados-2026.txt") (Join-Path $stage "feriados-2026.txt")
    Copy-Item -Force (Join-Path $source "icono_surisan.ico") (Join-Path $stage "icono_surisan.ico")
    Copy-Item -Force (Join-Path $source "lib\*.dll") $stage
    $sourceCode = (Get-Content -Raw -Encoding UTF8 (Join-Path $source "TurneroSurisan.cs")) + "`r`n" +
                  (Get-Content -Raw -Encoding UTF8 (Join-Path $source "Tools.cs")) + "`r`n" +
                  (Get-Content -Raw -Encoding UTF8 (Join-Path $source "ObjetivosCore.cs")) + "`r`n" +
                  (Get-Content -Raw -Encoding UTF8 (Join-Path $source "Objetivos.cs")) + "`r`n" +
                  (Get-Content -Raw -Encoding UTF8 (Join-Path $source "Actualizaciones.cs"))
    $stageExe = Join-Path $stage "Turnero Surisan.exe"
    $references = @("System.Windows.Forms", "System.Drawing", "System.Core", "System.Xml", "System.Xml.Linq", "System.IO.Compression", "System.IO.Compression.FileSystem", "System.Web.Extensions", "System.Security") +
                  @(Get-ChildItem (Join-Path $stage "*.dll") | ForEach-Object { $_.FullName })
    Add-Type -TypeDefinition $sourceCode -Language CSharp `
        -ReferencedAssemblies $references `
        -OutputAssembly $stageExe -OutputType WindowsApplication
    if (!(Test-Path $stageExe)) { throw "No se pudo generar la aplicacion nueva." }

    if (Test-Path $backup) {
        Invoke-WithRetry { Remove-Item -LiteralPath $backup -Recurse -Force } "No se pudo quitar el respaldo anterior."
    }
    if (Test-Path $install) {
        Invoke-WithRetry { Move-Item -LiteralPath $install -Destination $backup } "No se pudo reemplazar la instalacion anterior."
    }
    Invoke-WithRetry { Move-Item -LiteralPath $stage -Destination $install } "No se pudo activar la actualizacion."

    $exe = Join-Path $install "Turnero Surisan.exe"
    $icon = Join-Path $install "icono_surisan.ico"
    $shell = New-Object -ComObject WScript.Shell
    $shortcut = $shell.CreateShortcut((Join-Path $desktop "Turnero Surisan.lnk"))
    $shortcut.TargetPath = $exe
    $shortcut.WorkingDirectory = $install
    $shortcut.IconLocation = $icon
    $shortcut.Save()

    $legacyRoot = Join-Path $installRoot "versiones"
    if (Test-Path $legacyRoot) { Remove-Item $legacyRoot -Recurse -Force -ErrorAction SilentlyContinue }

    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show(
        "Turnero Surisan se instalo correctamente.`nSe conserva el historial, objetivos y acceso de actualizacion.",
        "Actualizacion completa") | Out-Null
    Start-Process $exe
}
catch {
    if ((!(Test-Path $install)) -and (Test-Path $backup)) {
        Move-Item -LiteralPath $backup -Destination $install -ErrorAction SilentlyContinue
    }
    if (Test-Path $stage) { Remove-Item $stage -Recurse -Force -ErrorAction SilentlyContinue }
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show(
        "No se pudo instalar el Buscador VIN.`n`n$($_.Exception.Message)",
        "Error de instalacion") | Out-Null
    exit 1
}
