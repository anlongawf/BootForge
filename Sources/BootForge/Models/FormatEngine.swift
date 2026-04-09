import Foundation

enum FileSystem: String, CaseIterable {
    case fat32 = "MS-DOS"
    case exfat = "ExFAT"
    case macos = "Mac OS Extended"
}

enum PartitionScheme: String, CaseIterable {
    case mbr = "MBR"
    case gpt = "GPT"
}

class FormatEngine {
    func format(disk: Disk, name: String, fileSystem: FileSystem, scheme: PartitionScheme, completion: @escaping (Bool) -> Void) {
        print("--- Formatting \(disk.deviceIdentifier) as \(fileSystem.rawValue) (\(scheme.rawValue)) ---")
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/diskutil")
        process.arguments = ["eraseDisk", fileSystem.rawValue, name, scheme.rawValue, disk.path]
        
        do {
            try process.run()
            process.waitUntilExit()
            completion(process.terminationStatus == 0)
        } catch {
            print("Error: \(error.localizedDescription)")
            completion(false)
        }
    }
}
