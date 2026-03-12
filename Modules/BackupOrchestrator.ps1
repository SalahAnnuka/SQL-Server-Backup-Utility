# ============================================================================
# BACKUP ORCHESTRATOR
# ============================================================================
class BackupOrchestrator {
    [RestoreConfiguration]$Config
    [SqlConnectionManager]$SqlConnection
    [DatabaseBackupManager]$BackupManager
    [FileOperationsManager]$FileOps
    [string]$ScriptPath
    
    BackupOrchestrator([RestoreConfiguration]$Config, [string]$ScriptPath) {
        $this.Config = $Config
        $this.ScriptPath = $ScriptPath
        
        $this.SqlConnection = [SqlConnectionManager]::new(
            $Config.ServerInstance,
            $Config.Username,
            $Config.Password
        )
        
        # Create FileOperationsManager for filename generation
        $this.FileOps = [FileOperationsManager]::new($Config)
        
        $this.BackupManager = [DatabaseBackupManager]::new(
            $this.SqlConnection,
            $Config.QueryTimeout,
            $Config.CompressBackups,
            $this.FileOps
        )
    }
    
    [void] Execute() {
        # Test SQL connection
        if (-not $this.SqlConnection.TestConnection()) {
            throw "Cannot connect to SQL Server"
        }
        
        # Get list of databases
        [Logger]::Info("`n=== Scanning Databases ===")
        $databases = $this.BackupManager.GetDatabases()
        
        if ($databases.Count -eq 0) {
            throw "No user databases found to backup"
        }
        
        [Logger]::Success("Found $($databases.Count) database(s)")
        
        # Create interactive selector
        $selector = [InteractiveDatabaseSelector]::new()
        
        foreach ($db in $databases) {
            $selector.AddDatabase($db.Name, $db.Name, $db.SizeBytes)
        }
        
        # Interactive database selection
        Write-Host ""
        if (-not $selector.SelectDatabases("backup")) {
            throw "Database selection cancelled"
        }
        
        # Show final confirmation for backup
        if (-not $selector.ShowFinalConfirmation("backup")) {
            [Logger]::Warning("Backup cancelled by user")
            throw "User cancelled operation"
        }
        
        $selected = $selector.GetSelectedDatabases()
        
        # Determine temp backup path
        $tempBackupPath = $this.SqlConnection.GetSqlAccessiblePath()
        [Logger]::Info("`nTemp backup path: $tempBackupPath")
        
        # Resolve destination path
        $destPath = $this.Config.BackupDestinationPath
        if (-not [System.IO.Path]::IsPathRooted($destPath)) {
            $destPath = Join-Path $this.ScriptPath $destPath
        }
        
        if (-not (Test-Path $destPath)) {
            New-Item -Path $destPath -ItemType Directory -Force | Out-Null
            [Logger]::Success("Created backup destination: $destPath")
        }
        
        [Logger]::Info("Destination: $destPath")
        
        # Check disk space
        $totalSize = 0
        foreach ($item in $selected) {
            $dbInfo = $databases | Where-Object { $_.Name -eq $item.OriginalName } | Select-Object -First 1
            $totalSize += $dbInfo.SizeBytes
        }
        
        $minFreeSpaceBytes = $this.Config.MinimumFreeSpaceGB * 1GB
        $requiredSpace = $totalSize + $minFreeSpaceBytes
        $availableSpace = [FileOperationsManager]::GetAvailableSpace($tempBackupPath)
        
        [Logger]::Info("`n=== Checking Disk Space ===")
        Write-Host "  Estimated backup size: $([math]::Round($totalSize / 1GB, 2)) GB" -ForegroundColor Gray
        Write-Host "  Available space: $([math]::Round($availableSpace / 1GB, 2)) GB" -ForegroundColor Gray
        Write-Host "  Required space: $([math]::Round($requiredSpace / 1GB, 2)) GB" -ForegroundColor Gray
        
        if ($availableSpace -lt $requiredSpace) {
            throw "Insufficient disk space. Need $([math]::Round($requiredSpace / 1GB, 2)) GB, have $([math]::Round($availableSpace / 1GB, 2)) GB"
        }
        
        [Logger]::Success("Sufficient disk space available")
        
        # Clean temp backup folder
        [FileOperationsManager]::CleanDestinationFolder($tempBackupPath)
        
        # Backup databases
        $selectedDbInfo = [System.Collections.ArrayList]::new()
        foreach ($item in $selected) {
            $dbInfo = $databases | Where-Object { $_.Name -eq $item.OriginalName } | Select-Object -First 1
            [void]$selectedDbInfo.Add($dbInfo)
        }
        
        $results = $this.BackupManager.BackupDatabases($selectedDbInfo, $tempBackupPath)
        
        # Move backup files to destination
        [Logger]::Info("`n=== Moving Backups to Destination ===")
        
        $successCount = 0
        $failCount = 0
        
        foreach ($result in $results) {
            if ($result.Status -eq "Success" -and (Test-Path $result.BackupPath)) {
                $fileName = [System.IO.Path]::GetFileName($result.BackupPath)
                $destFile = Join-Path $destPath $fileName
                
                Write-Host "Moving $fileName... " -NoNewline
                
                try {
                    # Remove destination file if it exists
                    if (Test-Path $destFile) {
                        Remove-Item $destFile -Force
                    }
                    
                    Move-Item -Path $result.BackupPath -Destination $destFile -Force
                    Write-Host "OK" -ForegroundColor Green
                    $successCount++
                } catch {
                    Write-Host "FAILED" -ForegroundColor Red
                    [Logger]::Warning("  Failed to move`: $($_.Exception.Message)")
                    $failCount++
                }
            }
        }
        
        [Logger]::Success("Moved $successCount backup(s) to destination")
        
        if ($failCount -gt 0) {
            [Logger]::Warning("Failed to move $failCount backup(s)")
        }
        
        # Display summary
        $this.DisplaySummary($results, $destPath)
    }
    
    [void] DisplaySummary([System.Collections.ArrayList]$Results, [string]$DestPath) {
        [Logger]::Prompt("`n==========================================================================")
        [Logger]::Prompt("                         BACKUP SUMMARY                                   ")
        [Logger]::Prompt("==========================================================================")
        
        $successCount = ($Results | Where-Object { $_.Status -eq "Success" }).Count
        $failCount = ($Results | Where-Object { $_.Status -eq "Failed" }).Count
        
        Write-Host "`nTotal databases processed: $($Results.Count)" -ForegroundColor Cyan
        Write-Host "Successful: $successCount" -ForegroundColor Green
        
        if ($failCount -gt 0) {
            Write-Host "Failed: $failCount" -ForegroundColor Red
        } else {
            Write-Host "Failed: $failCount" -ForegroundColor Gray
        }
        
        if ($Results.Count -gt 0) {
            Write-Host "`nDetailed Results:" -ForegroundColor Cyan
            $Results | Format-Table -AutoSize Database, Status, SizeMB, Message
        }
        
        Write-Host "Backup location: $DestPath" -ForegroundColor Cyan
        
        if ($successCount -eq $Results.Count) {
            [Logger]::Success("`nAll databases backed up successfully!")
        } elseif ($successCount -gt 0) {
            [Logger]::Warning("`nSome databases backed up with errors. Check details above.")
        } else {
            [Logger]::Error("`nAll backups failed. Check errors above.")
        }
    }
}