# Quick Start Guide
## SQL Server Backup & Restore Tool

Get up and running in 5 minutes.

---

## Prerequisites Check

Before starting, verify you have:

- [ ] Windows PowerShell 5.1 or later
- [ ] SQL Server 2008+ installed and running
- [ ] Administrator or appropriate SQL Server permissions
- [ ] Network access to SQL Server instance

**Check PowerShell Version:**
```powershell
$PSVersionTable.PSVersion
```
Should show `5.1` or higher.

**Check SQL Server Running:**
```powershell
Get-Service | Where-Object {$_.Name -like "MSSQL*"}
```
Should show `Running` status.

---

## Installation

### Step 1: Extract Files

Extract the tool to a folder, e.g., `C:\SQLBackupTool\`

```
C:\SQLBackupTool\
├── SqlServer-BackupRestore.ps1
├── config.json
├── Run.bat
├── RunAsAdmin.bat
└── Modules\
    └── [12 .ps1 files]
```

### Step 2: Review Folder Structure

Create these folders (or they'll be created automatically):
```
C:\SQLBackupTool\
├── DatabasesToRestore\    → Place .bak files here to restore
├── BackupsDestination\    → Backups are saved here
└── Logs\                  → CSV logs are written here
```

### Step 3: Configure Connection

Edit `config.json` in a text editor (Notepad works fine):

**For Local SQL Server (Most Common):**
```json
{
  "ServerInstance": ".",
  "Username": "",
  "Password": ""
}
```

**For Named Instance:**
```json
{
  "ServerInstance": ".\\SQLEXPRESS",
  "Username": "",
  "Password": ""
}
```

**For Remote Server:**
```json
{
  "ServerInstance": "SERVERNAME",
  "Username": "",
  "Password": ""
}
```

**For SQL Authentication:**
```json
{
  "ServerInstance": ".",
  "Username": "sa",
  "Password": "YourPassword"
}
```

**Save and close** `config.json`.

---

## First Run

### Test Connection

1. Double-click `Run.bat`
2. You should see:
   ```
   ========================================
   SQL Server Backup & Restore Tool
   ========================================
   Loading modules...
   Testing SQL Server Connection...
   ✓ Connection successful!
   ```

3. If you see an error:
   - **"Cannot connect"** → Check `ServerInstance` in config
   - **"Module not found"** → Extract all files from zip
   - **"Access denied"** → Try `RunAsAdmin.bat` instead

---

## Your First Restore

### Setup Test Backup

For testing, you need a `.bak` file. If you don't have one, create a test database first:

**Create Test Database:**
```sql
-- Run in SQL Server Management Studio (SSMS)
CREATE DATABASE TestDB;
GO
USE TestDB;
GO
CREATE TABLE Test (ID INT, Name VARCHAR(50));
INSERT INTO Test VALUES (1, 'Hello World');
```

**Backup via Tool:**
1. Run tool
2. Choose **Option 2: Backup Databases**
3. Select `TestDB`
4. Confirm

Your backup is now in `BackupsDestination\TestDB-20260216-143052.bak`

### Restore the Backup

1. **Copy backup to restore folder:**
   - Copy the `.bak` file from `BackupsDestination\` to `DatabasesToRestore\`

2. **Run tool:**
   - Double-click `Run.bat`

3. **Choose restore option:**
   ```
   Main Menu
   ========================================
   1. Restore Databases (from .bak files)
   2. Backup Databases
   3. Exit
   
   Your choice: 1
   ```

4. **Select database:**
   ```
   Available Databases
   ========================================
   [ ] 1. TestDB-20260216-143052   (12.00 MB)
   
   Options:
     Enter numbers: 1
     A: Select all
     C: Continue
   
   Your choice: 1
   ```

5. **Confirm:**
   ```
   FINAL CONFIRMATION
   ========================================
   • TestDB-20260216-143052 (12.00 MB)
     → Will be restored as: TestDB
   
   Proceed? (Y/N): Y
   ```

6. **Watch progress:**
   ```
   Copying TestDB-20260216-143052.bak... OK
   
   Processing: TestDB
   Dropping existing database (if exists)... Done
   Restoring database... SUCCESS
   
   ✓ All databases restored successfully!
   ```

7. **Verify:**
   ```sql
   -- In SSMS
   SELECT * FROM TestDB.dbo.Test;
   -- Should return: 1, 'Hello World'
   ```

---

## Your First Backup

### Backup Existing Database

1. **Run tool:**
   - Double-click `Run.bat`

2. **Choose backup:**
   ```
   Your choice: 2
   ```

3. **Select databases:**
   ```
   Select Databases to Backup
   ========================================
   [ ] 1. TestDB          (12.00 MB)
   [ ] 2. MyDatabase      (125.50 MB)
   [ ] 3. AppDB           (89.25 MB)
   
   Your choice: 1,2    (or 'A' for all)
   ```

4. **Confirm:**
   ```
   BACKUP CONFIRMATION
   ========================================
   • TestDB (12.00 MB)
   • MyDatabase (125.50 MB)
   
   Proceed? (Y/N): Y
   ```

5. **Wait for completion:**
   ```
   Processing: TestDB
   Backing up database... SUCCESS
   
   Processing: MyDatabase
   Backing up database... SUCCESS
   
   ✓ All databases backed up successfully!
   Backup location: C:\SQLBackupTool\BackupsDestination
   ```

6. **Find backups:**
   - Open `BackupsDestination\` folder
   - Files: `TestDB-20260216-143052.bak`, `MyDatabase-20260216-143052.bak`

---

## Understanding Timestamps

### Backup File Naming

With `IncludeTimestampInBackup: true` (default):
```
MyDatabase-20260216-143052.bak
           └─ YYYYMMDD-HHMMSS
```

**Benefits:**
- Never accidentally overwrite backups
- Easy to identify which backup is newest
- Safe for scheduled/automated backups

**To disable timestamps** (creates `MyDatabase.bak` instead):
```json
{
  "IncludeTimestampInBackup": false
}
```

### Restore Behavior

When restoring `MyDatabase-20260216-143052.bak`:
- **Menu shows:** `MyDatabase-20260216-143052` (so you know which backup)
- **Database created:** `MyDatabase` (timestamp stripped automatically)

**You get:**
- Clear identification of backups
- Clean database names in SQL Server
- No manual renaming needed!

---

## Common Tasks

### Task: Restore Multiple Databases

1. Place all `.bak` files in `DatabasesToRestore\`
2. Run tool → Option 1
3. Select multiple: `1,3,5` or `1-5` or `A` (all)
4. Confirm and wait

### Task: Rename During Restore

1. Run tool → Option 1
2. Press `R` to rename
3. Enter number of database to rename
4. Enter new name
5. Continue with selection

### Task: Backup All Databases

1. Run tool → Option 2
2. Press `A` to select all
3. Confirm

### Task: Filter Specific Backups

Edit `config.json`:
```json
{
  "BackupFileExtension": "Prod*.bak"
}
```
Now only files starting with `Prod` will show in restore menu.

---

## Configuration Quick Reference

### Essential Settings

| Setting | What It Does | Common Values |
|---------|--------------|---------------|
| `ServerInstance` | Which SQL Server to connect to | `.` (local), `SERVERNAME` |
| `Username` | SQL login (empty = Windows Auth) | `""` or `"sa"` |
| `BackupPath` | Where restore looks for .bak files | `"DatabasesToRestore"` |
| `BackupDestinationPath` | Where backups are saved | `"BackupsDestination"` |
| `IncludeTimestampInBackup` | Add timestamps to backup filenames | `true` or `false` |

### Optional Settings

| Setting | What It Does | Default |
|---------|--------------|---------|
| `CompressBackups` | Use SQL Server compression | `true` |
| `FastRestore` | Restore with RECOVERY mode | `true` |
| `QueryTimeout` | Max seconds per query | `300` |
| `MinimumFreeSpaceGB` | Min free space required | `10` |

---

## Troubleshooting Quick Fixes

### Problem: "Cannot connect to SQL Server"

**Fix:**
```powershell
# Test SQL Server is running
Get-Service MSSQLSERVER

# If stopped, start it
Start-Service MSSQLSERVER
```

### Problem: "Module not found"

**Fix:**
- Re-extract ALL files from the ZIP
- Don't move individual files
- Keep folder structure intact

### Problem: "No backup files found"

**Fix:**
- Check you placed `.bak` files in correct folder: `DatabasesToRestore\`
- Verify files have `.bak` extension
- Check `BackupFileExtension` in config is `"*.bak"`

### Problem: "Insufficient disk space"

**Fix:**
```json
{
  "MinimumFreeSpaceGB": 5
}
```
Or free up disk space.

### Problem: "Access denied"

**Fix:**
- Try `RunAsAdmin.bat` instead of `Run.bat`
- Or grant SQL Server service account permissions to the folders

---

## Next Steps

Now that you're up and running:

1. **Review full configuration** - See [CONFIGURATION_GUIDE.md](CONFIGURATION_GUIDE.md)
2. **Learn advanced features** - See [README.md](README.md)
3. **Set up scheduled backups** - Windows Task Scheduler
4. **Customize for your environment** - Add `_comment` keys to config
5. **Test disaster recovery** - Practice restore procedures

---

## Getting Help

- **Configuration questions** → [CONFIGURATION_GUIDE.md](CONFIGURATION_GUIDE.md)
- **Problems or errors** → [TROUBLESHOOTING.md](TROUBLESHOOTING.md)
- **Implementation details** → [IMPLEMENTATION_GUIDE.md](IMPLEMENTATION_GUIDE.md)
- **Feature overview** → [README.md](README.md)

---

## Quick Command Reference

### Start Tool
```batch
Run.bat                 # Standard
RunAsAdmin.bat         # With admin privileges
```

### Test SQL Connection
```powershell
sqlcmd -S . -Q "SELECT @@VERSION"
```

### Check PowerShell Version
```powershell
$PSVersionTable.PSVersion
```

### Find SQL Server Services
```powershell
Get-Service | Where-Object {$_.Name -like "MSSQL*"}
```

### View Logs
```powershell
notepad Logs\restore-log-YYYYMMDD-HHMMSS.csv
```

---

**You're all set! Happy backing up! 🚀**

For detailed documentation, see [README.md](README.md).