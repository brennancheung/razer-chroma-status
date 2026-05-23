import Foundation

/// Constants for Razer USB protocol communication.
public enum RazerConstants {
    public static let vendorId: UInt16 = 0x1532
    public static let dockChromaPid: UInt16 = 0x0F21
    public static let dockTBPid: UInt16 = 0x122E
    public static let reportLength: Int = 90
    public static let transactionId: UInt8 = 0x1F
}

/// A 90-byte HID report used to communicate with Razer devices.
public struct RazerReport {
    public var status: UInt8
    public var transactionId: UInt8
    public var remainingPackets: UInt16
    public var protocolType: UInt8
    public var dataSize: UInt8
    public var commandClass: UInt8
    public var commandId: UInt8
    public var arguments: [UInt8] // 80 bytes
    public var crc: UInt8
    public var reserved: UInt8

    public init(
        status: UInt8 = 0,
        transactionId: UInt8 = RazerConstants.transactionId,
        remainingPackets: UInt16 = 0,
        protocolType: UInt8 = 0,
        dataSize: UInt8 = 0,
        commandClass: UInt8 = 0,
        commandId: UInt8 = 0,
        arguments: [UInt8] = [UInt8](repeating: 0, count: 80),
        crc: UInt8 = 0,
        reserved: UInt8 = 0
    ) {
        self.status = status
        self.transactionId = transactionId
        self.remainingPackets = remainingPackets
        self.protocolType = protocolType
        self.dataSize = dataSize
        self.commandClass = commandClass
        self.commandId = commandId
        // Ensure arguments is always exactly 80 bytes
        var args = arguments
        if args.count < 80 {
            args.append(contentsOf: [UInt8](repeating: 0, count: 80 - args.count))
        } else if args.count > 80 {
            args = Array(args.prefix(80))
        }
        self.arguments = args
        self.crc = crc
        self.reserved = reserved
    }

    /// Initialize a report from a raw 90-byte buffer.
    public init?(from bytes: [UInt8]) {
        guard bytes.count == RazerConstants.reportLength else { return nil }
        self.status = bytes[0]
        self.transactionId = bytes[1]
        self.remainingPackets = UInt16(bytes[2]) << 8 | UInt16(bytes[3])
        self.protocolType = bytes[4]
        self.dataSize = bytes[5]
        self.commandClass = bytes[6]
        self.commandId = bytes[7]
        self.arguments = Array(bytes[8..<88])
        self.crc = bytes[88]
        self.reserved = bytes[89]
    }

    /// Compute the CRC by XOR-ing bytes 2 through 87 of the serialized report.
    public func computeCRC() -> UInt8 {
        let raw = serializedWithoutCRC()
        var crc: UInt8 = 0
        for i in 2..<88 {
            crc ^= raw[i]
        }
        return crc
    }

    /// Serialize the report into a 90-byte array (with CRC computed).
    public func serialized() -> [UInt8] {
        var bytes = serializedWithoutCRC()
        bytes[88] = computeCRC()
        return bytes
    }

    /// Internal serialization without computing CRC.
    private func serializedWithoutCRC() -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: RazerConstants.reportLength)
        bytes[0] = status
        bytes[1] = transactionId
        bytes[2] = UInt8((remainingPackets >> 8) & 0xFF)
        bytes[3] = UInt8(remainingPackets & 0xFF)
        bytes[4] = protocolType
        bytes[5] = dataSize
        bytes[6] = commandClass
        bytes[7] = commandId
        for i in 0..<80 {
            bytes[8 + i] = arguments[i]
        }
        bytes[88] = crc
        bytes[89] = reserved
        return bytes
    }
}

/// Factory methods for building common Razer HID commands.
public enum RazerCommand {
    /// Build a static color command.
    public static func staticColor(r: UInt8, g: UInt8, b: UInt8) -> RazerReport {
        var args = [UInt8](repeating: 0, count: 80)
        args[0] = 0x01
        args[1] = 0x00
        args[2] = 0x01
        args[5] = 0x01
        args[6] = r
        args[7] = g
        args[8] = b
        return RazerReport(
            dataSize: 0x09,
            commandClass: 0x0F,
            commandId: 0x02,
            arguments: args
        )
    }

    /// Build a brightness command (0-255).
    public static func brightness(_ value: UInt8) -> RazerReport {
        var args = [UInt8](repeating: 0, count: 80)
        args[0] = 0x01
        args[1] = 0x00
        args[2] = value
        return RazerReport(
            dataSize: 0x03,
            commandClass: 0x0F,
            commandId: 0x04,
            arguments: args
        )
    }

    /// Build an "off" (no effect) command.
    public static func off() -> RazerReport {
        var args = [UInt8](repeating: 0, count: 80)
        args[0] = 0x01
        args[1] = 0x00
        args[2] = 0x00
        return RazerReport(
            dataSize: 0x06,
            commandClass: 0x0F,
            commandId: 0x02,
            arguments: args
        )
    }

    public static func breathingSingle(r: UInt8, g: UInt8, b: UInt8) -> RazerReport {
        var args = [UInt8](repeating: 0, count: 80)
        args[0] = 0x01
        args[1] = 0x00
        args[2] = 0x02
        args[5] = 0x01
        args[6] = r
        args[7] = g
        args[8] = b
        return RazerReport(
            dataSize: 0x09,
            commandClass: 0x0F,
            commandId: 0x02,
            arguments: args
        )
    }

    public static func breathingDual(r1: UInt8, g1: UInt8, b1: UInt8, r2: UInt8, g2: UInt8, b2: UInt8) -> RazerReport {
        var args = [UInt8](repeating: 0, count: 80)
        args[0] = 0x01
        args[1] = 0x00
        args[2] = 0x02
        args[5] = 0x02
        args[6] = r1
        args[7] = g1
        args[8] = b1
        args[9] = r2
        args[10] = g2
        args[11] = b2
        return RazerReport(
            dataSize: 0x0C,
            commandClass: 0x0F,
            commandId: 0x02,
            arguments: args
        )
    }

    public static func breathingRandom() -> RazerReport {
        var args = [UInt8](repeating: 0, count: 80)
        args[0] = 0x01
        args[1] = 0x00
        args[2] = 0x02
        args[5] = 0x00
        return RazerReport(
            dataSize: 0x09,
            commandClass: 0x0F,
            commandId: 0x02,
            arguments: args
        )
    }
}
