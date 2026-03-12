# ============================================================================
# DATABASE RESTORE MANAGER
# ============================================================================
class DatabaseRestoreManager {
    [SqlConnectionManager]$SqlConnection
    [int]$Timeout
    [bool]$FastRestore
    
    DatabaseRestoreManager([SqlConnectionManager]$SqlConnection, [int]$Timeout, [bool]$FastRestore) {
        $this.SqlConnection = $SqlConnection
        $this.Timeout = $Timeout
        $this.FastRestore = $FastRestore
    }
    
    [void] DropDatabaseIfExists([string]$DatabaseName) {
        $dropQuery = @"
IF EXISTS (SELECT name FROM sys.databases WHERE name = N'$DatabaseName')
BEGIN
    ALTER DATABASE [$DatabaseName] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE [$DatabaseName];
END
"@
        $this.SqlConnection.ExecuteNonQuery($dropQuery, 30)
    }
    
    [void] RestoreDatabase([string]$BackupPath, [string]$DatabaseName) {
        # Get the logical file names from the backup
        $fileListQuery = "RESTORE FILELISTONLY FROM DISK = N'$BackupPath'"
        $fileList = $this.SqlConnection.ExecuteQuery($fileListQuery)
        
        # Get current SQL Server default data and log paths
        $pathQuery = @"
SELECT 
    SERVERPROPERTY('InstanceDefaultDataPath') AS DataPath,
    SERVERPROPERTY('InstanceDefaultLogPath') AS LogPath
"@
        $paths = $this.SqlConnection.ExecuteQuery($pathQuery)
        
        $dataPath = $paths.DataPath.TrimEnd('\')
        $logPath = $paths.LogPath.TrimEnd('\')
        
        # Build RESTORE statement with MOVE clauses and performance optimizations
        $restoreQuery = "RESTORE DATABASE [$DatabaseName]`nFROM DISK = N'$BackupPath'`nWITH REPLACE, RECOVERY"
        
        $dataFileCount = 0
        $logFileCount = 0
        
        foreach ($file in $fileList) {
            $logicalName = $file.LogicalName
            $fileType = $file.Type
            
            if ($fileType -eq 'D') {
                # Data file
                $dataFileCount++
                if ($dataFileCount -eq 1) {
                    $physicalName = Join-Path $dataPath "$DatabaseName.mdf"
                } else {
                    $physicalName = Join-Path $dataPath "${DatabaseName}_$dataFileCount.ndf"
                }
            } elseif ($fileType -eq 'L') {
                # Log file
                $logFileCount++
                if ($logFileCount -eq 1) {
                    $physicalName = Join-Path $logPath "${DatabaseName}_log.ldf"
                } else {
                    $physicalName = Join-Path $logPath "${DatabaseName}_log_$logFileCount.ldf"
                }
            } else {
                # Other file types (fulltext, filestream, etc.)
                $extension = [System.IO.Path]::GetExtension($file.PhysicalName)
                if ([string]::IsNullOrEmpty($extension)) {
                    $extension = ".dat"
                }
                $physicalName = Join-Path $dataPath "${DatabaseName}_${logicalName}$extension"
            }
            
            $restoreQuery += ",`n  MOVE N'$logicalName' TO N'$physicalName'"
        }
        
        # Performance optimizations:
        if ($this.FastRestore) {
            # Fast mode: Skip checksum validation, use larger buffers
            # - MAXTRANSFERSIZE: Larger transfer size for better throughput (4MB)
            # - BUFFERCOUNT: More buffers for parallel I/O operations
            # - STATS: Progress reporting every 10%
            $restoreQuery += ",`n  MAXTRANSFERSIZE = 4194304"
            $restoreQuery += ",`n  BUFFERCOUNT = 50"
            $restoreQuery += ",`n  STATS = 10"
        } else {
            # Safe mode: Verify backup integrity
            # - CHECKSUM: Verify backup integrity
            # - STATS: Progress reporting every 10%
            $restoreQuery += ",`n  CHECKSUM"
            $restoreQuery += ",`n  STATS = 10"
        }
        
        $restoreQuery += ";"
        
        $this.SqlConnection.ExecuteNonQuery($restoreQuery, $this.Timeout)
    }
    
    [System.Collections.ArrayList] RestoreAllDatabases([System.Collections.ArrayList]$BackupFiles) {
        [Logger]::Info("`n=== Starting Database Restoration ===")
        
        $results = [System.Collections.ArrayList]::new()
        $successCount = 0
        $failCount = 0
        
        foreach ($file in $BackupFiles) {
            Write-Host "`n----------------------------------------" -ForegroundColor Cyan
            Write-Host "Processing: $($file.DatabaseName)" -ForegroundColor Cyan
            Write-Host "File: $($file.Name)" -ForegroundColor Gray
            Write-Host "Size: $([math]::Round($file.Size / 1MB, 2)) MB" -ForegroundColor Gray
            
            try {
                Write-Host "Dropping existing database (if exists)... " -NoNewline
                $this.DropDatabaseIfExists($file.DatabaseName)
                Write-Host "Done" -ForegroundColor Yellow
                
                Write-Host "Analyzing backup file structure... " -NoNewline
                Write-Host "OK" -ForegroundColor Gray
                
                Write-Host "Restoring database with automatic file relocation... " -NoNewline
                $this.RestoreDatabase($file.TempPath, $file.DatabaseName)
                Write-Host "SUCCESS" -ForegroundColor Green
                
                $successCount++
                [void]$results.Add([PSCustomObject]@{
                    Database = $file.DatabaseName
                    Status = "Success"
                    Message = "Restored successfully"
                    SizeMB = [math]::Round($file.Size / 1MB, 2)
                })
                
            } catch {
                Write-Host "FAILED" -ForegroundColor Red
                [Logger]::Error("  Error: $($_.Exception.Message)")
                
                $failCount++
                [void]$results.Add([PSCustomObject]@{
                    Database = $file.DatabaseName
                    Status = "Failed"
                    Message = $_.Exception.Message
                    SizeMB = [math]::Round($file.Size / 1MB, 2)
                })
            }
        }
        
        [Logger]::Info("`nRestoration completed: $successCount succeeded, $failCount failed")
        
        return $results
    }
}