# ============================================================================
# SQL SERVER CONNECTION MANAGER
# ============================================================================
class SqlConnectionManager {
    [string]$ServerInstance
    [string]$Username
    [string]$Password
    
    SqlConnectionManager([string]$ServerInstance, [string]$Username, [string]$Password) {
        $this.ServerInstance = $ServerInstance
        $this.Username = $Username
        $this.Password = $Password
    }
    
    [bool] TestConnection() {
        [Logger]::Info("`n=== Testing SQL Server Connection ===")
        Write-Host "Connecting to: $($this.ServerInstance)" -ForegroundColor Cyan
        
        try {
            $testQuery = "SELECT @@VERSION AS Version, @@SERVERNAME AS ServerName, SERVERPROPERTY('InstanceDefaultDataPath') AS DefaultDataPath"
            $result = $this.ExecuteQuery($testQuery)
            
            [Logger]::Success("Connection successful!")
            Write-Host "  Server: $($result.ServerName)" -ForegroundColor Gray
            Write-Host "  Version: $($result.Version.Split("`n")[0])" -ForegroundColor Gray
            
            return $true
        } catch {
            [Logger]::Error("Connection failed`: $($_.Exception.Message)")
            return $false
        }
    }
    
    [object] ExecuteQuery([string]$Query) {
        if ([string]::IsNullOrWhiteSpace($this.Username)) {
            return Invoke-Sqlcmd -ServerInstance $this.ServerInstance -Query $Query -ErrorAction Stop
        } else {
            return Invoke-Sqlcmd -ServerInstance $this.ServerInstance -Username $this.Username -Password $this.Password -Query $Query -ErrorAction Stop
        }
    }
    
    [void] ExecuteNonQuery([string]$Query, [int]$Timeout) {
        if ([string]::IsNullOrWhiteSpace($this.Username)) {
            Invoke-Sqlcmd -ServerInstance $this.ServerInstance -Query $Query -QueryTimeout $Timeout -ErrorAction Stop | Out-Null
        } else {
            Invoke-Sqlcmd -ServerInstance $this.ServerInstance -Username $this.Username -Password $this.Password -Query $Query -QueryTimeout $Timeout -ErrorAction Stop | Out-Null
        }
    }
    
    [string] GetSqlAccessiblePath() {
        [Logger]::Info("`n=== Detecting SQL Server Accessible Path ===")
        
        try {
            # Strategy 1: Try SQL Server's default backup directory
            $query = "EXEC master.dbo.xp_instance_regread N'HKEY_LOCAL_MACHINE', N'Software\Microsoft\MSSQLServer\MSSQLServer', N'BackupDirectory'"
            try {
                $result = $this.ExecuteQuery($query)
                if ($result.Data) {
                    $backupPath = $result.Data
                    [Logger]::Success("Found SQL Server backup directory: $backupPath")
                    
                    $tempRestorePath = Join-Path $backupPath "TempRestore"
                    
                    if (-not (Test-Path $tempRestorePath)) {
                        New-Item -Path $tempRestorePath -ItemType Directory -Force -ErrorAction Stop | Out-Null
                        [Logger]::Success("Created temp restore directory: $tempRestorePath")
                    }
                    
                    # Test write access
                    $testFile = Join-Path $tempRestorePath "test.tmp"
                    "test" | Out-File -FilePath $testFile -ErrorAction Stop
                    Remove-Item -Path $testFile -Force
                    
                    return $tempRestorePath
                }
            } catch {
                [Logger]::Warning("Cannot use SQL backup directory`: $($_.Exception.Message)")
            }
            
            # Strategy 2: Try C:\SQLTemp (create if needed)
            $tempRoot = "C:\SQLTemp"
            try {
                if (-not (Test-Path $tempRoot)) {
                    New-Item -Path $tempRoot -ItemType Directory -Force -ErrorAction Stop | Out-Null
                    [Logger]::Info("Created directory: $tempRoot")
                }
                
                $tempRestorePath = Join-Path $tempRoot "Restore"
                if (-not (Test-Path $tempRestorePath)) {
                    New-Item -Path $tempRestorePath -ItemType Directory -Force -ErrorAction Stop | Out-Null
                }
                
                # Test write access
                $testFile = Join-Path $tempRestorePath "test.tmp"
                "test" | Out-File -FilePath $testFile -ErrorAction Stop
                Remove-Item -Path $testFile -Force
                
                # Try to grant SQL Server service account permissions
                $this.GrantSqlServerPermissions($tempRestorePath)
                
                [Logger]::Success("Using temp path: $tempRestorePath")
                
                return $tempRestorePath
            } catch {
                [Logger]::Warning("Cannot use C:\SQLTemp`: $($_.Exception.Message)")
            }
            
            # Strategy 3: Use system temp directory
            $systemTemp = [System.IO.Path]::GetTempPath()
            $tempRestorePath = Join-Path $systemTemp "SQLRestore"
            
            try {
                if (-not (Test-Path $tempRestorePath)) {
                    New-Item -Path $tempRestorePath -ItemType Directory -Force -ErrorAction Stop | Out-Null
                }
                
                # Test write access
                $testFile = Join-Path $tempRestorePath "test.tmp"
                "test" | Out-File -FilePath $testFile -ErrorAction Stop
                Remove-Item -Path $testFile -Force
                
                # Try to grant SQL Server service account permissions
                $this.GrantSqlServerPermissions($tempRestorePath)
                
                [Logger]::Success("Using system temp path: $tempRestorePath")
                
                return $tempRestorePath
            } catch {
                [Logger]::Error("Cannot use system temp`: $($_.Exception.Message)")
            }
            
            throw "Could not find or create an accessible temp directory. Please run as Administrator or specify TempRestorePath in config.json"
            
        } catch {
            [Logger]::Error("Failed to detect SQL accessible path`: $($_.Exception.Message)")
            throw
        }
    }
    
    [void] GrantSqlServerPermissions([string]$Path) {
        try {
            [Logger]::Info("Attempting to grant SQL Server permissions...")
            
            # Common SQL Server service account names
            $serviceAccounts = @(
                "NT SERVICE\MSSQLSERVER",
                "NT SERVICE\SQLSERVERAGENT",
                "NT AUTHORITY\NETWORK SERVICE",
                "NT AUTHORITY\SYSTEM"
            )
            
            foreach ($account in $serviceAccounts) {
                try {
                    $icaclsCmd = "icacls `"$Path`" /grant `"${account}:(OI)(CI)F`" /T /C /Q"
                    Invoke-Expression $icaclsCmd 2>$null | Out-Null
                } catch {
                    # Silently continue if permission grant fails
                }
            }
            
            [Logger]::Success("Permissions configured for SQL Server access")
        } catch {
            [Logger]::Warning("Could not automatically grant permissions. You may need to run manually:")
            [Logger]::Info("  icacls `"$Path`" /grant `"NT SERVICE\MSSQLSERVER:(OI)(CI)F`"")
        }
    }
}