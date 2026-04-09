import Foundation

struct Disk: Identifiable, Codable, Hashable {
    var id: String { deviceIdentifier }
    let deviceIdentifier: String
    let volumeName: String?
    let size: Int64
    let isInternal: Bool
    let isVirtual: Bool
    let path: String
    
    var displayName: String {
        let name = volumeName ?? "Untitled"
        let sizeGB = Double(size) / 1_000_000_000
        return "\(name) (\(String(format: "%.1f", sizeGB)) GB) [\(deviceIdentifier)]"
    }
}

class DiskManager {
    var disks: [Disk] = []
    
    func refreshDisks() -> [Disk] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/diskutil")
        process.arguments = ["list", "-plist", "external"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        
        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let plist = try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: Any],
               let allDisks = plist["AllDisksAndPartitions"] as? [[String: Any]] {
                
                var detectedDisks: [Disk] = []
                
                for diskEntry in allDisks {
                    if let devId = diskEntry["DeviceIdentifier"] as? String,
                       let size = diskEntry["Size"] as? Int64 {
                        
                        let volumeName = diskEntry["VolumeName"] as? String
                        let isInternal = diskEntry["Internal"] as? Bool ?? false
                        let isVirtual = diskEntry["VirtualOrPhysical"] as? String == "Virtual"
                        
                        detectedDisks.append(Disk(
                            deviceIdentifier: devId,
                            volumeName: volumeName,
                            size: size,
                            isInternal: isInternal,
                            isVirtual: isVirtual,
                            path: "/dev/\(devId)"
                        ))
                    }
                }
                self.disks = detectedDisks
                return detectedDisks
            }
        } catch {
            print("Failed to list disks: \(error)")
        }
        return []
    }
}
