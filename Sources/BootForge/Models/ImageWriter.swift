import Foundation

class ImageWriter {
    func createBootable(isoPath: URL, targetDisk: Disk, completion: @escaping (Bool) -> Void) {
        print("--- Creating Bootable Drive ---")
        
        // 1. Unmount disk
        print("-> Unmounting disk...")
        executeCommand(path: "/usr/sbin/diskutil", args: ["unmountDisk", targetDisk.path]) { success in
            guard success else {
                completion(false)
                return
            }
            
            // 2. Mount ISO
            print("-> Mounting ISO...")
            self.mountISO(isoPath: isoPath) { mountPoint in
                guard let mountPoint = mountPoint else {
                    print("Error: Could not mount ISO.")
                    completion(false)
                    return
                }
                
                // 3. Copy files (rsync)
                print("-> Copying files (This will take a few minutes)...")
                self.copyFiles(from: mountPoint, to: "/Volumes/\(targetDisk.volumeName ?? "UNTITLED")") { copySuccess in
                    // 4. Cleanup (Unmount ISO)
                    print("-> Cleaning up...")
                    self.executeCommand(path: "/usr/bin/hdiutil", args: ["detach", mountPoint]) { _ in
                        completion(copySuccess)
                    }
                }
            }
        }
    }
    
    private func mountISO(isoPath: URL, completion: @escaping (String?) -> Void) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
        process.arguments = ["mount", isoPath.path, "-plist"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        
        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let plist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
               let systemEntities = plist["system-entities"] as? [[String: Any]] {
                
                for entity in systemEntities {
                    if let mountPoint = entity["mount-point"] as? String {
                        completion(mountPoint)
                        return
                    }
                }
            }
            completion(nil)
        } catch {
            completion(nil)
        }
    }
    
    private func copyFiles(from: String, to: String, completion: @escaping (Bool) -> Void) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/rsync")
        process.arguments = ["-rv", "--progress", "\(from)/", "\(to)/"]
        
        do {
            try process.run()
            process.waitUntilExit()
            completion(process.terminationStatus == 0)
        } catch {
            completion(false)
        }
    }
    
    private func executeCommand(path: String, args: [String], completion: @escaping (Bool) -> Void) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = args
        do {
            try process.run()
            process.waitUntilExit()
            completion(process.terminationStatus == 0)
        } catch {
            completion(false)
        }
    }
}
