@echo off
REM SQL Server Backup & Restore Tool - Enhanced Edition v2.1
REM This batch file runs the PowerShell script with elevated privileges

echo ========================================================
echo SQL Server Backup ^& Restore Tool
echo ========================================================
echo.
echo This script will run with elevated privileges to
echo ensure proper access to SQL Server directories.
echo.

REM Check if running as administrator
net session >nul 2>&1
if %errorlevel% == 0 (
    echo [OK] Running with Administrator privileges
    echo.
    powershell.exe -NoExit -ExecutionPolicy Bypass -File "%~dp0SqlServer-BackupRestore.ps1"
) else (
    echo [INFO] Not running as Administrator
    echo [INFO] Attempting to restart with elevated privileges...
    echo.
    
    REM Request elevation
    powershell.exe -Command "Start-Process cmd.exe -ArgumentList '/c cd /d %~dp0 && powershell.exe -NoExit -ExecutionPolicy Bypass -File SqlServer-BackupRestore.ps1' -Verb RunAs"
)