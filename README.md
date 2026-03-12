# SQL Server Backup & Restore Tool

## Enterprise-Grade Database Operations Made Easy

A PowerShell-based tool for backing up and restoring SQL Server databases with enterprise features, automatic timestamp handling, and a clean user interface.

---

## ✨ Key Features

### Smart Backup Management
- **Automatic Timestamp Control** - Choose timestamped (`MyDB-20260216-143052.bak`) or rolling (`MyDB.bak`) backups
- **Native Compression** - SQL Server native compression for smaller backups
- **Progress Tracking** - Real-time progress indicators during operations
- **Disk Space Validation** - Automatic pre-flight checks prevent failures

### Intelligent Restore
- **Automatic Timestamp Stripping** - Backups with timestamps restore as clean database names
- **Interactive Selection** - Browse, filter, and select multiple databases
- **Database Renaming** - Rename databases during restore selection
- **Automatic Path Detection** - Finds SQL Server accessible paths automatically

### Enterprise Safety
- **Pre-Operation Validation** - Connection, space, and permission checks
- **Comprehensive Logging** - CSV logs with full operation details
- **Error Recovery** - Graceful handling with clear error messages
- **Configurable Timeouts** - Adjustable for large databases

### Modern Architecture
- **Modular Design** - Clean class-based PowerShell modules
- **Commented Configuration** - Self-documenting JSON config
- **Batch Launchers** - Run with or without admin privileges
- **Cross-Version Support** - Works with SQL Server 2008 through 2022+

---

## 📋 Requirements

- **Windows PowerShell 5.1** or later
- **SQL Server 2008+** (any edition)
- **SqlServer PowerShell Module** (auto-installed if missing)
- **Network Access** to SQL Server instance
- **File System Permissions** for backup/restore paths

---

## 🚀 Quick Start

### 1. Download and Extract
```
SQLServerBackupTool/
├── SqlServer-BackupRestore.ps1    # Main script
├── config.json                     # Configuration
├── Run.bat                         # Standard launcher
├── RunAsAdmin.bat                  # Elevated launcher
└── Modules/                        # Core modules
    ├── InteractiveDatabaseSelector.ps1
    ├── RestoreConfiguration.ps1
    ├── ConfigurationManager.ps1
    ├── FileOperationsManager.ps1
    ├── SqlConnectionManager.ps1
    ├── DatabaseBackupManager.ps1
    ├── DatabaseRestoreManager.ps1
    ├── RestoreOrchestrator.ps1
    ├── BackupOrchestrator.ps1
    ├── Logger.ps1
    └── ModuleManager.ps1
```

### 2. Configure Connection
Edit `config.json`:
```json
{
  "ServerInstance": ".",              // Local default instance
  "Username": "",                     // Empty = Windows Auth
  "Password": "",                     // Empty = Windows Auth
  "BackupPath": "DatabasesToRestore", // Where restore finds backups
  "BackupDestinationPath": "BackupsDestination", // Where backups are saved
  "IncludeTimestampInBackup": true    // true = timestamped filenames
}
```

### 3. Run
Double-click `Run.bat` or `RunAsAdmin.bat`

---

## 💡 Usage Examples

### Restore Databases

1. Place `.bak` files in `DatabasesToRestore\` folder
2. Run `Run.bat`
3. Choose **Option 1: Restore Databases**
4. Select databases from the list:
   - `1,3,5` - Select specific databases
   - `1-5` - Select range
   - `A` - Select all
   - `R` - Rename a database
5. Confirm and watch the progress

**Example Restore Flow:**
```
Found backup files:
  [ ] 1. MyDatabase-20260216-143052  (125.50 MB)
  [ ] 2. AppDB-20260215-090000       (89.25 MB)
  [ ] 3. TestDB                      (12.00 MB)

Your choice: 1,3

Final Confirmation:
  • MyDatabase-20260216-143052 (125.50 MB)
    → Will be restored as: MyDatabase
  • TestDB (12.00 MB)

Proceed? (Y/N): Y

[Restoring...]
✓ MyDatabase restored successfully
✓ TestDB restored successfully
```

### Backup Databases

1. Run `Run.bat`
2. Choose **Option 2: Backup Databases**
3. Select databases to backup
4. Confirm operation
5. Backups saved to `BackupsDestination\`

**Backup Naming:**
- `IncludeTimestampInBackup: true` → `MyDB-20260216-143052.bak`
- `IncludeTimestampInBackup: false` → `MyDB.bak` (overwrites previous)

---

## ⚙️ Configuration

### Connection Settings

| Option | Description | Example |
|--------|-------------|---------|
| `ServerInstance` | SQL Server instance | `.` (local), `SERVERNAME\\INSTANCE` |
| `Username` | SQL login (empty = Windows Auth) | `""` or `"sa"` |
| `Password` | Password | `""` or `"YourPassword"` |
| `QueryTimeout` | Max seconds per query | `300` (5 min), `0` (unlimited) |

### Path Settings

| Option | Description | Example |
|--------|-------------|---------|
| `BackupPath` | Restore source folder | `"DatabasesToRestore"` |
| `BackupDestinationPath` | Backup output folder | `"BackupsDestination"` |
| `TempRestorePath` | Temp folder (empty = auto) | `""` or `"C:\\SQLTemp"` |

### Backup Settings

| Option | Description | Default |
|--------|-------------|---------|
| `BackupFileExtension` | File filter for restore | `"*.bak"` |
| `IncludeTimestampInBackup` | Add timestamps to backups | `true` |
| `CompressBackups` | Use SQL compression | `true` |

### Restore Settings

| Option | Description | Default |
|--------|-------------|---------|
| `FastRestore` | WITH RECOVERY mode | `true` |
| `DeleteTempFilesAfterRestore` | Clean up temp files | `true` |

### System Settings

| Option | Description | Default |
|--------|-------------|---------|
| `MinimumFreeSpaceGB` | Min free space required | `10` |
| `LogsPath` | CSV log location | `"Logs"` |

For full configuration reference, see [CONFIGURATION_GUIDE.md](CONFIGURATION_GUIDE.md).

---

## 🎯 Common Scenarios

### Daily Production Backup
```json
{
  "ServerInstance": "PRODSERVER",
  "BackupDestinationPath": "\\\\NAS\\SQLBackups",
  "IncludeTimestampInBackup": true,
  "CompressBackups": true,
  "MinimumFreeSpaceGB": 100
}
```

Schedule with Windows Task Scheduler to run nightly.

### Clone Production to Development
**Production Server** - Backup:
```json
{
  "ServerInstance": "PROD",
  "BackupDestinationPath": "\\\\SharedStorage\\ProdBackups"
}
```

**Development Server** - Restore:
```json
{
  "ServerInstance": "DEV",
  "BackupPath": "\\\\SharedStorage\\ProdBackups",
  "BackupFileExtension": "*-20260216-*.bak"  // Today's backups only
}
```

### Disaster Recovery
```json
{
  "ServerInstance": "BACKUPSERVER",
  "BackupPath": "\\\\OffSiteStorage\\Backups",
  "TempRestorePath": "D:\\FastDisk\\Temp",
  "QueryTimeout": 0,
  "FastRestore": true
}
```

---

## 🔍 Logs and Troubleshooting

### Log Files
All operations create timestamped CSV logs in `Logs\`:
```
restore-log-20260216-143052.csv
backup-log-20260216-150033.csv
```

### Common Issues

**"Cannot connect to SQL Server"**
- Check `ServerInstance` in config
- Verify SQL Server is running: `services.msc`
- Test connection: `sqlcmd -S . -Q "SELECT @@VERSION"`

**"Insufficient disk space"**
- Free up space on the target drive
- Or reduce `MinimumFreeSpaceGB` in config

**"Access denied" on temp path**
- Leave `TempRestorePath` empty for auto-detection
- Or use a path the SQL Server service account can access

**"Query timeout expired"**
- Increase `QueryTimeout` in config
- Or set to `0` for unlimited

**Database name still has timestamp**
- Verify you've updated all modules from the upgrade package
- Check that `RestoreOrchestrator.ps1` uses `TargetDatabaseName`

For complete troubleshooting guide, see [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

---

## 📚 Documentation

- **[QUICKSTART.md](QUICKSTART.md)** - Step-by-step setup guide
- **[CONFIGURATION_GUIDE.md](CONFIGURATION_GUIDE.md)** - All configuration options explained
- **[IMPLEMENTATION_GUIDE.md](IMPLEMENTATION_GUIDE.md)** - Technical details and upgrade instructions
- **[TROUBLESHOOTING.md](TROUBLESHOOTING.md)** - Common problems and solutions

---

## 🔧 Advanced Features

### Automatic Timestamp Stripping
Backups with timestamps (`MyDB-20260216-143052.bak`) automatically restore as clean database names (`MyDB`). The full timestamp remains visible in the selection menu for identification.

### Multiple Backup Patterns
Use `BackupFileExtension` to filter:
- `"*.bak"` - All backup files
- `"Prod*.bak"` - Only production backups
- `"MyDB.bak"` - Specific database only
- `"*-20260216-*.bak"` - Today's backups only

### Network Share Support
Backup and restore directly from UNC paths:
```json
{
  "BackupPath": "\\\\NAS\\SQLBackups\\Production",
  "BackupDestinationPath": "\\\\NAS\\SQLBackups\\Archive"
}
```

### Custom Database Naming
During restore selection, press `R` to rename any database before restoring.

---

## 🏗️ Architecture

### Module Overview
- **RestoreConfiguration** - Configuration data model
- **ConfigurationManager** - Loads and validates config
- **SqlConnectionManager** - SQL Server connectivity
- **FileOperationsManager** - File and disk operations
- **DatabaseBackupManager** - Backup execution
- **DatabaseRestoreManager** - Restore execution
- **InteractiveDatabaseSelector** - User interface for selection
- **BackupOrchestrator** - Backup workflow coordination
- **RestoreOrchestrator** - Restore workflow coordination
- **Logger** - Logging and console output
- **ModuleManager** - Dependency management

### Workflow

**Backup Flow:**
```
User Selection → Disk Check → SQL Backup → Move to Destination → Log → Summary
```

**Restore Flow:**
```
Scan Files → User Selection → Copy to Temp → SQL Restore → Cleanup → Log → Summary
```

---

## 📊 Performance Tips

### For Large Databases (>100 GB)
```json
{
  "QueryTimeout": 0,
  "TempRestorePath": "E:\\FastSSD\\Temp",
  "CompressBackups": true
}
```

### For Slow Networks
```json
{
  "CompressBackups": true,
  "TempRestorePath": "C:\\LocalTemp"
}
```

### Maximum Speed
```json
{
  "CompressBackups": false,
  "QueryTimeout": 0,
  "FastRestore": true
}
```

---

## 🔐 Security

- **Windows Authentication** (recommended) - No passwords in config
- **SQL Authentication** - Passwords stored in plaintext config file
- **File Permissions** - Protect `config.json` with NTFS permissions
- **Audit Logs** - All operations logged with timestamps
- **Service Account** - SQL Server service account needs read/write access to paths

---

## 📋 Version History

### v3.0 (Latest)
- ✅ Automatic timestamp stripping on restore
- ✅ Configurable backup naming with `IncludeTimestampInBackup`
- ✅ Clean commented configuration file
- ✅ Enhanced error handling and logging
- ✅ Improved user interface and confirmations
- ✅ Full module architecture refactoring

### v2.1
- Interactive database selection
- Disk space validation
- Automatic path detection
- Comprehensive logging

### v2.0
- Modular class-based architecture
- Progress indicators
- Backup compression support

### v1.0
- Initial release
- Basic backup and restore

---

## 🆘 Support

- **Documentation**: See `/Docs` folder
- **Issues**: Check TROUBLESHOOTING.md first
- **Logs**: Review CSV files in `Logs\` folder
- **Community**: SQL Server community forums

---

## 📜 License

This tool is provided as-is without warranty. Use at your own risk. Always test in non-production environments first.

---

## 🎓 Best Practices

1. **Always backup before restore** - Especially in production
2. **Test restore operations** - Verify backups are restorable
3. **Monitor disk space** - Set appropriate `MinimumFreeSpaceGB`
4. **Use Windows Authentication** - More secure than SQL logins
5. **Review logs regularly** - Catch issues early
6. **Keep configs in version control** - Track configuration changes
7. **Document custom settings** - Add `_comment` keys to config
8. **Schedule regular backups** - Use Windows Task Scheduler
9. **Test disaster recovery** - Practice restore procedures
10. **Keep tool updated** - Check for new versions

---

**Ready to start? See [QUICKSTART.md](QUICKSTART.md) for step-by-step setup!**