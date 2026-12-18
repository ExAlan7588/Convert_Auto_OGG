<h1 align="center">osu! OGG 轉換器</h1>

<p align="center">
  <strong>中文</strong> | <a href="README_EN.md">英文</a>
</p>

Windows 批次檔，將音檔轉成 osu! 用的 Ogg Vorbis，並確保**實際檔案平均位元率不超過 208 kbps**。

## 功能

- **無損音檔或高於 208kbps 的音檔** → 轉為 208kbps 上限的 OGG
- **低於 208kbps 的有損音檔** → 以 libvorbis `-q:a 6` 轉為 OGG，盡量保持原品質
- 編碼後會用「檔案大小 ÷ 長度」驗證實際平均位元率；超過 208kbps 會自動降低目標重編（最多 3 次）
- 低於 208kbps 的分支若因 `-q:a 6` 輸出超過 208kbps，也會自動改用上限模式重編
- 支援一次拖曳多個檔案
- 需要 `ffmpeg.exe`

## 為什麼用 206k 當上限？

根據 osu! [Ranking Criteria (RC)](https://osu.ppy.sh/wiki/zh/Ranking_criteria#%E8%A7%84%E5%AE%9A.3) 規定：「對於 MP3 文件，平均比特率不得高於 192 kbps；對於 Ogg Vorbis 文件，則不得高於 208 kbps。」

libvorbis 的 `-b:a 208k` 只是 VBR 的**名目**平均目標，實際檔案平均可能明顯超標（實測 48kHz 音樂可到 219～223kbps）。

腳本改用 `-b:a 206k -maxrate 206k` 強制限制音訊串流，加上 Ogg 容器開銷後，實際檔案平均約 **207.3 kbps**，穩定低於 208kbps；若仍超標會再自動往下調整。

## 使用方式

1. 將 `Convert_Auto_OGG.bat` 與 `ffmpeg.exe` 放在同一個資料夾
2. 把一個或多個音檔拖曳到 `Convert_Auto_OGG.bat` 上
3. 轉換結果會輸出在來源檔案的相同資料夾，完成訊息會顯示實際輸出位元率
4. 直接雙擊批次檔會顯示中英文使用說明

## 輸出檔名

| 輸入 | 輸出 |
|---|---|
| `song.flac` | `song.ogg` |
| `song.mp3` | `song.ogg` |
| `song.ogg` | `song_converted.ogg`（避免覆蓋原檔） |

## 環境需求

- Windows
- FFmpeg（需包含 `libvorbis` 編碼器）：本專案不包含 `ffmpeg.exe`，請自行下載並放在批次檔旁邊
  - 官方下載頁：<https://ffmpeg.org/download.html>
  - Windows 建置版（gyan.dev，essentials 已含 `libvorbis`）：<https://www.gyan.dev/ffmpeg/builds/>（下載 essentials 壓縮檔，解壓後把 `bin\ffmpeg.exe` 放到批次檔旁邊）
- 已使用 FFmpeg `N-121910-gcac5018eb9-20251127` 測試

## 支援格式

FLAC、WAV、MP3、AAC、M4A、AIFF、APE 等 FFmpeg 可讀取的格式。

- 無損判斷：`.flac`、`.wav`、`.aiff`、`.aif`、`.ape`、`.wv`

## 注意事項

- 位元率是以實際檔案平均（含 Ogg 容器開銷）計算，與常見 beatmap 檢查工具顯示的值一致
- 只輸出音訊，不保留嵌入的封面圖（使用 `-vn`）
- 有損格式轉檔一定會再次失真；若持有無損原檔，建議直接從無損原檔轉換

## 授權

本專案採用 [MIT License](LICENSE)。
