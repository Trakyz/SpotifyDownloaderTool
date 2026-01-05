# ===============================
# Spotify Downloader Tool
# ===============================

Clear-Host
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# Base paths (dynamic, works in any folder)
$base = $PSScriptRoot
$bin  = Join-Path $base "bin"
$yt   = Join-Path $bin "yt-dlp.exe"
$ff   = Join-Path $bin "ffmpeg.exe"
$csv  = Join-Path $base "playlist.csv"
$out  = Join-Path $base "music"

# ---------- UTIL ----------
function Pause {
    Read-Host "Press ENTER to return to main menu"
}

function Ensure-Folders {
    New-Item -ItemType Directory -Path $bin -Force | Out-Null
    New-Item -ItemType Directory -Path $out -Force | Out-Null
}

# ---------- DEPENDENCIES ----------
function Install-YtDlp {
    if (Test-Path $yt) {
        Write-Host "yt-dlp already installed"
        return
    }

    Write-Host "Downloading yt-dlp..."
    Invoke-WebRequest `
        "https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp.exe" `
        -OutFile $yt

    Write-Host "yt-dlp ready"
}

function Install-Ffmpeg {
    if (Test-Path $ff) {
        Write-Host "ffmpeg already installed"
        return
    }

    Write-Host "Downloading ffmpeg..."
    $zip = Join-Path $bin "ffmpeg.zip"

    Invoke-WebRequest `
        "https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip" `
        -OutFile $zip

    Expand-Archive $zip $bin -Force

    $folder = Get-ChildItem $bin -Directory | Where-Object { $_.Name -like "ffmpeg-*" } | Select-Object -First 1

    Copy-Item "$($folder.FullName)\bin\ffmpeg.exe"  $bin -Force
    Copy-Item "$($folder.FullName)\bin\ffprobe.exe" $bin -Force

    Remove-Item $zip -Force
    Remove-Item $folder.FullName -Recurse -Force

    Write-Host "ffmpeg ready"
}

function Install-Dependencies {
    Ensure-Folders
    Install-YtDlp
    Install-Ffmpeg
    Pause
}

# ---------- CSV ASSISTED ----------
function Export-SpotifyCSV {
    Clear-Host
    Write-Host "Spotify CSV Export (Assisted)"
    Write-Host ""
    Write-Host "1) Your browser will open Spotlistr"
    Write-Host "2) Paste your Spotify playlist link"
    Write-Host "3) Select ONLY:"
    Write-Host "   - Artist(s) Name"
    Write-Host "   - Track Name"
    Write-Host "4) Separator: comma (,)"
    Write-Host "5) Export and save as: playlist.csv"
    Write-Host ""
    Write-Host "IMPORTANT: Save the file in this folder:"
    Write-Host $base
    Write-Host ""

    Start-Process "https://www.spotlistr.com/export/spotify-playlist"

    Pause
}

# ---------- DOWNLOAD FROM CSV ----------
function Download-Playlist {
    if (!(Test-Path $yt) -or !(Test-Path $ff)) {
        Write-Host "Dependencies not found. Run option 1 first."
        Pause
        return
    }

    if (!(Test-Path $csv)) {
        Write-Host "playlist.csv not found"
        Pause
        return
    }

    Ensure-Folders

    $lines = Get-Content $csv
    $total = $lines.Count
    $i = 1

    foreach ($line in $lines) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }

        $parts = $line -split ",", 2
        if ($parts.Count -lt 2) { continue }

        $artist = $parts[0].Trim('" ')
        $track  = $parts[1].Trim('" ')

        Write-Host "[$i/$total] Downloading: $artist - $track"

        & $yt `
            -f bestaudio `
            --extract-audio `
            --audio-format mp3 `
            --audio-quality 0 `
            --ffmpeg-location $bin `
            --quiet `
            --no-warnings `
            -o "$out\$artist - $track.%(ext)s" `
            "ytsearch1:$artist $track"

        $i++
    }

    Write-Host "Download completed"
    Pause
}

# ---------- CLEAN ----------
function Clean-Music {
    if (Test-Path $out) {
        Remove-Item "$out\*" -Force
        Write-Host "Music folder cleaned"
    }
    Pause
}

# ---------- MENU ----------
function Show-Menu {
    Clear-Host
    Write-Host "==============================="
    Write-Host "Spotify Downloader Tool"
    Write-Host "==============================="
    Write-Host "1) Download dependencies (yt-dlp + ffmpeg)"
    Write-Host "2) Export Spotify playlist to CSV"
    Write-Host "3) Download playlist from CSV"
    Write-Host "4) Clean music folder"
    Write-Host "0) Exit"
    Write-Host ""
}

# ---------- MAIN LOOP ----------
do {
    Show-Menu
    $option = Read-Host "Select an option"

    switch ($option) {
        "1" { Install-Dependencies }
        "2" { Export-SpotifyCSV }
        "3" { Download-Playlist }
        "4" { Clean-Music }
        "0" { break }
        default {
            Write-Host "Invalid option"
            Pause
        }
    }
} while ($true)
