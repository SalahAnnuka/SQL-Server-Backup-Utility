# Interactive Features Guide - v2.1

## New Features Overview

### 🎯 **Main Menu**
When you run the script, you'll see a menu to choose your operation:
- **Option 1**: Restore Databases (from .bak files)
- **Option 2**: Backup Databases (to .bak files)
- **Option 3**: Exit

### 🔄 **Interactive Database Selection**

Both Backup and Restore operations now feature an interactive selection system.

#### **Viewing Databases**

You'll see a numbered list like this:
```
========================================
Available Databases
========================================
[ ] 1. SedraWallet.Account          1.91 MB
[ ] 2. SedraWallet.Admin           44.62 MB
[ ] 3. SedraWallet.Customer         4.36 MB (renamed)
...
```

- `[ ]` = Not selected
- `[X]` = Selected
- `(renamed)` = Database will be restored with a custom name

#### **Selection Options**

**A - Select All Databases**
```
Your choice: A
```
Selects all databases for restore/backup

**Numbers - Select Specific Databases**
```
Your choice: 1,2,5,7
```
or
```
Your choice: 1, 2, 5, 7
```
or even
```
Your choice: 1,   2,     5,    7
```
All spacing variations work! The script intelligently parses your input.

**R - Rename a Database (Restore Only)**
```
Your choice: R
Enter database number to rename: 3
Current name: SedraWallet.Customer
Enter new name: Customer_Dev
```
The database will be restored with the new name instead of the filename.

**C - Continue with Selection**
```
Your choice: C
```
Proceeds to final confirmation with your selections.

### 📝 **Rename Feature (Restore Only)**

Perfect for:
- Restoring production backups to development databases
- Avoiding name conflicts
- Creating test environments

**Example Workflow:**
1. Select databases to restore: `1,2,3`
2. Press `R` to rename
3. Choose database #2
4. Enter new name: `MyApp_Test`
5. Press `C` to continue
6. Database #2 will be restored as `MyApp_Test` instead of original name

### ✅ **Final Confirmation**

Before any operation, you'll see:

**For Restore:**
```
========================================
FINAL CONFIRMATION
========================================

The following databases will be restored:

  • SedraWallet.Account (1.91 MB)
  • SedraWallet.Admin → Admin_Dev (44.62 MB)
  • SedraWallet.Customer (4.36 MB)

Total: 3 database(s)

WARNING: Existing databases with the same names will be DROPPED!

Proceed with restoration? (Y/N):
```

**For Backup:**
```
========================================
BACKUP CONFIRMATION
========================================

The following databases will be backed up:

  • Production_DB (1.5 GB)
  • Customer_DB (523.45 MB)
  • Inventory_DB (234.12 MB)

Total: 3 database(s)

Proceed with backup? (Y/N):
```

## Usage Examples

### Example 1: Selective Restore with Rename

```
Main Menu
  1. Restore Databases
  2. Backup Databases
  3. Exit
Your choice: 1

Available Databases
[ ] 1. App.Production    500 MB
[ ] 2. App.Staging       450 MB
[ ] 3. App.Archive       1.2 GB

Your choice: 1,2

[ ] 1. App.Production    500 MB
[X] 2. App.Staging       450 MB
[ ] 3. App.Archive       1.2 GB

Your choice: R
Enter database number to rename: 1
Current name: App.Production
Enter new name: App.Dev

[X] 1. App.Production    500 MB (renamed)
[X] 2. App.Staging       450 MB
[ ] 3. App.Archive       1.2 GB

Your choice: C

FINAL CONFIRMATION
  • App.Production → App.Dev (500 MB)
  • App.Staging (450 MB)

Proceed? (Y/N): Y
```

### Example 2: Backup All Databases

```
Main Menu
Your choice: 2

Available Databases
[ ] 1. Sales_DB         2.3 GB
[ ] 2. Inventory_DB     1.5 GB
[ ] 3. Customer_DB      890 MB

Your choice: A

All databases selected

[X] 1. Sales_DB         2.3 GB
[X] 2. Inventory_DB     1.5 GB
[X] 3. Customer_DB      890 MB

Your choice: C

BACKUP CONFIRMATION
  • Sales_DB (2.3 GB)
  • Inventory_DB (1.5 GB)
  • Customer_DB (890 MB)

Proceed? (Y/N): Y
```

### Example 3: Complex Selection

```
Your choice: 1, 3, 5, 7, 9
```
Selects databases 1, 3, 5, 7, and 9

```
Your choice: 2,4,6
```
Selects databases 2, 4, and 6

### Example 4: Invalid Input Handling

```
Your choice: abc
Invalid number: 'abc'
Please try again. Format: 1,2,5 or 1, 2, 5
```

```
Your choice: 1,25,3
Number out of range: 25 (valid range: 1-10)
Please try again. Format: 1,2,5 or 1, 2, 5
```

## Backup Operation Details

### What Gets Backed Up
- User databases only (system databases excluded)
- Only ONLINE databases
- Excludes distribution, reportserver databases

### Backup Process
1. **Scan**: Lists all available user databases
2. **Select**: Choose which databases to backup
3. **Confirm**: Review and confirm selection
4. **Backup**: Creates .bak files in SQL-accessible temp folder
5. **Move**: Moves backups to configured destination folder
6. **Summary**: Shows results

### Backup Configuration

In `config.json`:

```json
{
  "BackupDestinationPath": "Backups",
  "CompressBackups": true,
  "QueryTimeout": 300
}
```

**BackupDestinationPath**: Where to store final backup files
- Relative path (creates folder in script directory)
- Absolute path: `"D:\\DatabaseBackups"`

**CompressBackups**: `true` for compressed backups (saves space)

**QueryTimeout**: Timeout for large databases (in seconds)

### Backup Features

✅ **Compression**: Reduces backup file size by ~50-70%
✅ **Progress**: Shows 10% progress increments
✅ **Automatic Paths**: Creates destination folder if needed
✅ **Space Checking**: Validates disk space before starting
✅ **Clean Temp**: Automatically cleans temp folder
✅ **Error Handling**: Continues if one backup fails

## Tips & Best Practices

### For Restore:

1. **Use Rename** when restoring to same server to avoid conflicts
2. **Select Specific** databases instead of all if you only need some
3. **Check Space** requirements in the confirmation screen

### For Backup:

1. **Enable Compression** (`CompressBackups: true`) to save ~60% space
2. **Backup Regularly** - schedule this script via Task Scheduler
3. **Store Off-Server** - copy backup files to network/cloud after completion
4. **Test Restores** - periodically test that backups can be restored

### Input Flexibility:

All these work:
- `1,2,3`
- `1, 2, 3`
- `1 ,2 ,3`
- `1,   2,   3`
- `1  ,  2  ,  3`

The script handles any spacing!

## Troubleshooting

### "No databases selected"
Make sure to select at least one database before pressing `C`

### "Invalid database name"
Database names cannot contain: `< > : " / \ | ? *`

### Can't rename a database
The rename feature is only available for **Restore** operations, not Backup.

### Selection not saving
Make sure to press `C` to continue after making selections.

## Configuration Reference

### For Restore Operations:
```json
{
  "BackupPath": "Backups",
  "TempRestorePath": "",
  "DeleteTempFilesAfterRestore": true,
  "FastRestore": true
}
```

### For Backup Operations:
```json
{
  "BackupDestinationPath": "Backups",
  "CompressBackups": true,
  "QueryTimeout": 300
}
```

## Command Reference

| Command | Description |
|---------|-------------|
| **Numbers** | Select specific databases (e.g., `1,2,5`) |
| **A** | Select all databases |
| **R** | Rename a database (restore only) |
| **C** | Continue with current selection |
| **Y/y** | Confirm final operation |
| **N/n** | Cancel operation |

## Advanced Usage

### Automated Backups

Create a scheduled task to run backups automatically:

1. Modify the script to skip the menu for unattended operation
2. Or create a simple wrapper that auto-selects option 2
3. Schedule via Windows Task Scheduler

### Batch Operations

For multiple servers:
- Create multiple config files (config-server1.json, config-server2.json)
- Run script multiple times with different configs
- Or modify to loop through server list

---

**Version**: 2.1
**Features**: Interactive Selection, Database Renaming, Backup & Restore
