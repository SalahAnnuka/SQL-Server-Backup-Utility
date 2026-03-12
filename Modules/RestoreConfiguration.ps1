# ============================================================================
# CONFIGURATION CLASS
# ============================================================================
class RestoreConfiguration {
    # Connection Settings
    [string]$ServerInstance
    [string]$Username
    [string]$Password
    [int]$QueryTimeout
    
    # Backup/Restore Paths
    [string]$BackupPath
    [string]$BackupDestinationPath
    [string]$TempRestorePath
    [bool]$DeleteTempFilesAfterRestore
    
    # Backup Settings
    [string]$BackupFileExtension      # Filter for backup files (e.g., "*.bak")
    [bool]$IncludeTimestampInBackup   # Add timestamp to backup filenames
    [bool]$CompressBackups            # Use SQL Server backup compression
    
    # Restore Settings
    [bool]$FastRestore                # Use RECOVERY mode for faster restore
    
    # System
    [long]$MinimumFreeSpaceGB
    [string]$LogsPath
    
    RestoreConfiguration() {
        # Default values
        $this.ServerInstance = "."
        $this.Username = ""
        $this.Password = ""
        $this.QueryTimeout = 300
        
        $this.BackupPath = "DatabasesToRestore"
        $this.BackupDestinationPath = "BackupsDestination"
        $this.TempRestorePath = ""
        $this.DeleteTempFilesAfterRestore = $true
        
        $this.BackupFileExtension = "*.bak"
        $this.IncludeTimestampInBackup = $true
        $this.CompressBackups = $true
        
        $this.FastRestore = $true
        
        $this.MinimumFreeSpaceGB = 10
        $this.LogsPath = "Logs"
    }
}