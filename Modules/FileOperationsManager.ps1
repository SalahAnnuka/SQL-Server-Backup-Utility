# ============================================================================
# FILE OPERATIONS MANAGER
# ============================================================================
class FileOperationsManager {
    [RestoreConfiguration]$Config
    
    FileOperationsManager([RestoreConfiguration]$Config) {
        $this.Config = $Config
    }
    
    [string] GenerateBackupFileName([string]$DatabaseName) {
        # SQL Server backups are always .bak format
        $extension = ".bak"
        
        if ($this.Config.IncludeTimestampInBackup) {
            $timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
            return "$DatabaseName-$timestamp$extension"
        } else {
            return "$DatabaseName$extension"
        }
    }
    
    static [long] GetDirectorySize([string]$Path) {
        $size = 0
        Get-ChildItem -Path $Path -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object {
            $size += $_.Length
        }
        return $size
    }
    
    static [long] GetAvailableSpace([string]$Path) {
        $drive = (Get-Item $Path).PSDrive.Root
        $driveInfo = Get-PSDrive -Name $drive.TrimEnd(':\')
        return $driveInfo.Free
    }
    
    static [bool] CheckDiskSpace([string]$SourcePath, [string]$DestPath, [long]$MinFreeSpaceBytes) {
        [Logger]::Info("`n=== Checking Disk Space ===")
        
        $sourceSize = [FileOperationsManager]::GetDirectorySize($SourcePath)
        $sourceSizeGB = [math]::Round($sourceSize / 1GB, 2)
        
        $destDrive = (Get-Item $DestPath).PSDrive.Root
        $availableSpace = [FileOperationsManager]::GetAvailableSpace($DestPath)
        $availableSpaceGB = [math]::Round($availableSpace / 1GB, 2)
        $requiredSpaceGB = [math]::Round(($sourceSize * 2 + $MinFreeSpaceBytes) / 1GB, 2)
        
        Write-Host "  Source backup size: $sourceSizeGB GB" -ForegroundColor Gray
        Write-Host "  Available space on $destDrive $availableSpaceGB GB" -ForegroundColor Gray
        Write-Host "  Required space (2x backups + buffer): $requiredSpaceGB GB" -ForegroundColor Gray
        
        if ($availableSpace -lt ($sourceSize * 2 + $MinFreeSpaceBytes)) {
            [Logger]::Error("Insufficient disk space!")
            [Logger]::Error("Need at least $requiredSpaceGB GB, but only $availableSpaceGB GB available")
            return $false
        }
        
        [Logger]::Success("Sufficient disk space available")
        return $true
    }
    
    static [System.Collections.ArrayList] CopyBackupFiles([string]$SourcePath, [string]$DestPath, [string]$Pattern) {
        [Logger]::Info("`n=== Copying Backup Files ===")
        
        $sourceFiles = Get-ChildItem -Path $SourcePath -Filter $Pattern
        
        if ($sourceFiles.Count -eq 0) {
            [Logger]::Warning("No backup files found in: $SourcePath")
            return $null
        }
        
        [Logger]::Info("Found $($sourceFiles.Count) backup file(s) to copy")
        
        $copiedFiles = [System.Collections.ArrayList]::new()
        $successCount = 0
        $failCount = 0
        
        foreach ($file in $sourceFiles) {
            $destFile = Join-Path $DestPath $file.Name
            
            Write-Host "Copying $($file.Name)... " -NoNewline
            
            try {
                Copy-Item -Path $file.FullName -Destination $destFile -Force
                Write-Host "OK" -ForegroundColor Green
                
                [void]$copiedFiles.Add([PSCustomObject]@{
                    OriginalPath = $file.FullName
                    TempPath = $destFile
                    Name = $file.Name
                    DatabaseName = $file.BaseName
                    Size = $file.Length
                })
                
                $successCount++
            } catch {
                Write-Host "FAILED" -ForegroundColor Red
                [Logger]::Warning("  Failed to copy $($file.Name)`: $($_.Exception.Message)")
                $failCount++
            }
        }
        
        [Logger]::Success("Copied $successCount file(s) successfully")
        
        if ($failCount -gt 0) {
            [Logger]::Warning("Failed to copy $failCount file(s)")
        }
        
        return $copiedFiles
    }
    
    static [void] CleanupTempFiles([System.Collections.ArrayList]$Files, [bool]$DeleteFiles) {
        if (-not $DeleteFiles) {
            [Logger]::Info("`nSkipping temp file cleanup (DeleteTempFilesAfterRestore = false)")
            return
        }
        
        [Logger]::Info("`n=== Cleaning Up Temporary Files ===")
        
        $successCount = 0
        $failCount = 0
        
        foreach ($file in $Files) {
            if (Test-Path $file.TempPath) {
                Write-Host "Deleting $($file.Name)... " -NoNewline
                
                try {
                    Remove-Item -Path $file.TempPath -Force
                    Write-Host "OK" -ForegroundColor Green
                    $successCount++
                } catch {
                    Write-Host "FAILED" -ForegroundColor Red
                    [Logger]::Warning("  Failed to delete`: $($_.Exception.Message)")
                    $failCount++
                }
            }
        }
        
        [Logger]::Success("Deleted $successCount file(s)")
        
        if ($failCount -gt 0) {
            [Logger]::Warning("Failed to delete $failCount file(s)")
        }
    }
    
    static [void] CleanDestinationFolder([string]$DestPath) {
        [Logger]::Info("`n=== Cleaning Destination Folder ===")
        
        if (-not (Test-Path $DestPath)) {
            [Logger]::Info("Destination folder doesn't exist yet, will be created")
            return
        }
        
        $existingFiles = Get-ChildItem -Path $DestPath -Filter "*.bak" -ErrorAction SilentlyContinue
        
        if ($existingFiles.Count -eq 0) {
            [Logger]::Info("Destination folder is already clean")
            return
        }
        
        [Logger]::Warning("Found $($existingFiles.Count) old backup file(s) in destination")
        
        $deletedCount = 0
        $failedCount = 0
        
        foreach ($file in $existingFiles) {
            Write-Host "Deleting old file: $($file.Name)... " -NoNewline
            try {
                Remove-Item -Path $file.FullName -Force
                Write-Host "OK" -ForegroundColor Green
                $deletedCount++
            } catch {
                Write-Host "FAILED" -ForegroundColor Red
                $failedCount++
            }
        }
        
        [Logger]::Success("Cleaned $deletedCount old file(s) from destination")
        
        if ($failedCount -gt 0) {
            [Logger]::Warning("Failed to delete $failedCount file(s)")
        }
    }
}