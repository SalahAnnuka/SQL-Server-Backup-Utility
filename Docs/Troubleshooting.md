# Troubleshooting Guide
## SQL Server Backup & Restore Tool

Complete problem-solving reference.

---

## Quick Diagnosis

### Is It Working?

Run this diagnostic:

```powershell
# 1. Check PowerShell version
$PSVersionTable.PSVersion
# Should be 5.1 or higher

# 2. Check SQL Server running
Get-Service | Where-Object {$_.Name -like "MSSQL*"}
# Should show "Running"

# 3. Test SQL connection
sqlcmd -S . -Q "SELECT @@VERSION"
# Should show SQL Server version

# 4. Check tool folder
Get-ChildItem -Path "C:\SQLBackupTool\Modules"
# Should show 12 .ps1 files
```

If all pass, the tool should work.

---

## Connection Issues

### Error: "Cannot connect to SQL Server"

**Symptoms:**
```
Testing SQL Server Connection...
✗ Connection failed: A network-related or instance-specific error...
```

**Causes & Solutions:**

| Cause | How to Verify | Solution |
|-------|---------------|----------|
| SQL Server not running | `Get-Service MSSQLSERVER` | `Start-Service MSSQLSERVER` |
| Wrong instance name | `sqlcmd -L` (list instances) | Update `ServerInstance` in config |
| Firewall blocking | `Test-NetConnection SERVERNAME -Port 1433` | Open port 1433 or use named instance |
| Authentication issue | Check Windows/SQL auth mode | Match config to SQL Server authentication |

**Step-by-Step Fix:**

1. **Find your SQL Server instance:**
   ```powershell
   sqlcmd -L
   ```
   Output shows available instances:
   ```
   Servers:
     MYPC
     MYPC\SQLEXPRESS
   ```

2. **Update config.json:**
   ```json
   {
     "ServerInstance": "MYPC\\SQLEXPRESS"
   }
   ```
   Note the double backslash `\\` (required in JSON).

3. **Test connection:**
   ```powershell
   sqlcmd -S "MYPC\SQLEXPRESS" -Q "SELECT @@VERSION"
   ```

4. **If still fails**, check authentication:
   ```powershell
   # Test Windows Auth
   sqlcmd -S "." -E -Q "SELECT SYSTEM_USER"
   
   # Test SQL Auth
   sqlcmd -S "." -U sa -P YourPassword -Q "SELECT SYSTEM_USER"
   ```

---

### Error: "Login failed for user"

**Symptoms:**
```
Login failed for user 'MYPC\MyUser'
```

**Cause:** SQL Server configured for SQL Authentication only, but config uses Windows Auth.

**Solution:**

**Option 1:** Enable Mixed Mode Authentication (SQL Server side)
1. Open SQL Server Management Studio (SSMS)
2. Right-click server → Properties → Security
3. Select "SQL Server and Windows Authentication mode"
4. Restart SQL Server service

**Option 2:** Use SQL Authentication (config side)
```json
{
  "Username": "sa",
  "Password": "YourPassword"
}
```

---

### Error: "Login failed for user 'sa'"

**Cause:** SQL Authentication credentials wrong or account disabled.

**Solution:**

1. **Reset sa password (in SSMS):**
   ```sql
   ALTER LOGIN sa WITH PASSWORD = 'NewPassword';
   ALTER LOGIN sa ENABLE;
   ```

2. **Update config.json:**
   ```json
   {
     "Username": "sa",
     "Password": "NewPassword"
   }
   ```

---

## Module Loading Issues

### Error: "Module not found" or "Cannot find type"

**Symptoms:**
```
Loading RestoreConfiguration.ps1... FAILED
Cannot find type [RestoreConfiguration]
```

**Causes & Solutions:**

| Cause | Solution |
|-------|----------|
| Incomplete extraction | Re-extract entire ZIP file |
| Files in wrong location | Verify folder structure matches guide |
| Module load order wrong | Check `SqlServer-BackupRestore.ps1` has correct order |
| PowerShell execution policy | Run: `Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy Bypass` |

**Fix:**

1. **Re-extract completely:**
   - Delete existing folder
   - Extract entire ZIP fresh
   - Don't manually move/copy individual files

2. **Verify structure:**
   ```
   SQLBackupTool\
   ├── SqlServer-BackupRestore.ps1  ✓
   ├── config.json                   ✓
   └── Modules\
       ├── RestoreConfiguration.ps1  ✓
       ├── Logger.ps1                ✓
       └── [10 more .ps1 files]      ✓
   ```

3. **Check execution policy:**
   ```powershell
   Get-ExecutionPolicy -Scope CurrentUser
   # Should be RemoteSigned or Bypass
   
   # If Restricted:
   Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy Bypass -Force
   ```

---

### Error: "SqlServer module not found"

**Symptoms:**
```
Checking for SqlServer module...
✗ SqlServer module not available
```

**Solution:**

The tool normally auto-installs this, but if it fails:

```powershell
# Manual install
Install-Module -Name SqlServer -Scope CurrentUser -Force

# Verify
Get-Module -ListAvailable SqlServer
```

---

## Restore Issues

### Error: "No backup files found"

**Symptoms:**
```
No backup files found in: C:\SQLBackupTool\DatabasesToRestore
```

**Causes & Solutions:**

| Cause | Verification | Solution |
|-------|--------------|----------|
| Wrong folder | Check `BackupPath` in config | Place files in correct folder |
| Wrong extension | Files are `.bk` not `.bak` | Rename to `.bak` |
| File filter mismatch | Check `BackupFileExtension` | Change to `"*.bak"` |

**Fix:**

1. **Verify backup location:**
   ```json
   {
     "BackupPath": "DatabasesToRestore"
   }
   ```
   This means: `C:\SQLBackupTool\DatabasesToRestore\`

2. **Check files are there:**
   ```powershell
   Get-ChildItem "C:\SQLBackupTool\DatabasesToRestore\*.bak"
   ```

3. **Verify filter:**
   ```json
   {
     "BackupFileExtension": "*.bak"
   }
   ```

---

### Error: "Insufficient disk space"

**Symptoms:**
```
Insufficient disk space!
Need at least 50.25 GB, but only 30.12 GB available
```

**Solutions:**

**Option 1:** Free up space
- Delete old backups
- Clear temp files
- Move files to another drive

**Option 2:** Reduce threshold
```json
{
  "MinimumFreeSpaceGB": 5
}
```

**Option 3:** Use different temp path
```json
{
  "TempRestorePath": "E:\\LargeDisk\\Temp"
}
```

---

### Error: "Database already exists"

**Symptoms:**
```
There is already a database with the name 'MyDatabase'
```

**Cause:** Database exists and restore can't drop it.

**Solutions:**

**Option 1:** Manual drop (in SSMS)
```sql
USE master;
GO
ALTER DATABASE MyDatabase SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
DROP DATABASE MyDatabase;
```

**Option 2:** Rename during restore
1. Run tool
2. Press `R` to rename
3. Choose different name

**Option 3:** Check for active connections
```sql
SELECT 
    program_name,
    login_name,
    host_name
FROM sys.dm_exec_sessions
WHERE database_id = DB_ID('MyDatabase');
```

Close all connections and retry.

---

### Error: "Query timeout expired"

**Symptoms:**
```
Timeout expired. The timeout period elapsed...
```

**Cause:** Large database taking too long to restore.

**Solution:**

```json
{
  "QueryTimeout": 0
}
```

`0` = unlimited timeout.

Or use a specific value:
```json
{
  "QueryTimeout": 3600
}
```
`3600` = 1 hour

---

### Error: "Access denied" on restore path

**Symptoms:**
```
Access to the path 'C:\SQLTemp' is denied
```

**Cause:** SQL Server service account lacks permissions.

**Solutions:**

**Option 1:** Use auto-detected path
```json
{
  "TempRestorePath": ""
}
```

**Option 2:** Grant permissions
```powershell
# Grant SQL Server service account full control
icacls "C:\SQLTemp" /grant "NT SERVICE\MSSQLSERVER:(OI)(CI)F" /T
```

**Option 3:** Use SQL Server default path
1. Find default: `SELECT SERVERPROPERTY('InstanceDefaultDataPath')`
2. Use that path in config

---

## Backup Issues

### Error: "Cannot backup system databases"

**Symptoms:**
Tool doesn't show `master`, `model`, `msdb`, `tempdb`.

**Explanation:** This is intentional. The tool only backs up user databases (database_id > 4).

**Solution:** To backup system databases, use SSMS or T-SQL:
```sql
BACKUP DATABASE master TO DISK = 'C:\Backups\master.bak';
BACKUP DATABASE model TO DISK = 'C:\Backups\model.bak';
BACKUP DATABASE msdb TO DISK = 'C:\Backups\msdb.bak';
```

---

### Error: Backup file too large

**Symptoms:**
```
Insufficient disk space for backup
```

**Solutions:**

**Option 1:** Enable compression
```json
{
  "CompressBackups": true
}
```
Reduces size by 60-80%.

**Option 2:** Backup to larger drive
```json
{
  "BackupDestinationPath": "E:\\LargeDrive\\Backups"
}
```

**Option 3:** Backup fewer databases
Select only critical databases instead of all.

---

### Problem: Backups overwriting each other

**Symptoms:**
Only one backup file exists, gets overwritten each time.

**Cause:**
```json
{
  "IncludeTimestampInBackup": false
}
```

**Solution:**
```json
{
  "IncludeTimestampInBackup": true
}
```

Now creates: `MyDB-20260216-143052.bak` instead of `MyDB.bak`.

---

## Configuration Issues

### Problem: Changes to config not taking effect

**Causes:**

1. **Editing wrong config file**
   - Solution: Edit `config.json` in tool's root folder

2. **JSON syntax error**
   - Solution: Validate JSON at jsonlint.com

3. **Config cached by PowerShell**
   - Solution: Close PowerShell window completely, reopen

**Verify config loaded:**

Run tool and check the output:
```
--- Connection Settings ---
Server Instance: .
Authentication: Windows Authentication
```

These should match your config.json.

---

### Problem: Comments showing in output

**Symptoms:**
Seeing `_comment1`, `_comment2` in error messages.

**Cause:** Very unlikely - loader ignores these keys.

**Solution:**
- Verify you're using the latest `ConfigurationManager.ps1`
- Check for typos in property names

---

## Performance Issues

### Problem: Restore taking too long

**Diagnostics:**

1. **Check database size:**
   ```sql
   SELECT 
       name,
       size * 8 / 1024 AS SizeMB
   FROM sys.master_files
   WHERE database_id = DB_ID('YourDB');
   ```

2. **Check disk speed:**
   ```powershell
   # Write speed test
   $file = "C:\Test.tmp"
   $data = New-Object byte[] (100MB)
   Measure-Command { [System.IO.File]::WriteAllBytes($file, $data) }
   Remove-Item $file
   ```

**Solutions:**

| Problem | Solution |
|---------|----------|
| Slow disk | Use SSD for `TempRestorePath` |
| Network restore | Copy to local disk first |
| Large database | Enable compression, increase timeout |
| Old SQL Server | Upgrade to 2016+ (faster restore) |

**Optimal config for performance:**
```json
{
  "QueryTimeout": 0,
  "TempRestorePath": "E:\\FastSSD\\Temp",
  "CompressBackups": false,
  "FastRestore": true
}
```

---

### Problem: Backup taking too long

**Solutions:**

1. **Enable compression:**
   ```json
   {
     "CompressBackups": true
   }
   ```

2. **Increase timeout:**
   ```json
   {
     "QueryTimeout": 7200
   }
   ```

3. **Use local path:**
   - Don't backup directly to network share
   - Backup locally, then move

---

## Upgrade Issues

### Problem: Timestamp still in database name after upgrade

**Diagnosis:**

Check which modules are updated:
```powershell
Get-Content "C:\SQLBackupTool\Modules\RestoreOrchestrator.ps1" | Select-String "TargetDatabaseName"
```

Should find matches. If not, module not updated.

**Solution:**

1. Verify `RestoreOrchestrator.ps1` line ~134:
   ```powershell
   DatabaseName = $db.TargetDatabaseName  # Should be TargetDatabaseName
   ```

2. Verify `InteractiveDatabaseSelector.ps1` has:
   ```powershell
   [string]$TargetDatabaseName
   static [string] StripTimestampFromName([string]$Name)
   ```

3. If missing, re-copy files from upgrade package.

---

### Problem: FileOperationsManager constructor error

**Symptoms:**
```
Cannot find an overload for "FileOperationsManager" and the argument count: "0"
```

**Cause:** Updated `FileOperationsManager` requires config parameter, but old code doesn't pass it.

**Solution:**

In `BackupOrchestrator.ps1`, verify:
```powershell
$this.FileOps = [FileOperationsManager]::new($Config)
```

Not:
```powershell
$this.FileOps = [FileOperationsManager]::new()  # Wrong
```

---

## Log Analysis

### Reading Logs

Logs are CSV files in `Logs\` folder:

```powershell
# View in Excel
Invoke-Item "C:\SQLBackupTool\Logs\restore-log-20260216-143052.csv"

# View in PowerShell
Import-Csv "C:\SQLBackupTool\Logs\restore-log-20260216-143052.csv" | Format-Table

# Search for errors
Import-Csv "C:\SQLBackupTool\Logs\*.csv" | Where-Object {$_.Status -eq "Error"}
```

### Log Columns

| Column | Description |
|--------|-------------|
| Timestamp | When operation occurred |
| Database | Database name |
| Operation | backup/restore |
| Status | Success/Failed/Warning |
| Message | Details or error message |
| SizeMB | Database size |
| Duration | How long it took |

---

## Advanced Diagnostics

### Enable Verbose Logging

Modify tool temporarily for debugging:

In `SqlServer-BackupRestore.ps1`, add after module loading:
```powershell
$VerbosePreference = "Continue"
$DebugPreference = "Continue"
```

### Test Individual Components

```powershell
# Load modules manually
$ScriptPath = "C:\SQLBackupTool"
. "$ScriptPath\Modules\RestoreConfiguration.ps1"
. "$ScriptPath\Modules\ConfigurationManager.ps1"

# Test config loading
$config = [ConfigurationManager]::LoadConfiguration("$ScriptPath\config.json")
$config

# Test connection
. "$ScriptPath\Modules\SqlConnectionManager.ps1"
$conn = [SqlConnectionManager]::new(".", "", "")
$conn.TestConnection()
```

### SQL Server Diagnostics

```sql
-- Check SQL Server configuration
EXEC sp_configure;

-- Check backup compression default
SELECT * FROM sys.configurations WHERE name = 'backup compression default';

-- Check permissions
SELECT * FROM sys.fn_my_permissions(NULL, 'SERVER');

-- Check disk space
EXEC xp_fixeddrives;
```

---

## Getting More Help

### Before Asking for Help

Collect this information:

1. **Tool version:** Check `SqlServer-BackupRestore.ps1` header
2. **PowerShell version:** `$PSVersionTable.PSVersion`
3. **SQL Server version:** `SELECT @@VERSION`
4. **Error message:** Exact text from console
5. **Config file:** Your `config.json` (remove password!)
6. **Recent log:** Latest CSV from `Logs\` folder

### Common Support Questions

**Q: Can I automate backups?**
A: Yes! Use Windows Task Scheduler with `-AutoBackup` parameter (if implemented).

**Q: Can I backup to network share?**
A: Yes! Use UNC path in `BackupDestinationPath`. Ensure SQL service account has access.

**Q: Can I restore from network share?**
A: Yes! Use UNC path in `BackupPath`. May be slow - copy to local disk first for better performance.

**Q: Can I run multiple restores simultaneously?**
A: Not recommended. Run one instance at a time to avoid conflicts.

**Q: How do I schedule automated backups?**
A: Use Windows Task Scheduler:
```batch
powershell.exe -ExecutionPolicy Bypass -File "C:\SQLBackupTool\SqlServer-BackupRestore.ps1"
```
Configure to run daily at off-peak hours.

---

## Prevention Tips

### Avoid Common Mistakes

1. **Always test in dev first** - Don't experiment in production
2. **Keep backups on separate drive** - Not same drive as databases
3. **Monitor disk space** - Set alerts before hitting threshold
4. **Review logs regularly** - Catch issues before they're critical
5. **Test restores periodically** - Verify backups are restorable
6. **Document custom settings** - Use `_comment` keys in config
7. **Version control config** - Track changes over time
8. **Keep tool updated** - Check for new versions
9. **Have rollback plan** - Keep old backups before restore
10. **Test disaster recovery** - Practice full recovery procedure

---

## Emergency Procedures

### Complete Recovery Failure

If restore fails catastrophically:

1. **Stop immediately** - Don't make it worse
2. **Check backups are intact:**
   ```powershell
   Get-ChildItem "BackupPath\*.bak" | Select Name, Length, LastWriteTime
   ```
3. **Try manual restore in SSMS:**
   ```sql
   RESTORE DATABASE MyDB FROM DISK = 'C:\Backups\MyDB.bak' WITH RECOVERY;
   ```
4. **If manual works, issue is with tool not backup**
5. **If manual fails, backup file may be corrupt**
6. **Restore from previous backup**

### Corruption Detected

If backup file is corrupt:

1. **Find previous backup:**
   ```powershell
   Get-ChildItem "BackupsDestination\MyDB*.bak" | Sort LastWriteTime -Descending
   ```

2. **Test backup integrity:**
   ```sql
   RESTORE VERIFYONLY FROM DISK = 'C:\Backups\MyDB.bak';
   ```

3. **If all backups corrupt, check:**
   - Disk errors: `chkdsk /f`
   - Network issues if using network storage
   - SQL Server errors: SQL Server Error Log

---

**Still stuck? Review [README.md](README.md) or [CONFIGURATION_GUIDE.md](CONFIGURATION_GUIDE.md) for more details.**