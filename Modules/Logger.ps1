# ============================================================================
# LOGGING MODULE
# ============================================================================
class Logger {
    static [System.Collections.ArrayList] $LogEntries = [System.Collections.ArrayList]::new()
    static [string] $LogsPath = "Logs"
    
    static [void] SetLogsPath([string]$Path) {
        [Logger]::LogsPath = $Path
    }
    
    static [void] Info([string]$Message) {
        [Logger]::WriteLog($Message, 'Info', 'Cyan')
    }
    
    static [void] Success([string]$Message) {
        [Logger]::WriteLog($Message, 'Success', 'Green')
    }
    
    static [void] Warning([string]$Message) {
        [Logger]::WriteLog($Message, 'Warning', 'Yellow')
    }
    
    static [void] Error([string]$Message) {
        [Logger]::WriteLog($Message, 'Error', 'Red')
    }
    
    static [void] Prompt([string]$Message) {
        [Logger]::WriteLog($Message, 'Prompt', 'Magenta')
    }
    
    static [void] WriteLog([string]$Message, [string]$Type, [string]$Color) {
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        [void][Logger]::LogEntries.Add([PSCustomObject]@{
            Timestamp = $timestamp
            Type = $Type
            Message = $Message
        })
        Write-Host $Message -ForegroundColor $Color
    }
    
    static [string] SaveLog([string]$ScriptPath, [string]$Prefix) {
        # Ensure logs directory exists
        $logsDir = [Logger]::LogsPath
        if (-not [System.IO.Path]::IsPathRooted($logsDir)) {
            $logsDir = Join-Path $ScriptPath $logsDir
        }
        
        if (-not (Test-Path $logsDir)) {
            New-Item -Path $logsDir -ItemType Directory -Force | Out-Null
        }
        
        $logFileName = "$Prefix-log-$(Get-Date -Format 'yyyyMMdd-HHmmss').csv"
        $logPath = Join-Path $logsDir $logFileName
        
        [Logger]::LogEntries | Export-Csv -Path $logPath -NoTypeInformation -Encoding UTF8
        [Logger]::Success("Log saved to: $logPath")
        
        return $logPath
    }
    
    static [void] ClearLog() {
        [Logger]::LogEntries.Clear()
    }
}