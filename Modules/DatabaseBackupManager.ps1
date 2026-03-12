# ============================================================================
# DATABASE BACKUP MANAGER
# ============================================================================
class DatabaseBackupManager {
    [SqlConnectionManager]$SqlConnection
    [int]$Timeout
    [bool]$CompressBackups
    [FileOperationsManager]$FileOps
    
    DatabaseBackupManager([SqlConnectionManager]$SqlConnection, [int]$Timeout, [bool]$CompressBackups, [FileOperationsManager]$FileOps) {
        $this.SqlConnection = $SqlConnection
        $this.Timeout = $Timeout
        $this.CompressBackups = $CompressBackups
        $this.FileOps = $FileOps
    }
    
    [System.Collections.ArrayList] GetDatabases() {
        $query = @"
SELECT 
    name AS DatabaseName,
    database_id AS DatabaseID,
    recovery_model_desc AS RecoveryModel,
    state_desc AS State
FROM sys.databases
WHERE database_id > 4  -- Exclude system databases
    AND state_desc = 'ONLINE'
    AND name NOT IN ('distribution', 'reportserver', 'reportservertempdb')
ORDER BY name
"@
        
        $databases = $this.SqlConnection.ExecuteQuery($query)
        $dbList = [System.Collections.ArrayList]::new()
        
        foreach ($db in $databases) {
            # Get database size
            $sizeQuery = @"
SELECT ISNULL(SUM(CASE WHEN type = 0 THEN size END), 0) * 8.0 / 1024 AS SizeMB
FROM sys.master_files
WHERE database_id = $($db.DatabaseID)
"@
            $sizeResult = $this.SqlConnection.ExecuteQuery($sizeQuery)
            $sizeMB = [math]::Round($sizeResult.SizeMB, 2)
            
            [void]$dbList.Add([PSCustomObject]@{
                Name = $db.DatabaseName
                SizeMB = $sizeMB
                SizeBytes = [long]($sizeMB * 1MB)
                RecoveryModel = $db.RecoveryModel
                State = $db.State
            })
        }
        
        return $dbList
    }
    
    [void] BackupDatabase([string]$DatabaseName, [string]$BackupPath) {
        $backupQuery = @"
BACKUP DATABASE [$DatabaseName]
TO DISK = N'$BackupPath'
WITH FORMAT, INIT
"@
        
        if ($this.CompressBackups) {
            $backupQuery += ", COMPRESSION"
        }
        
        $backupQuery += ", STATS = 10;"
        
        $this.SqlConnection.ExecuteNonQuery($backupQuery, $this.Timeout)
    }
    
    [System.Collections.ArrayList] BackupDatabases([System.Collections.ArrayList]$Databases, [string]$TempPath) {
        [Logger]::Info("`n=== Starting Database Backup ===")
        
        $results = [System.Collections.ArrayList]::new()
        $successCount = 0
        $failCount = 0
        
        foreach ($db in $Databases) {
            Write-Host "`n----------------------------------------" -ForegroundColor Cyan
            Write-Host "Processing: $($db.Name)" -ForegroundColor Cyan
            Write-Host "Size: $($db.SizeMB) MB" -ForegroundColor Gray
            Write-Host "Recovery Model: $($db.RecoveryModel)" -ForegroundColor Gray
            
            # Use FileOpsManager to generate filename with optional timestamp
            $backupFileName = $this.FileOps.GenerateBackupFileName($db.Name)
            $backupPath = Join-Path $TempPath $backupFileName
            
            Write-Host "Backup file: $backupFileName" -ForegroundColor Gray
            
            try {
                Write-Host "Backing up database... " -NoNewline
                $this.BackupDatabase($db.Name, $backupPath)
                Write-Host "SUCCESS" -ForegroundColor Green
                
                $successCount++
                [void]$results.Add([PSCustomObject]@{
                    Database = $db.Name
                    Status = "Success"
                    Message = "Backed up successfully"
                    BackupPath = $backupPath
                    SizeMB = $db.SizeMB
                })
                
            } catch {
                Write-Host "FAILED" -ForegroundColor Red
                [Logger]::Error("  Error: $($_.Exception.Message)")
                
                $failCount++
                [void]$results.Add([PSCustomObject]@{
                    Database = $db.Name
                    Status = "Failed"
                    Message = $_.Exception.Message
                    BackupPath = ""
                    SizeMB = $db.SizeMB
                })
            }
        }
        
        [Logger]::Info("`nBackup completed: $successCount succeeded, $failCount failed")
        
        return $results
    }
}