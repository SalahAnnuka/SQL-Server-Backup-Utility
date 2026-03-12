@echo off
REM SQL Server Backup & Restore Tool - Standard Run
REM Use RunAsAdmin.bat if you encounter permission issues

echo ========================================================
echo SQL Server Backup ^& Restore Tool
echo ========================================================
echo.

powershell.exe -NoExit -ExecutionPolicy Bypass -File "%~dp0SqlServer-BackupRestore.ps1"