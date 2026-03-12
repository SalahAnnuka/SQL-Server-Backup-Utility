# SQL Server Configuration Guide
## SQL Server Backup & Restore Tool

---

## How Configuration Works

All settings live in `config.json` in the tool's root directory. The loader reads known properties and ignores everything else — including keys starting with `_`. This design allows inline documentation:

```json
"_backup": "---------- BACKUP SETTINGS ----------",
"BackupFileExtension": "*.bak",
"IncludeTimestampInBackup": true
```

The `_backup` key is a comment — add as many `_whatever` keys as you like for documentation. Number them (`_backup1`, `_backup2`) to keep them unique, as JSON doesn't allow duplicate keys.

If `config.json` is missing, the tool creates a clean default copy on first run.

---

## Complete Reference

### SQL Server Connection

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `ServerInstance` | string | `"."` | SQL Server instance to connect to |
| `Username` | string | `""` | SQL Server login. Empty = Windows Authentication |
| `Password` | string | `""` | SQL Server password. Empty = Windows Authentication |
| `QueryTimeout` | int | `300` | Maximum seconds for any query. 0 = unlimited |

**ServerInstance Examples**:

| Value | Connects to |
|-------|-------------|
| `.` | Local default instance |
| `.\\SQLEXPRESS` | Local SQLEXPRESS instance |
| `SERVERNAME` | Default instance on remote server |
| `SERVERNAME\\INSTANCE` | Named instance on remote server |
| `192.168.1.100` | Default instance via IP |
| `192.168.1.100,1433` | Specific port via IP |

**Authentication**:

- **Windows Authentication** (recommended): Leave `Username` and `Password` empty
  ```json
  "Username": "",
  "Password": ""
  ```

- **SQL Server Authentication**: Provide both
  ```json
  "Username": "sa",
  "Password": "YourPassword"
  ```

**QueryTimeout**:
- `300` = 5 minutes (default, works for most operations)
- `0` = unlimited (use for very large databases)
- `600` = 10 minutes (use for slower systems)

---

### Paths

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `BackupPath` | string | `"DatabasesToRestore"` | Folder scanned for `.bak` files to restore |
| `BackupDestinationPath` | string | `"BackupsDestination"` | Where new backup files are written |
| `TempRestorePath` | string | `""` | Temp folder for restore operations. Empty = auto-detect |
| `DeleteTempFilesAfterRestore` | bool | `true` | Remove temp copies after successful restore |

**Path Resolution**:
- Relative paths (no drive letter) are resolved from the script's directory
- Absolute paths (`C:\\Backups`, `\\\\NAS\\Share`) are used as-is

**TempRestorePath Behavior**:

| Value | Result |
|-------|--------|
| `""` (empty) | Auto-detects SQL Server's accessible path (recommended) |
| `"C:\\SQLTemp"` | Uses this specific path |
| `"\\\\NAS\\Temp"` | Uses UNC path (SQL Server service account must have access) |

**Auto-Detection Strategy** (when `TempRestorePath` is empty):
1. Try SQL Server's configured backup directory (`xp_instance_regread`)
2. Try `C:\\SQLTemp`
3. Try system `%TEMP%`

---

### Backup Settings

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `BackupFileExtension` | string | `"*.bak"` | File filter for restore scanning |
| `IncludeTimestampInBackup` | bool | `true` | Add timestamp to backup filenames |
| `CompressBackups` | bool | `true` | Use SQL Server native backup compression |

**BackupFileExtension Examples**:

| Value | Scans for |
|-------|-----------|
| `"*.bak"` | All `.bak` files (default) |
| `"MyDB*.bak"` | Files starting with `MyDB` |
| `"MyDB.bak"` | Only the file named `MyDB.bak` |
| `"*_full.bak"` | Files ending with `_full.bak` |

**IncludeTimestampInBackup**:

```json
"IncludeTimestampInBackup": true
```
Produces: `MyDatabase-20260216-143052.bak`

```json
"IncludeTimestampInBackup": false
```
Produces: `MyDatabase.bak` ⚠️ **Overwrites previous backup!**

**Recommendation**: Always use `true` in production to prevent accidental overwrites.

**CompressBackups** (SQL Server 2008+):

| Setting | Backup Size | Backup Speed | Restore Speed |
|---------|-------------|--------------|---------------|
| `true` | ~60-80% smaller | Slightly slower | Slightly slower |
| `false` | Full size | Fastest | Fastest |

**Recommendation**: Use `true` for production (saves significant disk space and network transfer time).

---

### Restore Settings

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `FastRestore` | bool | `true` | Restore mode: WITH RECOVERY vs WITH NORECOVERY |

**FastRestore Modes**:

| Value | SQL Command | Database State | Use When |
|-------|-------------|----------------|----------|
| `true` | `WITH RECOVERY` | Usable immediately | Normal restores (default) |
| `false` | `WITH NORECOVERY` | Not usable, awaiting more restores | Log shipping, differential restores |

---

### System

| Key | Type | Default | Description |
|-----|------|---------|-------------|
| `MinimumFreeSpaceGB` | int | `10` | Refuse to run if free space below this |
| `LogsPath` | string | `"Logs"` | Where `.csv` log files are written |

**MinimumFreeSpaceGB**:
- Tool checks available space before starting operations
- If space below threshold, operation aborts with error
- Formula: Required = (backup size × 2) + MinimumFreeSpaceGB

**LogsPath**:
- Creates timestamped CSV files: `restore-log-20260216-143052.csv`
- Relative or absolute paths supported
- Folder created automatically if missing

---

## Annotated config.json

Drop-in replacement for your `config.json`. Every section has inline comments:

```json
{
  "_": "==========================================================================",
  "__": "  SQL Server Backup & Restore Tool  -  config.json",
  "___": "  Keys starting with _ are comments and are ignored by the loader.",
  "____": "==========================================================================",

  "_connection": "---------- SQL SERVER CONNECTION ----------",
  "_connection1": "ServerInstance: . (local), .\\INSTANCENAME, hostname, hostname\\instance, or IP address",
  "ServerInstance": ".",
  "_connection2": "Leave Username/Password empty for Windows Authentication (recommended)",
  "Username": "",
  "Password": "",
  "_connection3": "QueryTimeout: maximum seconds for any query to run, 0 = unlimited",
  "QueryTimeout": 300,

  "_paths": "---------- PATHS ----------",
  "_paths1": "BackupPath: folder scanned for .bak files to restore",
  "BackupPath": "DatabasesToRestore",
  "_paths2": "BackupDestinationPath: where new backup files are written",
  "BackupDestinationPath": "BackupsDestination",
  "_paths3": "TempRestorePath: leave empty to auto-detect SQL Server's accessible path",
  "TempRestorePath": "",
  "DeleteTempFilesAfterRestore": true,

  "_backup": "---------- BACKUP SETTINGS ----------",
  "_backup1": "BackupFileExtension: filter for restore scanning (*.bak for all, specific name for single file)",
  "BackupFileExtension": "*.bak",
  "_backup2": "IncludeTimestampInBackup: true => MyDB-20260216-143052.bak",
  "_backup3": "                          false => MyDB.bak (overwrites previous!)",
  "IncludeTimestampInBackup": true,
  "_backup4": "CompressBackups: use SQL Server native backup compression (SQL Server 2008+)",
  "CompressBackups": true,

  "_restore": "---------- RESTORE SETTINGS ----------",
  "_restore1": "FastRestore: true = WITH RECOVERY (database is usable immediately)",
  "_restore2": "             false = WITH NORECOVERY (for log shipping or multi-file restores)",
  "FastRestore": true,

  "_system": "---------- SYSTEM ----------",
  "_system1": "MinimumFreeSpaceGB: refuse to run if disk space below this threshold",
  "MinimumFreeSpaceGB": 10,
  "_system2": "LogsPath: where .csv log files are written (relative to script or absolute)",
  "LogsPath": "Logs"
}
```

---

## Recipes

### Local Development Server

```json
{
  "ServerInstance": ".",
  "Username": "",
  "Password": "",
  "BackupPath": "C:\\Backups\\FromProduction",
  "TempRestorePath": "",
  "FastRestore": true,
  "IncludeTimestampInBackup": false,
  "CompressBackups": false
}
```

### Production Backup to NAS

```json
{
  "ServerInstance": "PRODSERVER\\INSTANCE",
  "Username": "",
  "Password": "",
  "BackupDestinationPath": "\\\\NAS\\SQLBackups",
  "IncludeTimestampInBackup": true,
  "CompressBackups": true,
  "MinimumFreeSpaceGB": 50
}
```

### Log Shipping Restore

```json
{
  "ServerInstance": "STANDBY",
  "BackupPath": "\\\\PROD\\LogShipping",
  "TempRestorePath": "D:\\SQLTemp",
  "FastRestore": false,
  "DeleteTempFilesAfterRestore": false
}
```

### Scheduled Automated Backup

```json
{
  "ServerInstance": ".",
  "BackupDestinationPath": "E:\\SQLBackups",
  "IncludeTimestampInBackup": true,
  "CompressBackups": true,
  "QueryTimeout": 0,
  "MinimumFreeSpaceGB": 100
}
```

---

## Common Scenarios

### Scenario 1: Clone Production to Development

**Production** (`config.json` on prod server):
```json
{
  "ServerInstance": "PRODSERVER",
  "BackupDestinationPath": "\\\\NAS\\SharedBackups",
  "IncludeTimestampInBackup": true,
  "CompressBackups": true
}
```

**Development** (`config.json` on dev server):
```json
{
  "ServerInstance": "DEVSERVER",
  "BackupPath": "\\\\NAS\\SharedBackups",
  "BackupFileExtension": "*-20260216-*.bak",  // Latest from today
  "FastRestore": true
}
```

### Scenario 2: Daily Automated Backup with Retention

**config.json**:
```json
{
  "BackupDestinationPath": "E:\\DailyBackups",
  "IncludeTimestampInBackup": true
}
```

**Windows Task Scheduler** (runs daily at 2 AM):
```batch
powershell.exe -ExecutionPolicy Bypass -File "C:\SQLBackupTool\SqlServer-BackupRestore.ps1" -AutoBackup
```

**Retention Script** (delete backups older than 7 days):
```powershell
$path = "E:\DailyBackups"
$days = 7
Get-ChildItem $path -Filter *.bak | 
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddDays(-$days) } |
    Remove-Item -Force
```

### Scenario 3: Multiple Instance Management

**config-instance1.json**:
```json
{
  "ServerInstance": "MYSERVER\\INSTANCE1",
  "BackupDestinationPath": "E:\\Backups\\Instance1"
}
```

**config-instance2.json**:
```json
{
  "ServerInstance": "MYSERVER\\INSTANCE2",
  "BackupDestinationPath": "E:\\Backups\\Instance2"
}
```

**Usage**:
```powershell
# Backup Instance 1
powershell -File SqlServer-BackupRestore.ps1 -ConfigFile config-instance1.json

# Backup Instance 2
powershell -File SqlServer-BackupRestore.ps1 -ConfigFile config-instance2.json
```

---

## Troubleshooting

| Symptom | Likely Cause | Fix |
|---------|-------------|-----|
| `Cannot connect to SQL Server` | Wrong `ServerInstance` or SQL Server not running | Verify instance name with `sqlcmd -L` |
| `Login failed for user` | Wrong credentials or Windows auth not working | Check `Username`/`Password` or run tool as correct Windows user |
| `Access denied` on temp path | SQL Server service account lacks permissions | Use empty `TempRestorePath` for auto-detection |
| `Insufficient disk space` | Not enough free space | Increase disk space or lower `MinimumFreeSpaceGB` |
| `Query timeout expired` | Large database, slow operation | Increase `QueryTimeout` or set to `0` (unlimited) |
| Database restored but not usable | `FastRestore: false` | Set `FastRestore: true` for normal restores |
| Backup file not found | Wrong `BackupPath` or `BackupFileExtension` | Verify path exists and filter matches filenames |
| Timestamp still in database name | Upgrade not complete | Verify `InteractiveDatabaseSelector.ps1` and `RestoreOrchestrator.ps1` are updated |

---

## Performance Tuning

### For Large Databases (>100 GB)

```json
{
  "QueryTimeout": 0,
  "CompressBackups": true,
  "MinimumFreeSpaceGB": 200,
  "TempRestorePath": "E:\\FastDisk\\SQLTemp"
}
```

**Tips**:
- Use local fast disks (SSD) for `TempRestorePath`
- Enable compression (saves time on I/O)
- Set `QueryTimeout: 0` to prevent timeout on slow operations

### For Slow Networks

```json
{
  "CompressBackups": true,
  "TempRestorePath": "C:\\LocalTemp"
}
```

**Tips**:
- Enable compression to reduce network transfer
- Use local temp path, not network share
- Consider staging backups locally before restoring

### For Fast Local Operations

```json
{
  "QueryTimeout": 300,
  "CompressBackups": false,
  "TempRestorePath": "",
  "DeleteTempFilesAfterRestore": true
}
```

**Tips**:
- Disable compression for maximum speed (if disk space isn't a concern)
- Let SQL Server manage temp paths
- Clean up aggressively to reclaim space

---

## Security Best Practices

1. **Use Windows Authentication**
   ```json
   "Username": "",
   "Password": ""
   ```

2. **Protect config.json**
   ```powershell
   icacls config.json /grant Administrators:F /inheritance:r
   ```

3. **Use Read-Only Backup Source**
   - Grant SQL Service account read-only access to `BackupPath`
   - Prevents accidental deletion

4. **Encrypt Network Paths**
   - Use SMB 3.0 encryption for `\\NAS\` paths
   - Or use VPN for remote servers

5. **Audit Logging**
   - Review `.csv` logs in `LogsPath` regularly
   - Monitor for unexpected restore operations

---

## Advanced Configuration

### Multi-Environment Setup

Create separate configs:

**config-dev.json**:
```json
{
  "ServerInstance": "DEVSERVER",
  "BackupPath": "\\\\NAS\\DevBackups",
  "IncludeTimestampInBackup": false
}
```

**config-prod.json**:
```json
{
  "ServerInstance": "PRODSERVER",
  "BackupDestinationPath": "\\\\NAS\\ProdBackups",
  "IncludeTimestampInBackup": true,
  "CompressBackups": true,
  "MinimumFreeSpaceGB": 100
}
```

**Usage**:
```batch
REM Development
set CONFIG_FILE=config-dev.json
run.bat

REM Production
set CONFIG_FILE=config-prod.json
run.bat
```

---

## Summary

- **Clean configuration** with inline documentation via `_comment` keys
- **Flexible paths** support relative, absolute, and UNC
- **Automatic timestamp handling** - backups with timestamps restore without them
- **Compression support** for space savings
- **Safe defaults** prevent common mistakes
- **Well-documented** for easy team onboarding

For implementation instructions, see `IMPLEMENTATION_GUIDE.md`.