# ============================================================================
# MODULE MANAGEMENT
# ============================================================================
class ModuleManager {
    static [bool] EnsureRequiredModules([string[]]$ModuleNames) {
        [Logger]::Info("`n=== Checking Required Modules ===")
        
        $missingModules = @()
        
        foreach ($moduleName in $ModuleNames) {
            Write-Host "Checking for module: $moduleName... " -NoNewline
            
            if (Get-Module -ListAvailable -Name $moduleName) {
                Write-Host "Found" -ForegroundColor Green
            }
            elseif ($moduleName -eq 'SqlServer' -and (Get-Command Invoke-Sqlcmd -ErrorAction SilentlyContinue)) {
                Write-Host "Found (pre-installed)" -ForegroundColor Green
            }
            else {
                Write-Host "Missing" -ForegroundColor Red
                $missingModules += $moduleName
            }
        }
        
        if ($missingModules.Count -eq 0) {
            [Logger]::Success("All required modules are available!")
            return $true
        }
        
        return [ModuleManager]::InstallMissingModules($missingModules)
    }
    
    static [bool] InstallMissingModules([string[]]$ModuleNames) {
        [Logger]::Warning("`nMissing modules: $($ModuleNames -join ', ')")
        
        Write-Host "`nWould you like to install the missing modules?" -ForegroundColor Magenta
        Write-Host "  [A] Install All" -ForegroundColor White
        Write-Host "  [N] No, exit script" -ForegroundColor White
        
        $choice = Read-Host "`nYour choice (A/N)"
        
        if ($choice.ToUpper() -ne 'A') {
            [Logger]::Warning("Script cannot proceed without required modules. Exiting.")
            return $false
        }
        
        [Logger]::Info("`nInstalling modules...")
        
        try {
            Write-Host "Checking NuGet provider... " -NoNewline
            $nuget = Get-PackageProvider -Name NuGet -ErrorAction SilentlyContinue
            if (-not $nuget) {
                Write-Host "Installing" -ForegroundColor Yellow
                Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope CurrentUser | Out-Null
            } else {
                Write-Host "OK" -ForegroundColor Green
            }
        } catch {
            [Logger]::Warning("Could not install NuGet provider`: $($_.Exception.Message)")
        }
        
        foreach ($moduleName in $ModuleNames) {
            try {
                Write-Host "Installing $moduleName... " -NoNewline
                Install-Module -Name $moduleName -Scope CurrentUser -Force -AllowClobber -SkipPublisherCheck
                Write-Host "Success" -ForegroundColor Green
            } catch {
                [Logger]::Error("Failed to install ${moduleName}`: $($_.Exception.Message)")
                return $false
            }
        }
        
        [Logger]::Success("All modules installed successfully!")
        return $true
    }
}