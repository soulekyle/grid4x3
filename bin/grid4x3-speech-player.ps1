$ErrorActionPreference = 'Stop'

try {
    $wavePath = [Console]::In.ReadLine()
    if ([string]::IsNullOrWhiteSpace($wavePath)) {
        throw 'A WAV path is required on standard input.'
    }
    $wavePath = [System.IO.Path]::GetFullPath($wavePath)
    if ([System.IO.Path]::GetExtension($wavePath) -ne '.wav') {
        throw 'Playback input must be a WAV file.'
    }
    if (-not [System.IO.File]::Exists($wavePath)) {
        throw 'Playback WAV does not exist.'
    }

    $player = New-Object System.Media.SoundPlayer($wavePath)
    try {
        $player.Load()
        $player.PlaySync()
    }
    finally {
        $player.Dispose()
    }
}
catch {
    Write-Error "grid4x3 speech player: $($_.Exception.Message)"
    exit 1
}
