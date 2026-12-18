@echo off
setlocal enabledelayedexpansion

:: ============================================
:: osu! OGG 轉換器
:: - 高於 208kbps 的音檔 → 208kbps 上限 OGG
:: - 低於 208kbps 的音檔 → 直接轉 OGG (保持原品質)
:: - 無損音檔 → 208kbps 上限 OGG
:: ============================================

cd /d "%~dp0"

set "FFMPEG=%~dp0ffmpeg.exe"
set "MAX_KBPS=208"
:: libvorbis 的 -b:a 208k 是名目平均，實際 VBR 可能衝到 219~223kbps
:: 將音訊串流上限設為 206k，加上 Ogg 容器開銷後實際檔案平均約 207.3kbps
set "CAP_KBPS=206"

:: 如果沒有拖入檔案，顯示說明
if "%~1"=="" (
    echo.
    echo === osu! OGG 轉換器 ===
    echo.
    echo 使用方法: 將音檔拖曳到此批次檔上
    echo.
    echo 轉換規則:
    echo   - 無損音檔 或 高於208kbps = 轉為 208kbps 上限 OGG
    echo   - 低於 208kbps = 直接轉為 OGG 保持原品質
    echo.
    echo 支援: FLAC, WAV, MP3, AAC, M4A, AIFF, APE 等
    echo.
    echo === osu! OGG Converter ===
    echo.
    echo Usage: Drag and drop audio files onto this batch file.
    echo.
    echo Rules:
    echo   - Lossless audio or above 208kbps = convert to OGG capped at 208kbps
    echo   - Below 208kbps = convert directly to OGG, keeping original quality
    echo.
    echo Supported: FLAC, WAV, MP3, AAC, M4A, AIFF, APE, etc.
    echo.
    pause
    goto :eof
)

echo.
echo === 開始轉換 ===
echo.

:process
if "%~1"=="" goto done

set "INPUTFILE=%~f1"
set "INPUTNAME=%~nx1"
set "OUTPUTDIR=%~dp1"
set "OUTPUTNAME=%~n1"
set "EXT=%~x1"

echo 輸入: !INPUTNAME!

set "OUTPUTFILE=!OUTPUTDIR!!OUTPUTNAME!.ogg"

:: 如果輸入是 ogg，輸出加 _converted 避免覆蓋
if /i "!EXT!"==".ogg" (
    set "OUTPUTFILE=!OUTPUTDIR!!OUTPUTNAME!_converted.ogg"
)

:: 判斷是否為無損格式
set "LOSSLESS=0"
if /i "!EXT!"==".flac" set "LOSSLESS=1"
if /i "!EXT!"==".wav" set "LOSSLESS=1"
if /i "!EXT!"==".aiff" set "LOSSLESS=1"
if /i "!EXT!"==".aif" set "LOSSLESS=1"
if /i "!EXT!"==".ape" set "LOSSLESS=1"
if /i "!EXT!"==".wv" set "LOSSLESS=1"

:: 有損音檔用 ffmpeg 取得長度 + 檔案大小換算實際平均位元率
set "MODE=capped"
if "!LOSSLESS!"=="1" (
    echo 類型: 無損
) else (
    call :get_bitrate "!INPUTFILE!" IN_KBPS
    if errorlevel 1 (
        echo 位元率: 無法讀取
    ) else (
        echo 位元率: !IN_KBPS!kbps
        if !IN_KBPS! LEQ !MAX_KBPS! set "MODE=q6"
    )
)

if "!MODE!"=="q6" (
    echo 轉換: 保持原品質 OGG
    call :encode_q6 "!INPUTFILE!" "!OUTPUTFILE!"
) else (
    echo 轉換: 降為 208kbps 上限 OGG
    call :encode_capped "!INPUTFILE!" "!OUTPUTFILE!" !CAP_KBPS!
)

if !errorlevel! neq 0 (
    echo [錯誤] 轉換失敗
) else (
    call :get_bitrate "!OUTPUTFILE!" OUT_KBPS
    if errorlevel 1 (
        echo [完成] 成功 - 無法讀取輸出位元率
    ) else (
        echo [完成] 成功 - !OUT_KBPS!kbps
    )
)
echo.

shift
goto process

:done
echo.
echo === 全部完成 ===
echo.
pause
goto :eof

:: ============================================
:: 子程序
:: ============================================

:encode_capped
:: %1=輸入檔 %2=輸出檔 %3=音訊位元率上限(kbps)
set "ENC_IN=%~1"
set "ENC_OUT=%~2"
set "ENC_TARGET=%~3"
set "ENC_TRY=0"

:encode_capped_loop
set /a "ENC_TRY+=1"
"!FFMPEG!" -hide_banner -y -i "!ENC_IN!" -c:a libvorbis -b:a !ENC_TARGET!k -maxrate !ENC_TARGET!k -vn "!ENC_OUT!"
if !errorlevel! neq 0 exit /b 1

call :check_capped "!ENC_OUT!"
if errorlevel 1 exit /b 0
if "!CAPPED_OK!"=="1" exit /b 0

:: 仍超過 208kbps：依超出量再降低目標重編
set /a "OUT_CEIL=(BITS8+10*DUR_TICKS-1)/(10*DUR_TICKS)"
set /a "ENC_TARGET=ENC_TARGET-(OUT_CEIL-MAX_KBPS)-1"
if !ENC_TARGET! LSS 64 set "ENC_TARGET=64"
if !ENC_TRY! GEQ 3 exit /b 1
goto encode_capped_loop

:encode_q6
:: %1=輸入檔 %2=輸出檔
"!FFMPEG!" -hide_banner -y -i "%~1" -c:a libvorbis -q:a 6 -vn "%~2"
if !errorlevel! neq 0 exit /b 1

call :check_capped "%~2"
if errorlevel 1 exit /b 0
if "!CAPPED_OK!"=="1" exit /b 0

:: q6 在某些 48kHz 音樂會超過 208kbps，改用上限模式
echo 輸出超過 208kbps，改用 208kbps 上限重新編碼
call :encode_capped "%~1" "%~2" !CAP_KBPS!
exit /b !errorlevel!

:check_capped
:: %1=檔案；實際檔案平均位元率 <= MAX_KBPS 時 CAPPED_OK=1
set "CAPPED_OK=0"
set "BITS8=0"
set "DUR_TICKS="
call :get_ticks "%~1"
if errorlevel 1 exit /b 1
set "FSIZE=0"
for %%F in ("%~1") do set "FSIZE=%%~zF"
set /a "BITS8=FSIZE*8"
set /a "LIMIT=MAX_KBPS*10*DUR_TICKS"
if !BITS8! LEQ !LIMIT! set "CAPPED_OK=1"
exit /b 0

:get_bitrate
:: %1=檔案 %2=輸出變數（實際檔案平均位元率，四捨五入 kbps）
set "%~2=0"
call :get_ticks "%~1"
if errorlevel 1 exit /b 1
set "FSIZE=0"
for %%F in ("%~1") do set "FSIZE=%%~zF"
if !FSIZE! LEQ 0 exit /b 1
set /a "%~2=(FSIZE*8+5*DUR_TICKS)/(10*DUR_TICKS)"
exit /b 0

:get_ticks
:: %1=檔案；從 ffmpeg 輸出解析長度，換算成百分之一秒存到 DUR_TICKS
set "DUR_TICKS="
set "HH="
set "MM="
set "SS="
:: 注意：for /f 內含管線時不能用加了引號的完整路徑，改用目前目錄的 .\ffmpeg.exe
for /f "tokens=1-4 delims=:, " %%A in ('.\ffmpeg.exe -hide_banner -i "%~1" 2^>^&1 ^| findstr "Duration:"') do (
    if /i "%%A"=="Duration" (
        set "HH=%%B"
        set "MM=%%C"
        set "SS=%%D"
    )
)
if not defined HH exit /b 1
set "SEC="
set "CS=00"
for /f "tokens=1,2 delims=." %%A in ("!SS!") do (
    set "SEC=%%A"
    set "CS=%%B"
)
if not defined SEC exit /b 1
if not defined CS set "CS=00"
set /a "HH_N=1!HH! %% 100" 2>nul
set /a "MM_N=1!MM! %% 100" 2>nul
set /a "SEC_N=1!SEC! %% 100" 2>nul
set /a "CS_N=1!CS! %% 100" 2>nul
set /a "DUR_TICKS=HH_N*360000+MM_N*6000+SEC_N*100+CS_N"
if !DUR_TICKS! LEQ 0 (
    set "DUR_TICKS="
    exit /b 1
)
exit /b 0
