# ============================================================================
# RESTORE ORCHESTRATOR
# ============================================================================
class RestoreOrchestrator {
    [RestoreConfiguration]$Config
    [SqlConnectionManager]$SqlConnection
    [DatabaseRestoreManager]$RestoreManager
    [string]$ScriptPath
    
    RestoreOrchestrator([RestoreConfiguration]$Config, [string]$ScriptPath) {
        $this.Config = $Config
        $this.ScriptPath = $ScriptPath
        $this.SqlConnection = [SqlConnectionManager]::new(
            $Config.ServerInstance,
            $Config.Username,
            $Config.Password
        )
        $this.RestoreManager = [DatabaseRestoreManager]::new(
            $this.SqlConnection,
            $Config.QueryTimeout,
            $Config.FastRestore
        )
    }
    
    [void] Execute() {
        # Test SQL connection
        if (-not $this.SqlConnection.TestConnection()) {
            throw "Cannot connect to SQL Server"
        }
        
        # Determine temp restore path
        $tempRestorePath = $this.Config.TempRestorePath
        if ([string]::IsNullOrWhiteSpace($tempRestorePath)) {
            $tempRestorePath = $this.SqlConnection.GetSqlAccessiblePath()
        } else {
            [Logger]::Info("`nUsing configured temp restore path: $tempRestorePath")
            
            if (-not (Test-Path $tempRestorePath)) {
                New-Item -Path $tempRestorePath -ItemType Directory -Force | Out-Null
                [Logger]::Success("Created temp restore directory")
            }
        }
        
        # Resolve source backup path
        $sourcePath = $this.Config.BackupPath
        if (-not [System.IO.Path]::IsPathRooted($sourcePath)) {
            $sourcePath = Join-Path $this.ScriptPath $sourcePath
        }
        
        if (-not (Test-Path $sourcePath)) {
            throw "Source backup path does not exist: $sourcePath"
        }
        
        [Logger]::Info("`nSource: $sourcePath")
        [Logger]::Info("Destination: $tempRestorePath")
        
        # Scan for backup files
        Write-Host "`n" -NoNewline
        [Logger]::Info("=== Scanning for Backup Files ===")
        $backupFiles = Get-ChildItem -Path $sourcePath -Filter $this.Config.BackupFileExtension
        
        if ($backupFiles.Count -eq 0) {
            throw "No backup files found in: $sourcePath"
        }
        
        [Logger]::Success("Found $($backupFiles.Count) backup file(s)")
        
        # Create interactive selector
        $selector = [InteractiveDatabaseSelector]::new()
        
        foreach ($file in $backupFiles) {
            $selector.AddDatabase($file.BaseName, $file.FullName, $file.Length)
        }
        
        # Interactive database selection
        if (-not $selector.SelectDatabases("restore")) {
            throw "Database selection cancelled"
        }
        
        # Final confirmation
        if (-not $selector.ShowFinalConfirmation("restore")) {
            [Logger]::Warning("Restoration cancelled by user")
            throw "User cancelled operation"
        }
        
        # Get selected databases
        $selectedDatabases = $selector.GetSelectedDatabases()
        
        # Check disk space
        $totalSize = 0
        foreach ($db in $selectedDatabases) {
            $totalSize += $db.SizeBytes
        }
        
        $minFreeSpaceBytes = $this.Config.MinimumFreeSpaceGB * 1GB
        $requiredSpace = $totalSize * 2 + $minFreeSpaceBytes
        $availableSpace = [FileOperationsManager]::GetAvailableSpace($tempRestorePath)
        
        [Logger]::Info("`n=== Checking Disk Space ===")
        Write-Host "  Selected backups size: $([math]::Round($totalSize / 1GB, 2)) GB" -ForegroundColor Gray
        Write-Host "  Available space: $([math]::Round($availableSpace / 1GB, 2)) GB" -ForegroundColor Gray
        Write-Host "  Required space: $([math]::Round($requiredSpace / 1GB, 2)) GB" -ForegroundColor Gray
        
        if ($availableSpace -lt $requiredSpace) {
            throw "Insufficient disk space. Need $([math]::Round($requiredSpace / 1GB, 2)) GB, have $([math]::Round($availableSpace / 1GB, 2)) GB"
        }
        
        [Logger]::Success("Sufficient disk space available")
        
        # Clean destination folder before copying
        [FileOperationsManager]::CleanDestinationFolder($tempRestorePath)
        
        # Copy selected backup files
        [Logger]::Info("`n=== Copying Selected Backup Files ===")
        
        $copiedFiles = [System.Collections.ArrayList]::new()
        $successCount = 0
        $failCount = 0
        
        foreach ($db in $selectedDatabases) {
            $fileName = [System.IO.Path]::GetFileName($db.FilePath)
            $destFile = Join-Path $tempRestorePath $fileName
            
            Write-Host "Copying $fileName... " -NoNewline
            
            try {
                Copy-Item -Path $db.FilePath -Destination $destFile -Force
                Write-Host "OK" -ForegroundColor Green
                
                # CRITICAL: Use TargetDatabaseName for actual database operations
                [void]$copiedFiles.Add([PSCustomObject]@{
                    OriginalPath = $db.FilePath
                    TempPath = $destFile
                    Name = $fileName
                    DatabaseName = $db.TargetDatabaseName  # Use stripped/renamed name
                    DisplayName = $db.DisplayName          # Keep for logging
                    OriginalName = $db.OriginalName        # Keep for reference
                    Size = $db.SizeBytes
                })
                
                $successCount++
            } catch {
                Write-Host "FAILED" -ForegroundColor Red
                [Logger]::Warning("  Failed to copy $fileName`: $($_.Exception.Message)")
                $failCount++
            }
        }
        
        [Logger]::Success("Copied $successCount file(s) successfully")
        
        if ($failCount -gt 0) {
            [Logger]::Warning("Failed to copy $failCount file(s)")
        }
        
        if ($copiedFiles.Count -eq 0) {
            throw "No files successfully copied"
        }
        
        # Show what will be restored
        if ($copiedFiles.Count -gt 0) {
            [Logger]::Info("`n=== Databases to be Restored ===")
            foreach ($file in $copiedFiles) {
                if ($file.DisplayName -ne $file.DatabaseName) {
                    Write-Host "  $($file.DisplayName) " -NoNewline -ForegroundColor White
                    Write-Host "→ " -NoNewline -ForegroundColor DarkGray
                    Write-Host "$($file.DatabaseName)" -ForegroundColor Yellow
                } else {
                    Write-Host "  $($file.DatabaseName)" -ForegroundColor White
                }
            }
        }
        
        # Restore databases
        $results = $this.RestoreManager.RestoreAllDatabases($copiedFiles)
        
        # Cleanup temp files
        [FileOperationsManager]::CleanupTempFiles($copiedFiles, $this.Config.DeleteTempFilesAfterRestore)
        
        # Display summary
        $this.DisplaySummary($results)
    }
    
    [void] DisplaySummary([System.Collections.ArrayList]$Results) {
        [Logger]::Prompt("`n==========================================================================")
        [Logger]::Prompt("                       RESTORATION SUMMARY                                ")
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
        
        if ($successCount -eq $Results.Count) {
            [Logger]::Success("`nAll databases restored successfully!")
        } elseif ($successCount -gt 0) {
            [Logger]::Warning("`nSome databases restored with errors. Check details above.")
        } else {
            [Logger]::Error("`nAll restorations failed. Check errors above.")
        }
    }
}