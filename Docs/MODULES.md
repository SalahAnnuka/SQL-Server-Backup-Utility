\# Module Reference



\## Module Overview



This document provides a technical reference for each module in the SQL Restore Tool.



\## Module Index



| Module | Purpose | Dependencies |

|--------|---------|--------------|

| RestoreConfiguration | Configuration data class | None |

| Logger | Logging with configurable paths | None |

| InteractiveDatabaseSelector | Database selection UI | Logger |

| ModuleManager | PowerShell module management | Logger |

| ConfigurationManager | Config file handling | RestoreConfiguration, Logger |

| SqlConnectionManager | SQL Server operations | Logger |

| FileOperationsManager | File and disk operations | Logger |

| DatabaseRestoreManager | Database restore logic | SqlConnectionManager, Logger |

| DatabaseBackupManager | Database backup logic | SqlConnectionManager, Logger |

| RestoreOrchestrator | Restore workflow | All of the above |

| BackupOrchestrator | Backup workflow | All of the above |



---



\## RestoreConfiguration.ps1



\### Purpose

Defines the configuration data structure for the tool.



\### Class: RestoreConfiguration



\*\*Properties:\*\*

```powershell

\[string] $ServerInstance           # SQL Server instance name

\[string] $Username                 # SQL Auth username

\[string] $Password                 # SQL Auth password

\[int] $QueryTimeout                # Timeout in seconds

\[string] $BackupFileExtension      # File pattern (\*.bak)

\[string] $BackupPath               # Source backup folder

\[string] $TempRestorePath          # Temp folder for operations

\[bool] $DeleteTempFilesAfterRestore # Auto-cleanup flag

\[long] $MinimumFreeSpaceGB         # Required free space

\[bool] $FastRestore                # Performance mode flag

\[string] $BackupDestinationPath    # Backup output folder

\[bool] $CompressBackups            # Compression flag

\[string] $LogsPath                 # Log file directory

```



\*\*Constructor:\*\*

```powershell

RestoreConfiguration()  # Creates instance with default values

```



\*\*Usage Example:\*\*

```powershell

$config = \[RestoreConfiguration]::new()

$config.ServerInstance = "MYSERVER\\\\INSTANCE1"

$config.LogsPath = "C:\\\\Logs"

```



---



\## Logger.ps1



\### Purpose

Centralized logging system with configurable output path and CSV export.



\### Class: Logger



\*\*Static Properties:\*\*

```powershell

\[System.Collections.ArrayList] $LogEntries  # Collection of log entries

\[string] $LogsPath                           # Output directory for logs

```



\*\*Static Methods:\*\*



\#### SetLogsPath

```powershell

\[void] SetLogsPath(\[string]$Path)

```

Sets the logs output directory.



\*\*Parameters:\*\*

\- `$Path` - Directory path (relative or absolute)



\*\*Example:\*\*

```powershell

\[Logger]::SetLogsPath("C:\\\\MyLogs")

```



\#### Info

```powershell

\[void] Info(\[string]$Message)

```

Logs informational message in cyan.



\#### Success

```powershell

\[void] Success(\[string]$Message)

```

Logs success message in green.



\#### Warning

```powershell

\[void] Warning(\[string]$Message)

```

Logs warning message in yellow.



\#### Error

```powershell

\[void] Error(\[string]$Message)

```

Logs error message in red.



\#### Prompt

```powershell

\[void] Prompt(\[string]$Message)

```

Logs prompt message in magenta.



\#### SaveLog

```powershell

\[string] SaveLog(\[string]$ScriptPath, \[string]$Prefix)

```

Saves log entries to CSV file.



\*\*Parameters:\*\*

\- `$ScriptPath` - Base script directory

\- `$Prefix` - Log file prefix (e.g., "restore", "backup")



\*\*Returns:\*\* Full path to created log file



\*\*Example:\*\*

```powershell

$logPath = \[Logger]::SaveLog($ScriptPath, "restore")

```



\#### ClearLog

```powershell

\[void] ClearLog()

```

Clears all log entries from memory.



---



\## InteractiveDatabaseSelector.ps1



\### Purpose

Provides interactive UI for selecting and renaming databases.



\### Class: DatabaseItem



\*\*Properties:\*\*

```powershell

\[int] $Index                # Display index

\[string] $OriginalName      # Original database name

\[string] $DisplayName       # Display/renamed name

\[string] $FilePath          # Full file path

\[long] $SizeBytes           # Size in bytes

\[bool] $IsRenamed           # Rename flag

\[bool] $IsSelected          # Selection flag

```



\### Class: InteractiveDatabaseSelector



\*\*Properties:\*\*

```powershell

\[System.Collections.ArrayList] $DatabaseItems  # Collection of database items

```



\*\*Methods:\*\*



\#### AddDatabase

```powershell

\[void] AddDatabase(\[string]$Name, \[string]$Path, \[long]$Size)

```

Adds a database to the selection list.



\#### DisplayDatabaseList

```powershell

\[void] DisplayDatabaseList(\[string]$Title)

```

Displays formatted list of databases.



\#### SelectDatabases

```powershell

\[bool] SelectDatabases()

```

Interactive selection interface. Returns true if selection confirmed.



\*\*User Commands:\*\*

\- Numbers (1,2,5): Select specific databases

\- `A`: Select all

\- `R`: Rename a database

\- `C`: Continue with selection



\#### GetSelectedDatabases

```powershell

\[System.Collections.ArrayList] GetSelectedDatabases()

```

Returns collection of selected database items.



\#### ShowFinalConfirmation

```powershell

\[bool] ShowFinalConfirmation()

```

Shows confirmation dialog. Returns true if user confirms.



\*\*Example:\*\*

```powershell

$selector = \[InteractiveDatabaseSelector]::new()

$selector.AddDatabase("MyDB", "C:\\\\Backups\\\\MyDB.bak", 1024000)

$selector.SelectDatabases()

$selected = $selector.GetSelectedDatabases()

```



---



\## ModuleManager.ps1



\### Purpose

Manages PowerShell module installation and verification.



\### Class: ModuleManager



\*\*Static Methods:\*\*



\#### EnsureRequiredModules

```powershell

\[bool] EnsureRequiredModules(\[string\[]]$ModuleNames)

```

Checks for required modules and offers to install if missing.



\*\*Returns:\*\* True if all modules available, false otherwise



\#### InstallMissingModules

```powershell

\[bool] InstallMissingModules(\[string\[]]$ModuleNames)

```

Installs missing PowerShell modules with user confirmation.



\*\*Example:\*\*

```powershell

$required = @('SqlServer')

\[ModuleManager]::EnsureRequiredModules($required)

```



---



\## ConfigurationManager.ps1



\### Purpose

Handles loading and creating configuration files.



\### Class: ConfigurationManager



\*\*Static Methods:\*\*



\#### LoadConfiguration

```powershell

\[RestoreConfiguration] LoadConfiguration(\[string]$ConfigPath)

```

Loads configuration from JSON file or creates default if missing.



\*\*Returns:\*\* RestoreConfiguration instance



\*\*Throws:\*\* Exception if config parsing fails



\#### CreateDefaultConfig

```powershell

\[RestoreConfiguration] CreateDefaultConfig(\[string]$ConfigPath)

```

Creates default configuration file and throws exception to prompt user review.



\*\*Example:\*\*

```powershell

$config = \[ConfigurationManager]::LoadConfiguration("config.json")

Write-Host $config.ServerInstance

```



---



\## SqlConnectionManager.ps1



\### Purpose

Manages SQL Server connections and operations.



\### Class: SqlConnectionManager



\*\*Properties:\*\*

```powershell

\[string] $ServerInstance    # Server instance name

\[string] $Username          # SQL Auth username

\[string] $Password          # SQL Auth password

```



\*\*Constructor:\*\*

```powershell

SqlConnectionManager(\[string]$ServerInstance, \[string]$Username, \[string]$Password)

```



\*\*Methods:\*\*



\#### TestConnection

```powershell

\[bool] TestConnection()

```

Tests SQL Server connectivity.



\#### ExecuteQuery

```powershell

\[object] ExecuteQuery(\[string]$Query)

```

Executes query and returns results.



\#### ExecuteNonQuery

```powershell

\[void] ExecuteNonQuery(\[string]$Query, \[int]$Timeout)

```

Executes query without returning results.



\#### GetSqlAccessiblePath

```powershell

\[string] GetSqlAccessiblePath()

```

Auto-detects SQL Server accessible directory.



\*\*Returns:\*\* Path to SQL-accessible temp directory



\*\*Example:\*\*

```powershell

$conn = \[SqlConnectionManager]::new(".", "", "")

$conn.TestConnection()

$result = $conn.ExecuteQuery("SELECT @@VERSION")

```



---



\## FileOperationsManager.ps1



\### Purpose

Handles file operations and disk space management.



\### Class: FileOperationsManager



\*\*Static Methods:\*\*



\#### GetDirectorySize

```powershell

\[long] GetDirectorySize(\[string]$Path)

```

Calculates total size of directory in bytes.



\#### GetAvailableSpace

```powershell

\[long] GetAvailableSpace(\[string]$Path)

```

Gets available free space on drive in bytes.



\#### CheckDiskSpace

```powershell

\[bool] CheckDiskSpace(\[string]$SourcePath, \[string]$DestPath, \[long]$MinFreeSpaceBytes)

```

Validates sufficient disk space for operations.



\#### CopyBackupFiles

```powershell

\[System.Collections.ArrayList] CopyBackupFiles(\[string]$SourcePath, \[string]$DestPath, \[string]$Pattern)

```

Copies backup files matching pattern.



\#### CleanupTempFiles

```powershell

\[void] CleanupTempFiles(\[System.Collections.ArrayList]$Files, \[bool]$DeleteFiles)

```

Removes temporary files after operations.



\#### CleanDestinationFolder

```powershell

\[void] CleanDestinationFolder(\[string]$DestPath)

```

Cleans old .bak files from destination.



\*\*Example:\*\*

```powershell

$size = \[FileOperationsManager]::GetDirectorySize("C:\\\\Backups")

$hasSpace = \[FileOperationsManager]::CheckDiskSpace("C:\\\\Source", "D:\\\\Dest", 10GB)

```



---



\## DatabaseRestoreManager.ps1



\### Purpose

Handles database restore operations with automatic file relocation.



\### Class: DatabaseRestoreManager



\*\*Properties:\*\*

```powershell

\[SqlConnectionManager] $SqlConnection  # SQL connection

\[int] $Timeout                          # Operation timeout

\[bool] $FastRestore                     # Performance mode

```



\*\*Constructor:\*\*

```powershell

DatabaseRestoreManager(\[SqlConnectionManager]$SqlConnection, \[int]$Timeout, \[bool]$FastRestore)

```



\*\*Methods:\*\*



\#### DropDatabaseIfExists

```powershell

\[void] DropDatabaseIfExists(\[string]$DatabaseName)

```

Drops database if it exists (sets to single-user first).



\#### RestoreDatabase

```powershell

\[void] RestoreDatabase(\[string]$BackupPath, \[string]$DatabaseName)

```

Restores database with automatic file relocation.



\*\*Features:\*\*

\- Auto-detects file locations from backup

\- Generates WITH MOVE clauses

\- Performance optimizations based on FastRestore flag



\#### RestoreAllDatabases

```powershell

\[System.Collections.ArrayList] RestoreAllDatabases(\[System.Collections.ArrayList]$BackupFiles)

```

Restores multiple databases and returns results.



\*\*Example:\*\*

```powershell

$manager = \[DatabaseRestoreManager]::new($sqlConn, 300, $true)

$manager.RestoreDatabase("C:\\\\Backup.bak", "MyDatabase")

```



---



\## DatabaseBackupManager.ps1



\### Purpose

Handles database backup operations.



\### Class: DatabaseBackupManager



\*\*Properties:\*\*

```powershell

\[SqlConnectionManager] $SqlConnection  # SQL connection

\[int] $Timeout                          # Operation timeout

\[bool] $CompressBackups                 # Compression flag

```



\*\*Constructor:\*\*

```powershell

DatabaseBackupManager(\[SqlConnectionManager]$SqlConnection, \[int]$Timeout, \[bool]$CompressBackups)

```



\*\*Methods:\*\*



\#### GetDatabases

```powershell

\[System.Collections.ArrayList] GetDatabases()

```

Retrieves list of user databases from SQL Server.



\*\*Returns:\*\* Collection with Name, SizeMB, SizeBytes, RecoveryModel, State



\#### BackupDatabase

```powershell

\[void] BackupDatabase(\[string]$DatabaseName, \[string]$BackupPath)

```

Backs up single database.



\#### BackupDatabases

```powershell

\[System.Collections.ArrayList] BackupDatabases(\[System.Collections.ArrayList]$Databases, \[string]$TempPath)

```

Backs up multiple databases and returns results.



\*\*Example:\*\*

```powershell

$manager = \[DatabaseBackupManager]::new($sqlConn, 300, $true)

$databases = $manager.GetDatabases()

$manager.BackupDatabase("MyDB", "C:\\\\Backup\\\\MyDB.bak")

```



---



\## RestoreOrchestrator.ps1



\### Purpose

Orchestrates the complete restore workflow.



\### Class: RestoreOrchestrator



\*\*Properties:\*\*

```powershell

\[RestoreConfiguration] $Config          # Configuration

\[SqlConnectionManager] $SqlConnection   # SQL connection

\[DatabaseRestoreManager] $RestoreManager # Restore manager

\[string] $ScriptPath                     # Script base path

```



\*\*Constructor:\*\*

```powershell

RestoreOrchestrator(\[RestoreConfiguration]$Config, \[string]$ScriptPath)

```



\*\*Methods:\*\*



\#### Execute

```powershell

\[void] Execute()

```

Executes complete restore workflow:

1\. Test SQL connection

2\. Detect temp path

3\. Scan for backup files

4\. Interactive selection

5\. Disk space validation

6\. Copy files

7\. Restore databases

8\. Cleanup

9\. Display summary



\#### DisplaySummary

```powershell

\[void] DisplaySummary(\[System.Collections.ArrayList]$Results)

```

Shows formatted summary of operations.



\*\*Example:\*\*

```powershell

$orchestrator = \[RestoreOrchestrator]::new($config, $scriptPath)

$orchestrator.Execute()

```



---



\## BackupOrchestrator.ps1



\### Purpose

Orchestrates the complete backup workflow.



\### Class: BackupOrchestrator



\*\*Properties:\*\*

```powershell

\[RestoreConfiguration] $Config          # Configuration

\[SqlConnectionManager] $SqlConnection   # SQL connection

\[DatabaseBackupManager] $BackupManager  # Backup manager

\[string] $ScriptPath                     # Script base path

```



\*\*Constructor:\*\*

```powershell

BackupOrchestrator(\[RestoreConfiguration]$Config, \[string]$ScriptPath)

```



\*\*Methods:\*\*



\#### Execute

```powershell

\[void] Execute()

```

Executes complete backup workflow:

1\. Test SQL connection

2\. Scan databases

3\. Interactive selection

4\. Confirmation

5\. Detect temp path

6\. Disk space validation

7\. Backup databases

8\. Move to destination

9\. Display summary



\#### DisplaySummary

```powershell

\[void] DisplaySummary(\[System.Collections.ArrayList]$Results, \[string]$DestPath)

```

Shows formatted summary with backup location.



\*\*Example:\*\*

```powershell

$orchestrator = \[BackupOrchestrator]::new($config, $scriptPath)

$orchestrator.Execute()

```



---



\## Module Loading Order



The main script loads modules in this specific order to satisfy dependencies:



1\. \*\*RestoreConfiguration\*\* - Base configuration class (no dependencies)

2\. \*\*Logger\*\* - Logging (depends on none)

3\. \*\*InteractiveDatabaseSelector\*\* - UI (depends on Logger)

4\. \*\*ModuleManager\*\* - Module management (depends on Logger)

5\. \*\*ConfigurationManager\*\* - Config loading (depends on RestoreConfiguration, Logger)

6\. \*\*SqlConnectionManager\*\* - SQL operations (depends on Logger)

7\. \*\*FileOperationsManager\*\* - File operations (depends on Logger)

8\. \*\*DatabaseRestoreManager\*\* - Restore logic (depends on SqlConnectionManager, Logger)

9\. \*\*DatabaseBackupManager\*\* - Backup logic (depends on SqlConnectionManager, Logger)

10\. \*\*RestoreOrchestrator\*\* - Restore workflow (depends on all above)

11\. \*\*BackupOrchestrator\*\* - Backup workflow (depends on all above)



---



\## Best Practices for Module Development



\### 1. Follow Naming Conventions

\- Classes: PascalCase (e.g., `SqlConnectionManager`)

\- Methods: PascalCase (e.g., `ExecuteQuery`)

\- Parameters: PascalCase (e.g., `$ServerInstance`)

\- Private variables: camelCase with `$this.` prefix



\### 2. Use Logger Consistently

```powershell

\[Logger]::Info("Starting operation...")

\[Logger]::Success("Operation completed")

\[Logger]::Warning("Potential issue detected")

\[Logger]::Error("Operation failed")

```



\### 3. Handle Errors Properly

```powershell

try {

&nbsp;   # Operation

&nbsp;   \[Logger]::Success("Success")

} catch {

&nbsp;   \[Logger]::Error("Error: $($\_.Exception.Message)")

&nbsp;   throw

}

```



\### 4. Document Methods

```powershell

\# Restores database from backup file

\# Parameters:

\#   $BackupPath - Full path to .bak file

\#   $DatabaseName - Target database name

\[void] RestoreDatabase(\[string]$BackupPath, \[string]$DatabaseName) {

&nbsp;   # Implementation

}

```



\### 5. Return Structured Results

```powershell

\[PSCustomObject]@{

&nbsp;   Database = $dbName

&nbsp;   Status = "Success"

&nbsp;   Message = "Restored successfully"

&nbsp;   SizeMB = $size

}

```



---



\## Testing Individual Modules



You can test modules independently:



```powershell

\# Load just the modules you need

. .\\Modules\\Logger.ps1

. .\\Modules\\FileOperationsManager.ps1



\# Test

\[Logger]::Info("Testing file operations...")

$size = \[FileOperationsManager]::GetDirectorySize("C:\\\\Backups")

\[Logger]::Success("Directory size: $size bytes")

```



---



For usage examples, see `QUICKSTART.md` and `README.md`.

