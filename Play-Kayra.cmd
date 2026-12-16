@echo off
setlocal EnableExtensions DisableDelayedExpansion
title VIctory Kayra - Ryzen 5 2400G (4c/8t) + GTX 1650 4 GB + 16 GB RAM

if /i "%~1"=="8gb" (
  echo [VIctory Kayra] 8 GB RAM ultra-low memory profile active.
  if not defined VICTORY_DYNAMIC_SLOTS set "VICTORY_DYNAMIC_SLOTS=262144"
  if not defined VICTORY_TEXTURE_STAGE_MB set "VICTORY_TEXTURE_STAGE_MB=64"
  if not defined VICTORY_TEXTURE_MAX_DIM set "VICTORY_TEXTURE_MAX_DIM=256"
  if not defined VICTORY_CARD_BUFFERS_MB set "VICTORY_CARD_BUFFERS_MB=128"
  if not defined VICTORY_WINDOW_KB set "VICTORY_WINDOW_KB=256"
  if not defined VICTORY_WINDOW_IDLE_MS set "VICTORY_WINDOW_IDLE_MS=1000"
  if not defined VICTORY_LIBRARY_IDLE_MS set "VICTORY_LIBRARY_IDLE_MS=15000"
  if not defined VICTORY_SEND_SPARE_MB set "VICTORY_SEND_SPARE_MB=16"
)

set "saved_cfg=%~dp0.victory-game-dir.txt"
if not defined VICTORY_GAME_DIR if exist "%saved_cfg%" (
  set /p "VICTORY_GAME_DIR="<"%saved_cfg%"
)

if defined VICTORY_GAME_DIR call :clean_game_dir
if not defined VICTORY_GAME_DIR call :autodetect_game_dir
if defined VICTORY_GAME_DIR if not exist "%VICTORY_GAME_DIR%\game_scarlett_master.exe" call :autodetect_game_dir

:ask_game_dir
if defined VICTORY_GAME_DIR if exist "%VICTORY_GAME_DIR%\game_scarlett_master.exe" goto :have_game_dir
echo.
echo [VIctory Kayra] Could not find game_scarlett_master.exe automatically.
echo Drag and drop your Xbox dump folder here - or paste the path - and press Enter:
echo   Example: D:\Games\MyDump
echo.
set "user_dir="
set /p "user_dir=Game folder path: "
if not defined user_dir (
  echo [ERROR] No folder entered. 1>&2
  pause
  exit /b 2
)
set "VICTORY_GAME_DIR=%user_dir%"
call :clean_game_dir
if not exist "%VICTORY_GAME_DIR%\game_scarlett_master.exe" (
  echo.
  echo [ERROR] game_scarlett_master.exe was not found in:
  echo   "%VICTORY_GAME_DIR%"
  echo Please check the folder and try again.
  set "VICTORY_GAME_DIR="
  goto :ask_game_dir
)
>"%saved_cfg%" echo %VICTORY_GAME_DIR%
echo [VIctory Kayra] Saved game folder path for future launches.

:have_game_dir
echo [VIctory Kayra] Game folder: "%VICTORY_GAME_DIR%"

set "runner=%~dp0target\release\victory.exe"
if not exist "%runner%" set "runner=%~dp0victory.exe"
if not exist "%runner%" goto :missing_runner
goto :have_runner

:missing_runner
echo.
echo [VIctory Kayra] Built binary not found at "%~dp0target\release\victory.exe".
where cargo >nul 2>&1
if errorlevel 1 (
  echo [ERROR] Rust cargo was not found in PATH. 1>&2
  echo Install Rust + MSVC C++ Build Tools, then run: cargo build --release -p victory 1>&2
  pause
  exit /b 2
)
echo [VIctory Kayra] Building victory.exe automatically with: cargo build --release -p victory
pushd "%~dp0"
cargo build --release -p victory
set "build_rc=%errorlevel%"
popd
if not "%build_rc%"=="0" (
  echo [ERROR] Build failed with exit code %build_rc%. 1>&2
  pause
  exit /b %build_rc%
)
set "runner=%~dp0target\release\victory.exe"
if not exist "%runner%" (
  echo [ERROR] Build finished but victory.exe was not found at "%runner%". 1>&2
  pause
  exit /b 2
)

:have_runner
if not defined VICTORY_CACHE_DIR set "VICTORY_CACHE_DIR=%LOCALAPPDATA%\VIctory\cache-pareto"
if not exist "%VICTORY_CACHE_DIR%" (
  echo [VIctory Kayra] Notice: shader cache at "%VICTORY_CACHE_DIR%" does not exist yet.
  echo [VIctory Kayra] The first launch translates shaders on demand - expect a black screen
  echo [VIctory Kayra] for several minutes while audio plays until Mesh Shaders compile.
  echo [VIctory Kayra] Tip: precompile first with: "%runner%" shaders "%VICTORY_GAME_DIR%"
)

rem --- Display & Render Scale: 1080p native menus/loading, 960x540 3D scene ---
if not defined VICTORY_DISPLAY_MODE set "VICTORY_DISPLAY_MODE=1920x1080"
if not defined VICTORY_RENDER_SCALE set "VICTORY_RENDER_SCALE=0.5"
if not defined VICTORY_OWN_UPSCALER set "VICTORY_OWN_UPSCALER=1"

rem --- GTX 1650 4 GB VRAM & 16 GB RAM Budget / Fragmentation Control ---
if not defined VICTORY_TEXTURE_MAX_DIM set "VICTORY_TEXTURE_MAX_DIM=512"
if not defined VICTORY_TEXTURE_MAX_DIM_AUX set "VICTORY_TEXTURE_MAX_DIM_AUX=256"
if not defined VICTORY_TEXTURE_DROP_MIPS set "VICTORY_TEXTURE_DROP_MIPS=0"
if not defined VICTORY_TEXTURE_PRESSURE_CAP set "VICTORY_TEXTURE_PRESSURE_CAP=1"
if not defined VICTORY_TEXTURE_ROOM_PERCENT set "VICTORY_TEXTURE_ROOM_PERCENT=94"
if not defined VICTORY_CARD_ROOM_FOR_TARGETS_MB set "VICTORY_CARD_ROOM_FOR_TARGETS_MB=1024"
if not defined VICTORY_CARD_BUFFERS_MB set "VICTORY_CARD_BUFFERS_MB=512"
if not defined VICTORY_CARD_BUFFERS_MIN_KB set "VICTORY_CARD_BUFFERS_MIN_KB=64"
if not defined VICTORY_CARD_WINDOWS_MB set "VICTORY_CARD_WINDOWS_MB=0"
if not defined VICTORY_MEMORY_CARD_MB set "VICTORY_MEMORY_CARD_MB=0"
if not defined VICTORY_WINDOW_KB set "VICTORY_WINDOW_KB=512"
if not defined VICTORY_WINDOW_TAILS set "VICTORY_WINDOW_TAILS=1"
if not defined VICTORY_WINDOW_IDLE_MS set "VICTORY_WINDOW_IDLE_MS=2000"
if not defined VICTORY_SEND_SPARE_MB set "VICTORY_SEND_SPARE_MB=32"
if not defined VICTORY_POOL_BLOCK_MB set "VICTORY_POOL_BLOCK_MB=4"
if not defined VICTORY_POOL_MAX_KB set "VICTORY_POOL_MAX_KB=512"
if not defined VICTORY_TARGET_SWEEP set "VICTORY_TARGET_SWEEP=1"
if not defined VICTORY_LIBRARY_IDLE_MS set "VICTORY_LIBRARY_IDLE_MS=120000"
if not defined VICTORY_SNAPSHOT_POOL_MB set "VICTORY_SNAPSHOT_POOL_MB=128"
if not defined VICTORY_EXACT_TRIM set "VICTORY_EXACT_TRIM=1"
if not defined VICTORY_DSTORAGE_RAM_ACCOUNTING set "VICTORY_DSTORAGE_RAM_ACCOUNTING=1"
if not defined VICTORY_SCRATCH_SPARE_MB set "VICTORY_SCRATCH_SPARE_MB=32"
if not defined VICTORY_POOL_IDLE_BLOCKS set "VICTORY_POOL_IDLE_BLOCKS=2"
if not defined VICTORY_STAGING_SPARES set "VICTORY_STAGING_SPARES=2"
if not defined VICTORY_STAGING_PACK set "VICTORY_STAGING_PACK=1"
if not defined VICTORY_TILE_IDLE_RELEASE set "VICTORY_TILE_IDLE_RELEASE=1"
if not defined VICTORY_KEEP_FREED set "VICTORY_KEEP_FREED=0"
if not defined VICTORY_BURY_LAG set "VICTORY_BURY_LAG=8"
if not defined VICTORY_RIPE_BLOCKS set "VICTORY_RIPE_BLOCKS=0"

rem --- Fast Scene & Texture Streaming (tuned for Ryzen 5 2400G 4c/8t) ---
if not defined VICTORY_TEXTURE_STAGE_MB set "VICTORY_TEXTURE_STAGE_MB=256"
if not defined VICTORY_TEXTURE_STAGE_MS set "VICTORY_TEXTURE_STAGE_MS=450"
if not defined VICTORY_EARLY_TEXTURES_MS set "VICTORY_EARLY_TEXTURES_MS=100"
rem Cap map threads to 4 (auto bursts to 16, which oversubscribes 4c/8t on Windows VM lock)
if not defined VICTORY_MAP_THREADS set "VICTORY_MAP_THREADS=4"
if not defined VICTORY_UPLOAD_AHEAD set "VICTORY_UPLOAD_AHEAD=1"
if not defined VICTORY_SHOW_AFTER set "VICTORY_SHOW_AFTER=1"
if not defined VICTORY_LEVELS_ON_DEMAND set "VICTORY_LEVELS_ON_DEMAND=0"
if not defined VICTORY_TEXTURE_NO_WAIT set "VICTORY_TEXTURE_NO_WAIT=1"
if not defined VICTORY_TEXTURE_BACK set "VICTORY_TEXTURE_BACK=1"

rem --- Pipeline, Submission & Non-RT GPU Stability (tuned for 4c/8t) ---
if not defined VICTORY_NO_WATCHDOG set "VICTORY_NO_WATCHDOG=1"
if not defined VICTORY_BVH_MISS set "VICTORY_BVH_MISS=1"
if not defined VICTORY_PIPELINE_WAIT_MS set "VICTORY_PIPELINE_WAIT_MS=5000"
rem 6 workers = 3/4 of 8 logical threads, leaving headroom for title + GPU submit
if not defined VICTORY_PIPELINE_WORKERS set "VICTORY_PIPELINE_WORKERS=6"
if not defined VICTORY_PIPELINE_LOWEST set "VICTORY_PIPELINE_LOWEST=0"
if not defined VICTORY_DYNAMIC_SLOTS set "VICTORY_DYNAMIC_SLOTS=524288"
if not defined VICTORY_RELAY set "VICTORY_RELAY=2"
if not defined VICTORY_CARD_STEPS set "VICTORY_CARD_STEPS=2"
if not defined VICTORY_WIDE_BACK set "VICTORY_WIDE_BACK=1"
if not defined VICTORY_CARD_REHASH_RUNS set "VICTORY_CARD_REHASH_RUNS=1"
if not defined VICTORY_JOIN_COPIES set "VICTORY_JOIN_COPIES=1"
if not defined VICTORY_JOIN_BARRIERS set "VICTORY_JOIN_BARRIERS=1"
if not defined VICTORY_INDIRECT_WINDOW set "VICTORY_INDIRECT_WINDOW=1"
if not defined VICTORY_RELAY_COPY set "VICTORY_RELAY_COPY=1"
if not defined VICTORY_INDIRECT_BATCH set "VICTORY_INDIRECT_BATCH=2"
if not defined VICTORY_CARD_AWAKE set "VICTORY_CARD_AWAKE=1"
if not defined VICTORY_MAX_ANISO set "VICTORY_MAX_ANISO=4"
if not defined VICTORY_WC_NO_BACK set "VICTORY_WC_NO_BACK=1"
if not defined VICTORY_WC_NO_BACK_MIN_KB set "VICTORY_WC_NO_BACK_MIN_KB=1024"
rem Experimental GPU_UPLOAD heap (set to 1 to test if driver/ReBAR supports it)
if not defined VICTORY_WC_BAR set "VICTORY_WC_BAR=0"
if not defined VICTORY_THIN set "VICTORY_THIN=1"
if not defined VICTORY_JOIN_PARTS set "VICTORY_JOIN_PARTS=8"
if not defined VICTORY_PORT_CONSTANTS set "VICTORY_PORT_CONSTANTS=1"
if not defined VICTORY_KBM_GTA set "VICTORY_KBM_GTA=1"
if not defined VICTORY_HELPER_PRIORITY set "VICTORY_HELPER_PRIORITY=1"
if not defined VICTORY_RAW_VIEW_CLAMP set "VICTORY_RAW_VIEW_CLAMP=1"
if not defined VICTORY_PANEL set "VICTORY_PANEL=1"
if not defined VICTORY_VRAM_STATS set "VICTORY_VRAM_STATS=1"
rem Decal defrag + heat-haze + 41 bvh_skinning + 4 RT light-probe passes (from Dathinel/victory-4gb)
if not defined VICTORY_SKIP_PIPELINES set "VICTORY_SKIP_PIPELINES=02384a60fda6f2d0,731a39171b568298,6b39336022e5e663,81dc252c4d183e30,ced45910ad577dcb,2cb480030989538a,207bf7d2f14a87e6,3cf39f4495b908d0,c7aef9c89f12051f,cb90a66c7fe122aa,96d1ef386a0ddcfb,ca2c77616107b128,822e62ded676ef45,c7213dc64c67638b,d28b4922384831fe,cd34b8dd52ee5c0c,9db486cee396e315,82a2ad6d07417d36,827b309e779552d7,90a0692af4320129,9ffcaff533995118,904e7a51e3fab26c,b8e420aac4197681,dd24ff46af3ae6ee,60b09004fef7f2f1,8f9eb68d0c6dd5cf,71ab19b0a4669299,d3022ba8427bc72c,77edaab306206e9a,4518151afe8c6c09,c968414adaaeb93d,e06a21f3cea46973,b5a672a450b321e2,f16876929fa64f9f,878933b499cfa14d,75bd00da58a1615c,023439f44041b689,aff8936db59182b7,a567b9ef845fb680,409e2cddc90b6d0d,952fd529dd779b27,1a77e876755eff12,64fe9fa3cb71d57f,ce33eeaaf36bce05,cfd83392ec9ae408,3592426e3e9142d8,4a1a6cda9de2974b,14264103296aa43a"

rem --- Non-RT Lighting / Dynamic Day-Night Ambient & CAS Sharpening ---
if not defined VICTORY_AMBIENT set "VICTORY_AMBIENT=1.0"
if not defined VICTORY_AMBIENT_FLOOR set "VICTORY_AMBIENT_FLOOR=0"
if not defined VICTORY_AMBIENT_ONCE set "VICTORY_AMBIENT_ONCE=1"
if not defined VICTORY_AMBIENT_SHADE set "VICTORY_AMBIENT_SHADE=0.5,0.5"
if not defined VICTORY_AMBIENT_AIR set "VICTORY_AMBIENT_AIR=0"
if not defined VICTORY_AMBIENT_MOST set "VICTORY_AMBIENT_MOST=3"
if not defined VICTORY_AMBIENT_SPECULAR set "VICTORY_AMBIENT_SPECULAR=1.0"
if not defined VICTORY_SHADOW_LIFT set "VICTORY_SHADOW_LIFT=0"
if not defined VICTORY_SHARPEN set "VICTORY_SHARPEN=0.55"

if not defined VICTORY_LOG if not defined RUST_LOG set "VICTORY_LOG=warn,victory_gpu::host=info,victory_gpu::pipeline::make=info"


echo [VIctory Kayra] Launching "%runner%" ...
"%runner%" run "%VICTORY_GAME_DIR%\game_scarlett_master.exe" --console series-s --execute
set "run_rc=%errorlevel%"
if not "%run_rc%"=="0" (
  echo.
  echo [VIctory Kayra] Exited with code %run_rc%.
  pause
)
exit /b %run_rc%

:clean_game_dir
set "VICTORY_GAME_DIR=%VICTORY_GAME_DIR:"=%"
:clean_game_dir_loop
if not defined VICTORY_GAME_DIR goto :eof
if "%VICTORY_GAME_DIR:~-1%"==" " (
  set "VICTORY_GAME_DIR=%VICTORY_GAME_DIR:~0,-1%"
  goto :clean_game_dir_loop
)
if "%VICTORY_GAME_DIR:~-1%"=="\" (
  set "VICTORY_GAME_DIR=%VICTORY_GAME_DIR:~0,-1%"
  goto :clean_game_dir_loop
)
goto :eof

:autodetect_game_dir
for %%D in ("%~dp0." "%~dp0.." "%~dp0..\GTA6.Xbox.v1.0.2.1" "%~dp0..\GTA6-Game" "%~dp0..\GTA6-Game\GTA6.Xbox.v1.0.2.1") do (
  if exist "%%~fD\game_scarlett_master.exe" (
    set "VICTORY_GAME_DIR=%%~fD"
    goto :eof
  )
)
for /d %%D in ("%~dp0..\GTA6*" "%~dp0..\GTA6-Game\GTA6*") do (
  if exist "%%~fD\game_scarlett_master.exe" (
    set "VICTORY_GAME_DIR=%%~fD"
    goto :eof
  )
)
goto :eof
