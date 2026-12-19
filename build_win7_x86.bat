@echo off
setlocal

REM 1. Paths
set "LIBJPEG_DIR=C:\libjpeg-turbo"
set "LIBJPEG_INC=%LIBJPEG_DIR%\include"
set "LIBJPEG_LIB=%LIBJPEG_DIR%\lib\turbojpeg-static.lib"
set "SRC_FILE=lanscr.cpp"

if not exist "%SRC_FILE%" (
    echo [ERROR] %SRC_FILE% not found in current directory.
    echo         Rename lanscr_win7_opt.cpp to lanscr.cpp first.
    exit /b 1
)
if not exist "%LIBJPEG_INC%\turbojpeg.h" (
    echo [ERROR] turbojpeg.h not found at "%LIBJPEG_INC%\turbojpeg.h".
    exit /b 1
)
if not exist "%LIBJPEG_LIB%" (
    echo [ERROR] turbojpeg-static.lib not found at "%LIBJPEG_LIB%".
    exit /b 1
)

REM 2. Initialize VS 2022 Community 32-bit (x86) target environment
call "C:\Program Files\Microsoft Visual Studio\2022\Community\Common7\Tools\VsDevCmd.bat" -arch=x86 -host_arch=x64
if errorlevel 1 (
    echo [ERROR] Failed to initialize VsDevCmd.bat for x86.
    exit /b 1
)

REM 3. Locate rc.exe (prefer Windows SDK on PATH, fall back to NuGet copy)
set "RC_EXE=rc.exe"
where rc.exe >nul 2>&1
if errorlevel 1 (
    set "RC_EXE=C:\Program Files (x86)\Microsoft Visual Studio\Shared\NuGetPackages\microsoft.windows.sdk.buildtools\10.0.26100.1742\bin\10.0.26100.0\x64\rc.exe"
)

REM 4. Compile resources if lanscr.rc is present
set "RES_ARG="
if exist lanscr.rc (
    "%RC_EXE%" /nologo /fo LANSCR.res lanscr.rc
    if errorlevel 1 (
        echo [ERROR] rc.exe failed.
        exit /b 1
    )
    set "RES_ARG=LANSCR.res"
)

REM 5. Compile & statically link for Windows 7 SP1 32-bit (SSE2 + static libjpeg-turbo)
cl.exe /nologo /EHsc /std:c++17 /O2 /MT /arch:SSE2 ^
    /DUNICODE /D_UNICODE /D_WIN32_WINNT=0x0601 /DWINVER=0x0601 ^
    /DUSE_LIBJPEG_TURBO /I"%LIBJPEG_INC%" ^
    "%SRC_FILE%" %RES_ARG% /Fe:LANSCR_x86.exe ^
    /link /SUBSYSTEM:CONSOLE,6.01 ^
    "%LIBJPEG_LIB%" ^
    ws2_32.lib winhttp.lib ole32.lib oleaut32.lib windowscodecs.lib ^
    shlwapi.lib user32.lib gdi32.lib shell32.lib advapi32.lib ^
    mmdevapi.lib winmm.lib uuid.lib
if errorlevel 1 (
    echo [ERROR] cl.exe build failed.
    exit /b 1
)

REM 6. Verify PE headers and Windows 7 DLL imports
echo.
echo === PE Header Check (expect 14C x86 and 6.01) ===
dumpbin /headers LANSCR_x86.exe | findstr /i "machine subsystem operating"

echo.
echo === Imported DLLs (should NOT include turbojpeg.dll or VCRUNTIME140.dll) ===
dumpbin /imports LANSCR_x86.exe | findstr /i "\.dll"

echo.
echo === Win8+ Import Check (must be empty) ===
dumpbin /imports LANSCR_x86.exe | findstr /i "api-ms-win WaitOnAddress GetSystemTimePrecise SetThreadDescription CreateFile2 SetProcessDpi"

echo.
echo Done: LANSCR_x86.exe
endlocal
