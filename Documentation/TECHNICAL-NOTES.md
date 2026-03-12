# Technical Note: PowerShell Class Loading

## The Problem

When dot-sourcing PowerShell script files that contain class definitions, the classes may not be immediately available in the calling scope. This is a known limitation in PowerShell.

**Error you might see:**
```
Unable to find type [Logger].
```

Even though the loading shows:
```
Loading Logger.ps1... OK
```

## The Solution

Instead of using simple dot-sourcing (`. $modulePath`), we:

1. **Collect all module content** into a single string
2. **Execute it with Invoke-Expression** in the current scope
3. **This ensures all classes are available** when the script runs

## Implementation

```powershell
# OLD (doesn't work reliably):
. .\Modules\Logger.ps1

# NEW (works reliably):
$allModuleContent = ""
$allModuleContent += Get-Content -Path ".\Modules\Logger.ps1" -Raw
# ... collect all modules ...
Invoke-Expression $allModuleContent
```

## Why This Works

- **Invoke-Expression** executes the code in the current scope
- **All class definitions** are processed together
- **Classes become available** for immediate use
- **Maintains module organization** (separate files)
- **Single execution context** (same PowerShell window)

## Alternative Approaches (Not Used)

### 1. Using Modules (`.psm1` + `.psd1`)
Requires more complex setup with manifests and module installation.

### 2. Single Monolithic File
Loses the benefits of modular organization.

### 3. `using module` Statement
Requires proper PowerShell module structure and installation.

## Current Approach Benefits

✅ **Simple**: No complex module manifests needed
✅ **Organized**: Each class in its own file
✅ **Reliable**: Works consistently across PowerShell versions
✅ **Maintainable**: Easy to edit individual modules
✅ **Single Window**: All executes in same PowerShell session

## For Developers

When creating new modules:

1. **Create the .ps1 file** in `Modules/` folder
2. **Define your class** as normal
3. **Add to load order** in main script
4. **No special syntax needed** - just write normal PowerShell classes

The loading mechanism handles making classes available automatically.

## Performance Note

This approach:
- Reads all module files once
- Concatenates content in memory
- Executes as single block
- **Minimal performance impact** (happens once at startup)
- **Fast execution** after loading

---

**Bottom Line**: The current implementation solves the PowerShell class loading limitation while maintaining modular organization and ease of maintenance.
