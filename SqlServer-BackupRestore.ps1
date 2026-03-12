<#
.SYNOPSIS
    Enhanced SQL Server database restore and backup script with modular architecture
.DESCRIPTION
    - Detects SQL Server accessible paths automatically
    - Copies backup files to SQL-accessible location
    - Checks disk space before operations
    - Restores/Backs up databases with comprehensive error handling
    - Cleans up temporary files after operations
    - Modular class-based architecture for easy maintenance
.NOTES
    Version: 3.0
    Author: Enhanced Modular Edition
#>

#Requires -Version 5.1
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$ScriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path

# ============================================================================
# LOAD MODULES – DIRECT DOT‑SOURCING (NO FUNCTION)
# ============================================================================
$modulesPath = Join-Path $ScriptPath "Modules"

Write-Host "Loading modules from: $modulesPath" -ForegroundColor Cyan

$moduleLoadOrder = @(
    'RestoreConfiguration.ps1',
    'Logger.ps1',
    'InteractiveDatabaseSelector.ps1',
    'ModuleManager.ps1',
    'ConfigurationManager.ps1',
    'SqlConnectionManager.ps1',
    'FileOperationsManager.ps1',
    'DatabaseRestoreManager.ps1',
    'DatabaseBackupManager.ps1',
    'RestoreOrchestrator.ps1',
    'BackupOrchestrator.ps1'
)

foreach ($moduleName in $moduleLoadOrder) {
    $modulePath = Join-Path $modulesPath $moduleName
    if (-not (Test-Path $modulePath)) {
        throw "Required module not found: $modulePath"
    }
    Write-Host "  Loading $moduleName... " -NoNewline
    try {
        . $modulePath                # Dot‑source in the current (script) scope
        Write-Host "OK" -ForegroundColor Green
    } catch {
        Write-Host "FAILED" -ForegroundColor Red
        throw "Failed to load module $moduleName`: $($_.Exception.Message)"
    }
}
Write-Host "All modules loaded successfully!`n" -ForegroundColor Green
# ============================================================================
# MAIN SCRIPT EXECUTION
# ============================================================================
try {
    # Modules are already loaded above – no need to call Load-Modules
    
    [Logger]::Prompt("")
    [Logger]::Prompt("==========================================================================")
    [Logger]::Prompt("   SQL Server Backup & Restore Tool - Modular Edition v3.0              ")
    [Logger]::Prompt("==========================================================================")
    
    # Check and install required modules
    $requiredModules = @('SqlServer')
    if (-not [ModuleManager]::EnsureRequiredModules($requiredModules)) {
        throw "Required modules not available. Cannot proceed."
    }
    
    # Load SqlServer module
    [Logger]::Info("`n=== Loading SqlServer Module ===")
    try {
        Import-Module SqlServer -ErrorAction SilentlyContinue
        if (-not (Get-Command Invoke-Sqlcmd -ErrorAction SilentlyContinue)) {
            throw "Invoke-Sqlcmd command not available"
        }
        [Logger]::Success("SqlServer module loaded successfully")
    } catch {
        [Logger]::Warning("Using pre-installed SQL cmdlets")
    }
    
    # Load configuration
    $configPath = Join-Path $ScriptPath "config.json"
    $config = [ConfigurationManager]::LoadConfiguration($configPath)
    
    # Set logs path in Logger
    [Logger]::SetLogsPath($config.LogsPath)
    
    # Show main menu
    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "Main Menu" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  1. Restore Databases (from .bak files)" -ForegroundColor White
    Write-Host "  2. Backup Databases (to .bak files)" -ForegroundColor White
    Write-Host "  3. Exit" -ForegroundColor White
    Write-Host ""
    Write-Host "Your choice (1/2/3): " -NoNewline -ForegroundColor Magenta
    
    $choice = Read-Host
    
    switch ($choice.Trim()) {
        '1' {
            [Logger]::Info("`nStarting Restore Operation...")
            $orchestrator = [RestoreOrchestrator]::new($config, $ScriptPath)
            $orchestrator.Execute()
            $logPath = [Logger]::SaveLog($ScriptPath, "restore")
        }
        '2' {
            [Logger]::Info("`nStarting Backup Operation...")
            $orchestrator = [BackupOrchestrator]::new($config, $ScriptPath)
            $orchestrator.Execute()
            $logPath = [Logger]::SaveLog($ScriptPath, "backup")
        }
        '3' {
            [Logger]::Info("`nExiting...")
            throw "User exited"
        }
        default {
            [Logger]::Error("`nInvalid choice. Please enter 1, 2, or 3.")
            throw "Invalid menu selection"
        }
    }
} catch {
    if ($_.Exception.Message -ne "User exited") {
        [Logger]::Prompt("`n==========================================================================")
        [Logger]::Prompt("                           FATAL ERROR                                    ")
        [Logger]::Prompt("==========================================================================")
        [Logger]::Error("`n$($_.Exception.Message)")
        
        if ($_.ScriptStackTrace) {
            Write-Host "`nStack Trace:" -ForegroundColor Red
            Write-Host $_.ScriptStackTrace -ForegroundColor DarkRed
        }
        
        # Save error log
        $errorType = if ($choice -eq '1') { "restore-error" } elseif ($choice -eq '2') { "backup-error" } else { "general-error" }
        
        try {
            $logPath = [Logger]::SaveLog($ScriptPath, $errorType)
        } catch {
            Write-Host "Could not save error log: $($_.Exception.Message)" -ForegroundColor Red
        }
    }
    
} finally {
    [Logger]::Prompt("`n==========================================================================")
    Read-Host "Press Enter to exit"
}