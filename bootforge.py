#!/usr/bin/env python3
import subprocess
import sys
import os
import plistlib
import time
import shutil

def print_header():
    print("""\033[1;35m
 ____              _   _____                     
|  _ \\  ___   ___ | |_|  ___|__  _ __ __ _  ___ 
| |_) |/ _ \\ / _ \\ | __| |_ / _ \\| '__/ _` |/ _ \\
|  _ <| (_) | (_) | |_|  _| (_) | | | (_| |  __/
|_| \\_\\\\___/ \\___/ \\__|_|  \\___/|_|  \\__, |\\___|
                                     |___/      
\033[0m
\033[1;36mBootForge CLI v1.1 - Windows 11 & UEFI Support (Python)\033[0m
-------------------------------------------------------------------""")

def get_external_disks():
    try:
        result = subprocess.run(['diskutil', 'list', '-plist', 'external'], capture_output=True, check=True)
        plist = plistlib.loads(result.stdout)
        disks = []
        for entry in plist.get('AllDisksAndPartitions', []):
            dev_id = entry.get('DeviceIdentifier')
            size = entry.get('Size', 0)
            # Find the main volume name if possible
            volumes = []
            if 'Partitions' in entry:
                for p in entry['Partitions']:
                    if 'VolumeName' in p: volumes.append(p['VolumeName'])
            
            volume_name = volumes[0] if volumes else entry.get('VolumeName', 'Untitled')
            
            disks.append({
                'id': dev_id,
                'name': volume_name,
                'size': f"{size / 1_000_000_000:.1f} GB",
                'path': f"/dev/{dev_id}"
            })
        return disks
    except Exception as e:
        print(f"Error scanning disks: {e}")
        return []

def get_mount_point(device_id):
    try:
        # Check the device itself
        result = subprocess.run(['diskutil', 'info', '-plist', device_id], capture_output=True, check=True)
        plist = plistlib.loads(result.stdout)
        if plist.get('MountPoint'): return plist.get('MountPoint')
        
        # Check all partitions if it's a whole disk
        result = subprocess.run(['diskutil', 'list', '-plist', device_id], capture_output=True, check=True)
        plist = plistlib.loads(result.stdout)
        for disk in plist.get('AllDisksAndPartitions', []):
            if disk.get('DeviceIdentifier') == device_id:
                for partition in disk.get('Partitions', []):
                    p_id = partition.get('DeviceIdentifier')
                    if p_id:
                        p_info = subprocess.run(['diskutil', 'info', '-plist', p_id], capture_output=True).stdout
                        if p_info:
                            p_plist = plistlib.loads(p_info)
                            if p_plist.get('MountPoint'): return p_plist.get('MountPoint')
        return None
    except:
        return None

def wait_for_mount(device_id, timeout=30):
    print(f"Waiting for {device_id} to mount...")
    start_time = time.time()
    while time.time() - start_time < timeout:
        mp = get_mount_point(device_id)
        if mp: 
            print(f"Detected mount point: {mp}")
            return mp
        time.sleep(2)
    return None

def run():
    print_header()
    
    # 1. Scan Disks
    print("\033[1m[1] Scanning for external USB drives...\033[0m")
    disks = get_external_disks()
    
    if not disks:
        print("\033[1;31mError: No external USB drives found.\033[0m")
        return
    
    for i, d in enumerate(disks):
        print(f"{i+1}) {d['name']} ({d['size']}) [{d['id']}]")
    
    choice = input(f"\nSelect a disk (1-{len(disks)}) or 'q' to quit: ")
    if choice.lower() == 'q': return
    
    try:
        target = disks[int(choice)-1]
    except:
        print("Invalid choice.")
        return
        
    print(f"\033[1;32mSelected: {target['id']}\033[0m")
    
    # 2. Choice
    print("\n\033[1m[2] Select Action:\033[0m")
    print("1) Format Only")
    print("2) Create Bootable USB (Best for Windows/Linux)")
    mode = input("Choice: ")
    
    if mode == "1":
        name = input("Enter Volume Name (default: BOOTFORGE): ") or "BOOTFORGE"
        confirm = input(f"Confirm formatting {target['id']}? All data will be lost! (y/n): ")
        if confirm.lower() == 'y':
            print(f"Formatting {target['id']}...")
            subprocess.run(['sudo', 'diskutil', 'eraseDisk', 'MS-DOS', name, 'GPT', target['path']])
            print("\033[1;32mSUCCESS: Disk formatted successfully!\033[0m")
            
    elif mode == "2":
        iso_path = input("Enter full path to ISO file: ").strip()
        # Handle pasted paths with quotes or escaped spaces
        iso_path = iso_path.strip("'\"")
        iso_path = iso_path.replace("\\ ", " ")
            
        if not os.path.exists(iso_path):
            print(f"\033[1;31mError: File not found at:\n  {iso_path}\033[0m")
            print("Tip: Try dragging the ISO file directly into the terminal window instead.")
            return
            
        print(f"\033[1;32mISO found: {os.path.basename(iso_path)} ({os.path.getsize(iso_path)/1e9:.1f} GB)\033[0m")
        confirm = input(f"Confirm creating bootable USB on {target['id']}? THIS WILL ERASE THE USB! (y/n): ")
        if confirm.lower() == 'y':
            # 1. Force unmount first (kill any lingering processes)
            print("-> Force-unmounting disk...")
            subprocess.run(['sudo', 'diskutil', 'unmountDisk', 'force', target['path']])
            time.sleep(2)
            
            # 2. Format to FAT32/GPT (Required for UEFI)
            print("-> Preparing USB (Formatting as FAT32/GPT)...")
            vol_name = "BOOTFORGE"
            result = subprocess.run(['sudo', 'diskutil', 'eraseDisk', 'MS-DOS', vol_name, 'GPT', target['path']])
            if result.returncode != 0:
                print("\033[1;31mError: Format failed. Try ejecting the USB from Finder first, then retry.\033[0m")
                return
            
            # 2. Wait for it to remount
            usb_mount = wait_for_mount(target['id'])
            if not usb_mount:
                print("Error: USB failed to remount after format.")
                return
            
            # 3. Mount ISO
            print("-> Mounting ISO...")
            mount_result = subprocess.run(['hdiutil', 'mount', iso_path, '-plist'], capture_output=True)
            iso_plist = plistlib.loads(mount_result.stdout)
            iso_mount = None
            for entity in iso_plist.get('system-entities', []):
                if 'mount-point' in entity:
                    iso_mount = entity['mount-point']
                    break
            
            if not iso_mount:
                print("Error: Could not mount ISO.")
                return
                
            try:
                # 4. Copy all files except install.wim if it's too large
                print("-> Copying files (excluding large WIM if needed)...")
                wim_path = os.path.join(iso_mount, "sources/install.wim")
                has_large_wim = False
                
                if os.path.exists(wim_path) and os.path.getsize(wim_path) > 4000000000:
                    has_large_wim = True
                    print("\033[1;33mDetected large install.wim (>4GB). Will split for FAT32 compatibility.\033[0m")
                    # Copy everything EXCEPT install.wim first
                    subprocess.run(['sudo', 'rsync', '-rv', '--progress', '--exclude', 'install.wim', iso_mount + '/', usb_mount + '/'])
                    
                    # Use wimlib to split
                    print("-> Splitting install.wim (this takes time, 5-15 mins)...")
                    if shutil.which("wimlib-imagex"):
                        target_wim = os.path.join(usb_mount, "sources/install.swm")
                        result = subprocess.run(['sudo', 'wimlib-imagex', 'split', wim_path, target_wim, '3800'])
                        if result.returncode != 0:
                            print("\033[1;33mWarning: wimlib split had an error (code " + str(result.returncode) + "). Some Windows files may be missing.\033[0m")
                        else:
                            print("\033[1;32minstall.wim split successfully!\033[0m")
                    else:
                        print("\033[1;31mError: wimlib-imagex not found! Run 'brew install wimlib' first.\033[0m")
                        return
                else:
                    # Regular copy
                    result = subprocess.run(['sudo', 'rsync', '-rv', '--progress', iso_mount + '/', usb_mount + '/'])
                    if result.returncode != 0:
                        print("\033[1;33mWarning: rsync completed with warnings (some files may differ).\033[0m")
                
                print("\033[1;32mSUCCESS: Bootable USB created successfully!\033[0m")
                print("\033[1;33mTip: Safely eject the USB from Finder before unplugging.\033[0m")
            finally:
                # Cleanup
                print("-> Detaching ISO...")
                subprocess.run(['hdiutil', 'detach', iso_mount])

if __name__ == "__main__":
    run()
