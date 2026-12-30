import Foundation
import IOKit

private let SMCKernelIndex: UInt32 = 2
private let SMCReadBytes: UInt8 = 5
private let SMCReadKeyInfo: UInt8 = 9
private let SMCSize: Int = 32

private struct SMCVersion {
    var major: UInt8 = 0
    var minor: UInt8 = 0
    var build: UInt8 = 0
    var reserved: UInt8 = 0
    var release: UInt16 = 0
}

private struct SMCPLimitData {
    var version: UInt16 = 0
    var length: UInt16 = 0
    var cpuPLimit: UInt32 = 0
    var gpuPLimit: UInt32 = 0
    var memPLimit: UInt32 = 0
}

private struct SMCKeyInfo {
    var dataSize: UInt32 = 0
    var dataType: UInt32 = 0
    var dataAttributes: UInt8 = 0
}

private struct SMCKeyData {
    var key: UInt32 = 0
    var vers = SMCVersion()
    var pLimitData = SMCPLimitData()
    var keyInfo = SMCKeyInfo()
    var result: UInt8 = 0
    var status: UInt8 = 0
    var data8: UInt8 = 0
    var data32: UInt32 = 0
    var bytes: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8,
                UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) =
        (0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
}

struct SMCValue {
    var bytes: [UInt8]
    var dataType: String
}

final class SMCReader {
    private var connection: io_connect_t = 0

    init?() {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSMC"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        guard IOServiceOpen(service, mach_task_self_, 0, &connection) == KERN_SUCCESS else { return nil }
    }

    deinit {
        if connection != 0 { IOServiceClose(connection) }
    }

    func read(key: String) -> SMCValue? {
        guard key.utf8.count == 4, connection != 0 else { return nil }
        var input = SMCKeyData()
        var output = SMCKeyData()
        input.key = key.fourCharCode
        input.data8 = SMCReadKeyInfo
        var outputSize = MemoryLayout<SMCKeyData>.stride
        guard IOConnectCallStructMethod(connection, SMCKernelIndex, &input, MemoryLayout<SMCKeyData>.stride, &output, &outputSize) == KERN_SUCCESS else {
            return nil
        }

        let dataSize = Int(output.keyInfo.dataSize)
        guard dataSize > 0, dataSize <= SMCSize else { return nil }
        let dataType = output.keyInfo.dataType.fourCharString
        input.keyInfo.dataSize = output.keyInfo.dataSize
        input.data8 = SMCReadBytes
        outputSize = MemoryLayout<SMCKeyData>.stride
        guard IOConnectCallStructMethod(connection, SMCKernelIndex, &input, MemoryLayout<SMCKeyData>.stride, &output, &outputSize) == KERN_SUCCESS else {
            return nil
        }

        let bytes = withUnsafeBytes(of: &output.bytes) { Array($0.prefix(dataSize)) }
        return SMCValue(bytes: bytes, dataType: dataType)
    }
}

private extension UInt32 {
    var fourCharString: String {
        let bytes: [UInt8] = [
            UInt8((self >> 24) & 0xff),
            UInt8((self >> 16) & 0xff),
            UInt8((self >> 8) & 0xff),
            UInt8(self & 0xff)
        ]
        return String(bytes: bytes, encoding: .ascii) ?? "????"
    }
}

private extension String {
    var fourCharCode: UInt32 {
        utf8.reduce(0) { ($0 << 8) | UInt32($1) }
    }
}
