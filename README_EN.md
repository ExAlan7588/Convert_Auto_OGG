<h1 align="center">osu! OGG Converter</h1>

<p align="center">
  <a href="README.md">中文</a> | <strong>英文</strong>
</p>

A Windows batch script that converts audio files to Ogg Vorbis for osu! beatmaps, guaranteeing the **actual average file bitrate stays at or below 208 kbps**.

## Features

- **Lossless audio or audio above 208kbps** → converted to OGG with a 208kbps cap
- **Lossy audio at or below 208kbps** → converted to OGG with libvorbis `-q:a 6` to preserve quality
- After encoding, the real average file bitrate (`file size ÷ duration`) is verified; if it exceeds 208kbps, the encoder re-encodes with a lower target (up to 3 attempts)
- If the `-q:a 6` branch exceeds 208kbps, it automatically falls back to capped mode
- Supports dragging and dropping multiple files at once
- Requires `ffmpeg.exe`

## Why 206k as the cap?

According to the osu! [Ranking Criteria (RC)](https://osu.ppy.sh/wiki/en/Ranking_criteria), files must have "an average bit rate no greater than 192 kbps for MP3 files, or 208 kbps for Ogg Vorbis files."

libvorbis `-b:a 208k` is only a **nominal** VBR average target; actual file bitrates can overshoot significantly (tested at 219–223kbps for 48kHz music).

The script uses `-b:a 206k -maxrate 206k` to cap the audio stream. With Ogg container overhead, the actual file average lands around **207.3 kbps**, safely below 208kbps, with automatic retries if it still exceeds the limit.

## Usage

1. Place `Convert_Auto_OGG.bat` and `ffmpeg.exe` in the same folder
2. Drag and drop one or more audio files onto `Convert_Auto_OGG.bat`
3. Output is written next to the source file; the completion message shows the actual output bitrate
4. Double-clicking the batch file displays usage instructions in Chinese and English

## Output filenames

| Input | Output |
|---|---|
| `song.flac` | `song.ogg` |
| `song.mp3` | `song.ogg` |
| `song.ogg` | `song_converted.ogg` (avoids overwriting the original) |

## Requirements

- Windows
- FFmpeg with the `libvorbis` encoder: `ffmpeg.exe` is not included; download it and place it next to the batch file
  - Official download page: <https://ffmpeg.org/download.html>
  - Windows builds (gyan.dev; the essentials build includes `libvorbis`): <https://www.gyan.dev/ffmpeg/builds/> (download the essentials archive, extract it, and place `bin\ffmpeg.exe` next to the batch file)
- Tested with FFmpeg `N-121910-gcac5018eb9-20251127`

## Supported formats

FLAC, WAV, MP3, AAC, M4A, AIFF, APE, and other formats readable by FFmpeg.

- Lossless detection: `.flac`, `.wav`, `.aiff`, `.aif`, `.ape`, `.wv`

## Notes

- Bitrate is measured as the actual file average including Ogg container overhead, matching common beatmap verifier values
- Audio-only output; embedded cover images are dropped (`-vn`)
- Lossy-to-lossy conversion is inherently lossy; convert from the original lossless source when available

## License

This project is licensed under the [MIT License](LICENSE).
