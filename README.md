# 🛠️ BootForge

**BootForge** is a native, open-source macOS tool for formatting USB drives and creating bootable installation media (Windows, Linux, etc.). Optimized for macOS ARM (Apple Silicon) and Intel.

## 🚀 How to Run

Since macOS GUI builds can be complex without Xcode, we recommend using the robust **Python CLI version**:

```bash
python3 bootforge.py
```

## ✨ Features

- **Windows 11 Ready**: Automatically handles large `install.wim` files by splitting them for FAT32 compatibility.
- **UEFI Support**: Formats drives using GPT/FAT32 for modern BIOS/UEFI compatibility.
- **Safe Scanning**: Only lists external USB drives to prevent accidental system disk wipes.
- **Fast Copying**: Uses optimized `rsync` for high-speed file transfer.

## 🛠️ Prerequisites

- **Python 3** (Installed by default on macOS)
- **wimlib** (Required for Windows ISOs > 4GB):
  ```bash
  brew install wimlib
  ```

## 📝 Usage Notes

1. **Permissions**: The app requires `sudo` permissions to format and write to system-level USB mount points.
2. **UEFI Boot**: When booting from the created USB, you might see two UEFI entries. Select the **second one** or the one representing the main data partition to start the installer.
3. **Full Disk Access**: Ensure your Terminal app has **Full Disk Access** in *System Settings > Privacy & Security*.

## 📄 License
MIT - Free for all.
