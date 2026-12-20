@echo off
chcp 65001 >nul
cd /d "%~dp0..\.."
echo ====================================================================
echo  Zad Al-Mumin - Yasser Salama (Hadr) 114-Surah Ayah Alignment Tool
echo  Resumable: you can stop with Ctrl+C and re-run anytime.
echo ====================================================================
python -u scripts\audio\align_quran_timings.py %*
echo.
pause
