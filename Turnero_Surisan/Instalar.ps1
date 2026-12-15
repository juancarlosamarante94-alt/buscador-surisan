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

function Read-VerifiedPackage {
    $manifestPath = Join-Path $source 'paquete.xml'
    if (!(Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw 'El paquete esta incompleto. Descarga Turnero_Surisan_Actualizacion.zip desde la release y extrae todo el ZIP en una carpeta nueva. No uses Source code ni mezcles versiones.'
    }
    [xml]$manifest = [IO.File]::ReadAllText($manifestPath)
    if ($manifest.DocumentElement.Name -ne 'SurisanPackage' -or $manifest.SurisanPackage.schema -ne '1' -or $manifest.SurisanPackage.version -notmatch '^\d+\.\d+\.\d+$') {
        throw 'El paquete no corresponde a una version instalable de Surisan.'
    }
    $files = @($manifest.SurisanPackage.File)
    $required = @('Turnero Surisan.exe','UglyToad.PdfPig.dll','UglyToad.PdfPig.Core.dll','UglyToad.PdfPig.Fonts.dll','UglyToad.PdfPig.Tokens.dll','UglyToad.PdfPig.Tokenization.dll','ExcelDataReader.dll','icono_surisan.ico','feriados-2026.txt')
    $names = @{}
    foreach ($file in $files) {
        $name = [string]$file.name
        if (!$name -or $name -match '[\\/:]' -or $name -in @('.','..') -or $names.ContainsKey($name) -or [string]$file.sha256 -notmatch '^[a-fA-F0-9]{64}$') {
            throw 'El listado de archivos del paquete es invalido.'
        }
        $names[$name] = $true
        $relative = if ([IO.Path]::GetExtension($name) -eq '.dll') { 'lib\' + $name } else { $name }
        $path = Join-Path $source $relative
        if (!(Test-Path -LiteralPath $path -PathType Leaf)) {
            throw ('Falta el archivo ' + $relative + '. Extrae completo el ZIP de actualizacion en una carpeta nueva.')
        }
        if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne [string]$file.sha256) {
            throw ('El archivo ' + $relative + ' no coincide con esta version. Descarga y extrae nuevamente el ZIP completo, sin mezclar carpetas anteriores.')
        }
    }
    foreach ($name in $required) {
        if (!$names.ContainsKey($name)) { throw ('El paquete no incluye una dependencia requerida: ' + $name) }
    }
    [Reflection.AssemblyName]::GetAssemblyName((Join-Path $source 'Turnero Surisan.exe')) | Out-Null
    return $manifest
}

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
    # Verify the complete release before stopping or touching an existing installation.
    $packageManifest = Read-VerifiedPackage
    $version = [string]$packageManifest.SurisanPackage.version
    New-Item -ItemType Directory -Force -Path $installRoot | Out-Null
    New-Item -ItemType Directory -Force -Path $desktop | Out-Null
    Stop-TurneroSurisan
    $shell = New-Object -ComObject WScript.Shell
    # Business history, goals and credentials remain in installRoot/datos.
    # Do not copy, migrate, delete or overwrite that directory during upgrades.
    # Install the executable built and tested on Windows by GitHub Actions.
    # Never compile source code or resolve compiler references on the user's PC.
    $destination = Join-Path (Join-Path $installRoot "versiones") ("v" + $version + "_" + (Get-Date -Format "yyyyMMddHHmmssfff") + "_" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    foreach ($file in @($packageManifest.SurisanPackage.File)) {
        $name = [string]$file.name
        $relative = if ([IO.Path]::GetExtension($name) -eq '.dll') { 'lib\' + $name } else { $name }
        $target = Join-Path $destination $name
        Copy-Item -LiteralPath (Join-Path $source $relative) -Destination $target
        if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne [string]$file.sha256) {
            throw ('No se pudo verificar el archivo instalado: ' + $name)
        }
        # Only the verified new copy is unblocked; previous files are untouched.
        Unblock-File -LiteralPath $target
    }
    Copy-Item -LiteralPath (Join-Path $source 'paquete.xml') -Destination $destination
    $exe = Join-Path $destination "Turnero Surisan.exe"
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


