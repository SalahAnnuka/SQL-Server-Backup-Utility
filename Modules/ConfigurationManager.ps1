# ============================================================================
# CONFIGURATION MANAGER
# ============================================================================
class ConfigurationManager {
    static [RestoreConfiguration] LoadConfiguration([string]$ConfigPath) {
        [Logger]::Info("`n=== Loading Configuration ===")
        
        if (-not (Test-Path $ConfigPath)) {
            [Logger]::Warning("Configuration file not found: $ConfigPath")
            [Logger]::Info("Creating default configuration file...")
            [ConfigurationManager]::CreateDefaultConfiguration($ConfigPath)
        }
        
        try {
            $jsonContent = Get-Content $ConfigPath -Raw | ConvertFrom-Json
            $config = [RestoreConfiguration]::new()
            
            # Connection Settings
            if ($jsonContent.ServerInstance) { $config.ServerInstance = $jsonContent.ServerInstance }
            if ($jsonContent.Username)       { $config.Username       = $jsonContent.Username }
            if ($jsonContent.Password)       { $config.Password       = $jsonContent.Password }
            if ($jsonContent.QueryTimeout)   { $config.QueryTimeout   = $jsonContent.QueryTimeout }
            
            # Paths
            if ($jsonContent.BackupPath)                       { $config.BackupPath                  = $jsonContent.BackupPath }
            if ($jsonContent.BackupDestinationPath)            { $config.BackupDestinationPath       = $jsonContent.BackupDestinationPath }
            if ($jsonContent.TempRestorePath)                  { $config.TempRestorePath             = $jsonContent.TempRestorePath }
            if ($null -ne $jsonContent.DeleteTempFilesAfterRestore) { $config.DeleteTempFilesAfterRestore = $jsonContent.DeleteTempFilesAfterRestore }
            
            # Backup Settings
            if ($jsonContent.BackupFileExtension)                  { $config.BackupFileExtension      = $jsonContent.BackupFileExtension }
            if ($null -ne $jsonContent.IncludeTimestampInBackup)   { $config.IncludeTimestampInBackup = $jsonContent.IncludeTimestampInBackup }
            if ($null -ne $jsonContent.CompressBackups)            { $config.CompressBackups          = $jsonContent.CompressBackups }
            
            # Restore Settings
            if ($null -ne $jsonContent.FastRestore)  { $config.FastRestore = $jsonContent.FastRestore }
            
            # System
            if ($jsonContent.MinimumFreeSpaceGB)  { $config.MinimumFreeSpaceGB = $jsonContent.MinimumFreeSpaceGB }
            if ($jsonContent.LogsPath)            { $config.LogsPath           = $jsonContent.LogsPath }
            
            [Logger]::Success("Configuration loaded successfully")
            [ConfigurationManager]::DisplayConfiguration($config)
            
            return $config
            
        } catch {
            [Logger]::Error("Failed to load configuration: $($_.Exception.Message)")
            throw
        }
    }
    
    static [void] CreateDefaultConfiguration([string]$ConfigPath) {
        $defaultConfig = @{
            ServerInstance = "."
            Username       = ""
            Password       = ""
            QueryTimeout   = 300
            
            BackupPath                  = "DatabasesToRestore"
            BackupDestinationPath       = "BackupsDestination"
            TempRestorePath             = ""
            DeleteTempFilesAfterRestore = $true
            
            BackupFileExtension     = "*.bak"
            IncludeTimestampInBackup = $true
            CompressBackups          = $true
            
            FastRestore = $true
            
            MinimumFreeSpaceGB = 10
            LogsPath           = "Logs"
        }
        
        $defaultConfig | ConvertTo-Json -Depth 10 | Set-Content $ConfigPath -Encoding UTF8
        [Logger]::Success("Default configuration file created: $ConfigPath")
        [Logger]::Info("Please review and update the configuration file with your settings.")
    }
    
    static [void] DisplayConfiguration([RestoreConfiguration]$Config) {
        [Logger]::Info("`n--- Connection Settings ---")
        [Logger]::Info("Server Instance: $($Config.ServerInstance)")
        if ($Config.Username) {
            [Logger]::Info("Authentication: SQL Server (Username: $($Config.Username))")
        } else {
            [Logger]::Info("Authentication: Windows Authentication")
        }
        [Logger]::Info("Query Timeout: $($Config.QueryTimeout) seconds")
        
        [Logger]::Info("`n--- Backup Settings ---")
        [Logger]::Info("File Extension Filter: $($Config.BackupFileExtension)")
        [Logger]::Info("Include Timestamp: $($Config.IncludeTimestampInBackup)")
        [Logger]::Info("Compression: $($Config.CompressBackups)")
        
        [Logger]::Info("`n--- Restore Settings ---")
        [Logger]::Info("Fast Restore (RECOVERY): $($Config.FastRestore)")
        
        [Logger]::Info("`n--- Paths ---")
        [Logger]::Info("Backup Source: $($Config.BackupPath)")
        [Logger]::Info("Backup Destination: $($Config.BackupDestinationPath)")
        if ($Config.TempRestorePath) {
            [Logger]::Info("Temp Path: $($Config.TempRestorePath)")
        } else {
            [Logger]::Info("Temp Path: (SQL Server default)")
        }
    }
}