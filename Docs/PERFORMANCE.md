# Performance Tuning Guide

## Script Optimizations (Already Included)

The script now includes several performance optimizations:

### 1. Fast Restore Mode (Default)
Set `"FastRestore": true` in config.json to enable:
- **MAXTRANSFERSIZE = 4MB**: Larger I/O operations
- **BUFFERCOUNT = 50**: More memory buffers for parallel I/O
- **Skips CHECKSUM**: Faster but no integrity verification

Set `"FastRestore": false` for safe mode:
- **CHECKSUM**: Verifies backup integrity (slower)
- Recommended if backups are from untrusted sources

### 2. Destination Folder Cleanup
The script now automatically cleans old .bak files from the temp directory before copying, preventing disk space issues.

## Additional SQL Server Optimizations

### Enable Instant File Initialization (IFI)

This is the #1 performance improvement for database restores. IFI allows SQL Server to skip zeroing out data files, dramatically reducing restore times.

**Before IFI**: 40MB restore = 5 minutes
**After IFI**: 40MB restore = ~10-30 seconds

#### How to Enable IFI:

**Option 1: Via Local Security Policy (Windows Pro/Enterprise)**

1. Press `Win + R`, type `secpol.msc`, press Enter
2. Navigate to: **Local Policies → User Rights Assignment**
3. Double-click **Perform volume maintenance tasks**
4. Click **Add User or Group**
5. Add your SQL Server service account:
   - Default instance: `NT SERVICE\MSSQLSERVER`
   - Express: `NT SERVICE\MSSQL$SQLEXPRESS`
   - Named instance: `NT SERVICE\MSSQL$INSTANCENAME`
6. Click **OK** and restart SQL Server service

**Option 2: Via Command Line (All Windows Versions)**

Run PowerShell as Administrator:

```powershell
# For default instance
secedit /export /cfg C:\temp\secpol.cfg
(Get-Content C:\temp\secpol.cfg) -replace 'SeManageVolumePrivilege = .*', 'SeManageVolumePrivilege = *S-1-5-80-3880718306-3832830129-1677859214-2598158968-1052248003' | Set-Content C:\temp\secpol.cfg
secedit /configure /db secedit.sdb /cfg C:\temp\secpol.cfg
Remove-Item C:\temp\secpol.cfg

# Restart SQL Server
Restart-Service MSSQLSERVER
```

**Verify IFI is Enabled:**

Check SQL Server error log for this message after restart:
```
Database Instant File Initialization: enabled
```

Or run this query:
```sql
SELECT servicename, instant_file_initialization_enabled 
FROM sys.dm_server_services
WHERE servicename LIKE 'SQL Server%';
```

### Optimize SQL Server Recovery Model

For faster restores in non-production environments:

**Before restoring:**
```sql
-- Set to SIMPLE recovery for faster restore
-- (Only for dev/test environments!)
ALTER DATABASE [YourDatabase] SET RECOVERY SIMPLE;
```

**After restoring all databases:**
```sql
-- Return to FULL recovery for production
ALTER DATABASE [YourDatabase] SET RECOVERY FULL;
```

### Adjust SQL Server Memory Settings

Ensure SQL Server has adequate memory:

```sql
-- Check current settings
SELECT * FROM sys.configurations WHERE name IN ('max server memory (MB)', 'min server memory (MB)');

-- Set max memory (leave 4GB for OS, adjust based on your RAM)
-- Example: 16GB RAM = set max to 12GB (12288 MB)
EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;
EXEC sp_configure 'max server memory (MB)', 12288;
RECONFIGURE;
```

### Use Faster Storage

Restore performance depends heavily on disk I/O:

**Performance Rankings:**
1. **NVMe SSD**: ~3000-7000 MB/s (Best)
2. **SATA SSD**: ~500-550 MB/s (Good)
3. **HDD 7200 RPM**: ~100-150 MB/s (Slow)
4. **Network Share**: Varies (Usually slowest)

**Recommendation**: Configure `TempRestorePath` to point to your fastest drive:
```json
{
  "TempRestorePath": "E:\\SQLTemp\\Restore"
}
```

Where `E:\` is your SSD.

## Disable Antivirus Scanning

Antivirus real-time scanning can severely impact restore performance.

**Add SQL Server exclusions:**

### Windows Defender
```powershell
# Run as Administrator
Add-MpPreference -ExclusionPath "C:\Program Files\Microsoft SQL Server"
Add-MpPreference -ExclusionProcess "sqlservr.exe"
Add-MpPreference -ExclusionExtension ".mdf"
Add-MpPreference -ExclusionExtension ".ldf"
Add-MpPreference -ExclusionExtension ".bak"
```

### Other Antivirus
Add these paths/processes to exclusions:
- SQL Server data directory
- SQL Server log directory
- Temp restore directory
- `sqlservr.exe` process

## Network Considerations (If Using Network Backups)

If your backups are on a network share:

1. **Copy to local disk first** (this script does this automatically)
2. Use gigabit or faster network
3. Avoid WiFi for large restores
4. Consider compressing backups to reduce transfer time

## Database-Specific Optimizations

### For Very Large Databases (>100GB)

```json
{
  "QueryTimeout": 3600,
  "FastRestore": true
}
```

### For Multiple Small Databases

The script already processes databases sequentially. For parallel processing, you could:
- Run multiple script instances with different backup folders
- Use PowerShell jobs (advanced, requires script modification)

## Monitor Restore Progress

During restore, you can monitor in SQL Server Management Studio:

```sql
-- View active restore operations
SELECT 
    r.session_id,
    r.command,
    r.percent_complete,
    r.estimated_completion_time / 1000 / 60 AS estimated_minutes_remaining,
    CAST(r.total_elapsed_time / 1000.0 / 60.0 AS DECIMAL(10,2)) AS elapsed_minutes
FROM sys.dm_exec_requests r
WHERE r.command LIKE 'RESTORE%';
```

## Expected Performance

With all optimizations enabled:

| Database Size | Without IFI | With IFI | Storage Type |
|--------------|-------------|----------|--------------|
| 10 MB | 30-60 sec | 5-10 sec | SSD |
| 50 MB | 2-5 min | 10-20 sec | SSD |
| 100 MB | 5-10 min | 20-40 sec | SSD |
| 500 MB | 15-30 min | 1-2 min | SSD |
| 1 GB | 30-60 min | 2-5 min | SSD |

*Times are approximate and vary based on hardware*

## Troubleshooting Slow Restores

### Check Disk I/O
```powershell
# Monitor disk performance
Get-Counter '\PhysicalDisk(*)\Avg. Disk sec/Read', '\PhysicalDisk(*)\Avg. Disk sec/Write' -Continuous
```

Values over 15ms indicate slow disk performance.

### Check SQL Server Wait Statistics
```sql
-- During restore, check what SQL is waiting on
SELECT 
    wait_type,
    waiting_tasks_count,
    wait_time_ms,
    signal_wait_time_ms
FROM sys.dm_os_wait_stats
WHERE wait_type IN ('ASYNC_IO_COMPLETION', 'BACKUPIO', 'IO_COMPLETION', 'WRITELOG')
ORDER BY wait_time_ms DESC;
```

### Check for Blocking
```sql
-- Ensure no other processes are blocking the restore
EXEC sp_who2 'active';
```

## Configuration Examples

### Maximum Performance (Dev/Test)
```json
{
  "FastRestore": true,
  "DeleteTempFilesAfterRestore": true,
  "QueryTimeout": 600,
  "TempRestorePath": "E:\\SQLTemp\\Restore"
}
```

### Balanced (Production)
```json
{
  "FastRestore": false,
  "DeleteTempFilesAfterRestore": true,
  "QueryTimeout": 1200
}
```

### Large Databases
```json
{
  "FastRestore": true,
  "QueryTimeout": 3600,
  "MinimumFreeSpaceGB": 50
}
```

## Summary Checklist

For best performance, ensure:

- ✅ **Instant File Initialization is enabled** (biggest impact!)
- ✅ **FastRestore = true** in config.json
- ✅ SQL Server has adequate memory allocated
- ✅ Using SSD storage for restore operations
- ✅ Antivirus exclusions are configured
- ✅ No other heavy operations running on SQL Server
- ✅ Sufficient disk space (2x backup size + buffer)

## Still Slow?

If restores are still slow after all optimizations:

1. Check hardware: CPU, RAM, disk speed
2. Review SQL Server error log for issues
3. Check Windows Event Viewer for disk/system errors
4. Consider hardware upgrades (more RAM, faster storage)
5. Test backup file integrity: `RESTORE VERIFYONLY`

---

**Pro Tip**: The single most impactful optimization is enabling Instant File Initialization. This alone can reduce restore times by 90%+.
