param(
    [switch]$SinInteraccion,
    [switch]$NoIniciar,
    [string]$DirectorioInstalacion = "",
    [string]$DirectorioEscritorio = ""
)
$ErrorActionPreference = "Stop"
$source = Split-Path -Parent $MyInvocation.MyCommand.Path
$installRoot = if ($DirectorioInstalacion) { [IO.Path]::GetFullPath($DirectorioInstalacion) } else { Join-Path $env:LOCALAPPDATA "Turnero Surisan" }
$desktop = if ($DirectorioEscritorio) { $DirectorioEscritorio } else { [Environment]::GetFolderPath("Desktop") }
$rootPrefix = $installRoot.TrimEnd('\') + '\'
$pointer = Join-Path $installRoot "instalacion-actual.txt"
$shortcutPath = Join-Path $desktop "Turnero Surisan.lnk"
$destination = $null
$activated = $false
Set-Location ([IO.Path]::GetTempPath())

function Stop-TurneroSurisan {
    $deadline = (Get-Date).AddSeconds(20)
    do {
        $targets = @(Get-Process -ErrorAction SilentlyContinue | Where-Object {
            $_.Id -ne $PID -and $_.Path -and
            $_.Path.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)
        })
        if ($targets.Count -eq 0) { return }
        $targets | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 500
    } while ((Get-Date) -lt $deadline)
    throw "La aplicacion anterior no termino de cerrarse. Cerra Surisan y volve a intentar."
}

try {
    New-Item -ItemType Directory -Force -Path $installRoot | Out-Null
    New-Item -ItemType Directory -Force -Path $desktop | Out-Null
    Stop-TurneroSurisan
    $shell = New-Object -ComObject WScript.Shell
    # Business history, goals and credentials remain in installRoot/datos.
    # Do not copy, migrate, delete or overwrite that directory during upgrades.
    $sourceFiles = @("TurneroSurisan.cs","Tools.cs","ObjetivosCore.cs","Objetivos.cs","Actualizaciones.cs","GeneralCore.cs","GeneralPage.cs","AgendaCore.cs","AgendaImport.cs","AgendaPrint.cs","AgendaPage.cs","AgendaUi.cs")
    $sourceCode = ($sourceFiles | ForEach-Object { Get-Content -Raw -Encoding UTF8 (Join-Path $source $_) }) -join [Environment]::NewLine
    $version = [regex]::Match($sourceCode, 'AppVersion="([0-9.]+)"').Groups[1].Value
    if (!$version) { throw "No se encontro la version del programa." }
    # Build in its final, unique directory. No old directory is renamed or
    # removed, and DLLs loaded by the compiler do not need to be moved either.
    $destination = Join-Path (Join-Path $installRoot "versiones") ("v" + $version + "_" + (Get-Date -Format "yyyyMMddHHmmssfff") + "_" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    Copy-Item -LiteralPath (Join-Path $source "icono_surisan.ico") -Destination $destination
    Copy-Item -LiteralPath (Join-Path $source "feriados-2026.txt") -Destination $destination
    Copy-Item -Path (Join-Path $source "lib\*.dll") -Destination $destination
    $exe = Join-Path $destination "Turnero Surisan.exe"
    $references = @("System.Windows.Forms", "System.Drawing", "System.Core", "System.Xml", "System.Xml.Linq", "System.IO.Compression", "System.IO.Compression.FileSystem", "System.Web.Extensions", "System.Security", "System.Data") +
                  @(Get-ChildItem (Join-Path $destination "*.dll") | ForEach-Object FullName)
    Add-Type -TypeDefinition $sourceCode -Language CSharp -ReferencedAssemblies $references -OutputAssembly $exe -OutputType WindowsApplication
    if (!(Test-Path -LiteralPath $exe)) { throw "No se pudo generar la aplicacion nueva." }
    $shortcut = $shell.CreateShortcut($shortcutPath)
    $shortcut.TargetPath = $exe
    $shortcut.WorkingDirectory = $destination
    $shortcut.IconLocation = Join-Path $destination "icono_surisan.ico"
    $shortcut.Save()
    $activated = $true
    # The shortcut remains the authority if writing this recovery pointer fails.
    try { [IO.File]::WriteAllText($pointer, $destination, [Text.Encoding]::UTF8) }
    catch { Write-Warning "La app quedo instalada; no se pudo guardar el indicador de recuperacion." }
    if (!$SinInteraccion) {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show(
            ("Surisan se actualizo correctamente." + [Environment]::NewLine + "Se conservaron el historial, los objetivos y el mismo acceso directo."),
            "Actualizacion completa") | Out-Null
    }
    if (!$NoIniciar) { Start-Process -FilePath $exe -WorkingDirectory $destination }
    Write-Output "Instalacion completada."
}
catch {
    $detail = $_.Exception.Message
    # Failed preparation leaves the original shortcut and installation intact.
    if (!$activated -and $destination -and (Test-Path -LiteralPath $destination)) {
        Remove-Item -LiteralPath $destination -Recurse -Force -ErrorAction SilentlyContinue
    }
    if ($SinInteraccion) { Write-Error ("No se pudo instalar Surisan: " + $detail) -ErrorAction Continue }
    else {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show(("No se pudo instalar Surisan." + [Environment]::NewLine + $detail), "Error de instalacion") | Out-Null
    }
    exit 1
}


