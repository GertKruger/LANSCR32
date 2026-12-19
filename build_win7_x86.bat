@echo off
setlocal

REM 1. Initialize VS 2022 Community 32-bit (x86) target environment
call "C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\Tools\VsDevCmd.bat" -arch=x86 -host_arch=x64
if errorlevel 1 (
    echo [ERROR] Failed to initialize VsDevCmd.bat for x86.
    exit /b 1
)

REM 2. Locate rc.exe (prefer Windows SDK on PATH, fall back to NuGet copy)
set "RC_EXE=rc.exe"
where rc.exe >nul 2>&1
if errorlevel 1 (
    set "RC_EXE=C:\Program Files (x86)\Microsoft Visual Studio\Shared\NuGetPackages\microsoft.windows.sdk.buildtools\10.0.26100.1742\bin\10.0.26100.0\x64\rc.exe"
)

REM 3. Compile resources if lanscr.rc is present
set "RES_ARG="
if exist lanscr.rc (
    "%RC_EXE%" /nologo /fo LANSCR.res lanscr.rc
    if errorlevel 1 (
        echo [ERROR] rc.exe failed.
        exit /b 1
    )
    set "RES_ARG=LANSCR.res"
)

REM 4. Compile & statically link for Windows 7 SP1 32-bit (SSE2)
cl.exe /nologo /EHsc /std:c++17 /O2 /MT /arch:SSE2 ^
    /DUNICODE /D_UNICODE /D_WIN32_WINNT=0x0601 /DWINVER=0x0601 ^
    lanscr.cpp %RES_ARG% /Fe:LANSCR_x86.exe ^
    /link /SUBSYSTEM:CONSOLE,6.01 ^
    ws2_32.lib winhttp.lib ole32.lib oleaut32.lib windowscodecs.lib ^
    shlwapi.lib user32.lib gdi32.lib shell32.lib advapi32.lib ^
    mmdevapi.lib winmm.lib uuid.lib
if errorlevel 1 (
    echo [ERROR] cl.exe build failed.
    exit /b 1
)

REM 5. Verify PE headers and Windows 7 DLL imports
echo.
echo === PE Header Check (expect 14C x86 and 6.01) ===
dumpbin /headers LANSCR_x86.exe | findstr /i "machine subsystem operating"

echo.
echo === Imported DLLs ===
dumpbin /imports LANSCR_x86.exe | findstr /i "\.dll"

echo.
echo === Win8+ Import Check (must be empty) ===
dumpbin /imports LANSCR_x86.exe | findstr /i "api-ms-win WaitOnAddress GetSystemTimePrecise SetThreadDescription CreateFile2 SetProcessDpi"

echo.
echo Done: LANSCR_x86.exe
endlocal