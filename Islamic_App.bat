@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

if not "%~1"=="" goto :cli

:menu
cls
echo ================================================================
echo   Zad Al-Mumin Control Center (Islamic_App)
echo ================================================================
echo   [1] Analyze (flutter analyze)
echo   [2] Test (flutter test)
echo   [3] Check Localization (generate_l10n.py --check)
echo   [4] Build Release APK (obfuscated + split debug info)
echo   [5] Build Release AAB (obfuscated + split debug info)
echo   [6] Clean Project (flutter clean ^& pub get)
echo   [0] Exit
echo ================================================================
set /p CHOICE=Select an option: 
if "%CHOICE%"=="1" goto :analyze
if "%CHOICE%"=="2" goto :test
if "%CHOICE%"=="3" goto :l10n
if "%CHOICE%"=="4" goto :build_apk
if "%CHOICE%"=="5" goto :build_aab
if "%CHOICE%"=="6" goto :clean
if "%CHOICE%"=="0" exit /b 0
goto :menu

:cli
set CMD=%~1
if /I "%CMD%"=="analyze" goto :analyze
if /I "%CMD%"=="test" goto :test
if /I "%CMD%"=="l10n" goto :l10n
if /I "%CMD%"=="build-apk" goto :build_apk
if /I "%CMD%"=="build-aab" goto :build_aab
if /I "%CMD%"=="clean" goto :clean
echo Unknown command: %CMD%
echo Usage: Islamic_App.bat [analyze^|test^|l10n^|build-apk^|build-aab^|clean]
exit /b 1

:analyze
call flutter analyze
goto :done

:test
call flutter test
goto :done

:l10n
call python scripts\l10n\generate_l10n.py --check
goto :done

:build_apk
call flutter build apk --release --obfuscate --split-debug-info=build/app/outputs/symbols
goto :done

:build_aab
call flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols
goto :done

:clean
call flutter clean
if errorlevel 1 goto :done
call flutter pub get
goto :done

:done
set EXITCODE=%ERRORLEVEL%
if "%~1"=="" (
  echo.
  pause
  goto :menu
)
exit /b %EXITCODE%
