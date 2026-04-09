import Foundation

func printHeader() {
    print("""
    \u{001B}[1;35m
     ____              _   _____                     
    |  _ \\  ___   ___ | |_|  ___|__  _ __ __ _  ___ 
    | |_) |/ _ \\ / _ \\| __| |_ / _ \\| '__/ _` |/ _ \\
    |  _ <| (_) | (_) | |_|  _| (_) | | | (_| |  __/
    |_| \\_\\\\___/ \\___/ \\__|_|  \\___/|_|  \\__, |\\___|
                                         |___/      
    \u{001B}[0m
    \u{001B}[1;36mBootForge CLI v1.0 - The Ultimate USB Tool for macOS ARM\u{001B}[0m
    ---------------------------------------------------------
    """)
}

let diskManager = DiskManager()
let formatEngine = FormatEngine()
let imageWriter = ImageWriter()

func run() {
    printHeader()
    
    // 1. List Disks
    print("\u{001B}[1m[1] Scanning for external USB drives...\u{001B}[0m")
    let disks = diskManager.refreshDisks()
    
    if disks.isEmpty {
        print("\u{001B}[1;31mError: No external USB drives found.\u{001B}[0m")
        print("Please insert a USB drive and try again.")
        return
    }
    
    for (index, disk) in disks.enumerated() {
        print("\(index + 1)) \(disk.displayName)")
    }
    
    print("\nSelect a disk (1-\(disks.count)) or 'q' to quit: ", terminator: "")
    guard let input = readLine(), input != "q", let choice = Int(input), choice >= 1 && choice <= disks.count else {
        print("Exiting...")
        return
    }
    
    let targetDisk = disks[choice - 1]
    print("\u{001B}[1;32mSelected: \(targetDisk.deviceIdentifier)\u{001B}[0m")
    
    // 2. Select Mode
    print("\n\u{001B}[1m[2] Select Action:\u{001B}[0m")
    print("1) Format Only")
    print("2) Create Bootable USB from ISO")
    print("Choice: ", terminator: "")
    
    guard let modeInput = readLine() else { return }
    
    if modeInput == "1" {
        // Format Flow
        print("\nEnter Volume Name (default: BOOTFORGE): ", terminator: "")
        let name = readLine() ?? "BOOTFORGE"
        let finalName = name.isEmpty ? "BOOTFORGE" : name
        
        print("Confirm formatting \(targetDisk.deviceIdentifier)? All data will be lost! (y/n): ", terminator: "")
        if readLine()?.lowercased() == "y" {
            formatEngine.format(disk: targetDisk, name: finalName, fileSystem: .fat32, scheme: .gpt) { success in
                if success {
                    print("\n\u{001B}[1;32mSUCCESS: Disk formatted successfully!\u{001B}[0m")
                } else {
                    print("\n\u{001B}[1;31mFAILED: Could not format disk.\u{001B}[0m")
                }
            }
        }
    } else if modeInput == "2" {
        // Bootable Flow
        print("\nEnter full path to ISO file: ", terminator: "")
        guard let isoPathStr = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines), !isoPathStr.isEmpty else {
            print("Invalid path.")
            return
        }
        
        let isoURL = URL(fileURLWithPath: isoPathStr)
        
        print("Confirm creating bootable USB from \(isoURL.lastPathComponent) on \(targetDisk.deviceIdentifier)? (y/n): ", terminator: "")
        if readLine()?.lowercased() == "y" {
            imageWriter.createBootable(isoPath: isoURL, targetDisk: targetDisk) { success in
                if success {
                    print("\n\u{001B}[1;32mSUCCESS: Bootable USB created!\u{001B}[0m")
                } else {
                    print("\n\u{001B}[1;31mFAILED: Process failed.\u{001B}[0m")
                }
            }
        }
    }
}

run()
