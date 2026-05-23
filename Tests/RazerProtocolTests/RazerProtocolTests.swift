import XCTest
@testable import RazerProtocol

final class RazerProtocolTests: XCTestCase {

    // MARK: - RazerConstants

    func testConstants() {
        XCTAssertEqual(RazerConstants.vendorId, 0x1532)
        XCTAssertEqual(RazerConstants.dockChromaPid, 0x0F21)
        XCTAssertEqual(RazerConstants.dockTBPid, 0x122E)
        XCTAssertEqual(RazerConstants.reportLength, 90)
        XCTAssertEqual(RazerConstants.transactionId, 0x1F)
    }

    // MARK: - RazerReport struct basics

    func testDefaultInitProduces90Bytes() {
        let report = RazerReport()
        let bytes = report.serialized()
        XCTAssertEqual(bytes.count, 90)
    }

    func testDefaultTransactionId() {
        let report = RazerReport()
        XCTAssertEqual(report.transactionId, 0x1F)
    }

    func testDefaultFieldsAreZero() {
        let report = RazerReport()
        XCTAssertEqual(report.status, 0)
        XCTAssertEqual(report.remainingPackets, 0)
        XCTAssertEqual(report.protocolType, 0)
        XCTAssertEqual(report.dataSize, 0)
        XCTAssertEqual(report.commandClass, 0)
        XCTAssertEqual(report.commandId, 0)
        XCTAssertEqual(report.reserved, 0)
    }

    func testArgumentsAlwaysExactly80Bytes() {
        // Default: 80 zeros
        let r1 = RazerReport()
        XCTAssertEqual(r1.arguments.count, 80)

        // Fewer than 80 provided: padded with zeros
        let r2 = RazerReport(arguments: [0x01, 0x02, 0x03])
        XCTAssertEqual(r2.arguments.count, 80)
        XCTAssertEqual(r2.arguments[0], 0x01)
        XCTAssertEqual(r2.arguments[1], 0x02)
        XCTAssertEqual(r2.arguments[2], 0x03)
        XCTAssertEqual(r2.arguments[3], 0x00)
        XCTAssertEqual(r2.arguments[79], 0x00)

        // More than 80 provided: truncated
        let longArgs = [UInt8](repeating: 0xFF, count: 100)
        let r3 = RazerReport(arguments: longArgs)
        XCTAssertEqual(r3.arguments.count, 80)
        XCTAssertEqual(r3.arguments[79], 0xFF)
    }

    func testEmptyArgsPaddedTo80() {
        let r = RazerReport(arguments: [])
        XCTAssertEqual(r.arguments.count, 80)
        XCTAssertTrue(r.arguments.allSatisfy { $0 == 0 })
    }

    // MARK: - Serialization byte layout

    /// Verify the exact byte positions in the serialized 90-byte buffer match
    /// the C struct layout (packed, no padding).
    func testSerializationByteLayout() {
        var report = RazerReport()
        report.status = 0xAA
        report.transactionId = 0xBB
        report.remainingPackets = 0x1234
        report.protocolType = 0xCC
        report.dataSize = 0xDD
        report.commandClass = 0xEE
        report.commandId = 0xFF
        report.arguments[0] = 0x42
        report.arguments[79] = 0x99
        report.reserved = 0x77

        let bytes = report.serialized()

        XCTAssertEqual(bytes[0], 0xAA, "byte 0 = status")
        XCTAssertEqual(bytes[1], 0xBB, "byte 1 = transaction_id")
        XCTAssertEqual(bytes[2], 0x12, "byte 2 = remaining_packets high byte")
        XCTAssertEqual(bytes[3], 0x34, "byte 3 = remaining_packets low byte")
        XCTAssertEqual(bytes[4], 0xCC, "byte 4 = protocol_type")
        XCTAssertEqual(bytes[5], 0xDD, "byte 5 = data_size")
        XCTAssertEqual(bytes[6], 0xEE, "byte 6 = command_class")
        XCTAssertEqual(bytes[7], 0xFF, "byte 7 = command_id")
        XCTAssertEqual(bytes[8], 0x42, "byte 8 = arguments[0]")
        XCTAssertEqual(bytes[87], 0x99, "byte 87 = arguments[79]")
        // byte 88 = CRC (computed)
        XCTAssertEqual(bytes[89], 0x77, "byte 89 = reserved")
    }

    // MARK: - CRC computation

    /// The protocol CRC XORs bytes 2 through 87 inclusive.
    /// Verify the Swift implementation matches this exactly.
    func testCRCXorsBytes2Through87() {
        // Build a report where we know every byte, compute CRC by hand.
        // Use a simple report: all zeros except transactionId=0x1F.
        let report = RazerReport()
        // All fields except transactionId (byte 1) are 0.
        // bytes[2..87] are all 0, so CRC should be 0.
        XCTAssertEqual(report.computeCRC(), 0x00)
    }

    func testCRCSingleNonZeroByte() {
        // dataSize = 0x09 is at byte 5. CRC = XOR of bytes 2..87.
        // Only byte 5 is nonzero among bytes 2..87, so CRC = 0x09.
        var report = RazerReport()
        report.dataSize = 0x09
        XCTAssertEqual(report.computeCRC(), 0x09)
    }

    func testCRCMultipleNonZeroBytes() {
        // dataSize=0x09 (byte 5), commandClass=0x0F (byte 6), commandId=0x02 (byte 7)
        // CRC = 0x09 ^ 0x0F ^ 0x02 = 0x04
        var report = RazerReport()
        report.dataSize = 0x09
        report.commandClass = 0x0F
        report.commandId = 0x02
        XCTAssertEqual(report.computeCRC(), 0x04)
    }

    /// Verify CRC for the exact static color deep purple command.
    /// C behavior: init_report zeroes everything, sets txid=0x1F, dataSize=0x09, class=0x0F, cmd=0x02.
    /// Then args[0]=0x01, args[2]=0x01, args[5]=0x01, args[6]=0x30, args[8]=0x70.
    /// Non-zero bytes in range [2..87]:
    ///   byte  5 = 0x09 (dataSize)
    ///   byte  6 = 0x0F (commandClass)
    ///   byte  7 = 0x02 (commandId)
    ///   byte  8 = 0x01 (args[0])
    ///   byte 10 = 0x01 (args[2])
    ///   byte 13 = 0x01 (args[5])
    ///   byte 14 = 0x30 (args[6])
    ///   byte 16 = 0x70 (args[8])
    /// CRC = 0x09 ^ 0x0F ^ 0x02 ^ 0x01 ^ 0x01 ^ 0x01 ^ 0x30 ^ 0x70
    ///     = 0x09 ^ 0x0F = 0x06
    ///     ^ 0x02 = 0x04
    ///     ^ 0x01 = 0x05
    ///     ^ 0x01 = 0x04
    ///     ^ 0x01 = 0x05
    ///     ^ 0x30 = 0x35
    ///     ^ 0x70 = 0x45
    func testCRCForStaticColorDeepPurple() {
        let report = RazerCommand.staticColor(r: 0x30, g: 0x00, b: 0x70)
        XCTAssertEqual(report.computeCRC(), 0x45)
    }

    /// Verify the CRC is placed at byte 88 in the serialized output.
    func testCRCPlacedAtByte88() {
        let report = RazerCommand.staticColor(r: 0x30, g: 0x00, b: 0x70)
        let bytes = report.serialized()
        XCTAssertEqual(bytes[88], 0x45)
    }

    // MARK: - Round-trip serialization

    func testRoundTripPreservesAllFields() {
        let original = RazerCommand.staticColor(r: 0x30, g: 0x00, b: 0x70)
        let bytes = original.serialized()
        let decoded = RazerReport(from: bytes)

        XCTAssertNotNil(decoded)
        guard let d = decoded else { return }

        XCTAssertEqual(d.status, original.status)
        XCTAssertEqual(d.transactionId, original.transactionId)
        XCTAssertEqual(d.remainingPackets, original.remainingPackets)
        XCTAssertEqual(d.protocolType, original.protocolType)
        XCTAssertEqual(d.dataSize, original.dataSize)
        XCTAssertEqual(d.commandClass, original.commandClass)
        XCTAssertEqual(d.commandId, original.commandId)
        XCTAssertEqual(d.arguments, original.arguments)
        XCTAssertEqual(d.crc, original.serialized()[88], "CRC should match serialized CRC")
        XCTAssertEqual(d.reserved, original.reserved)
    }

    func testRoundTripBrightnessCommand() {
        let original = RazerCommand.brightness(51)
        let bytes = original.serialized()
        let decoded = RazerReport(from: bytes)

        XCTAssertNotNil(decoded)
        guard let d = decoded else { return }

        XCTAssertEqual(d.transactionId, 0x1F)
        XCTAssertEqual(d.dataSize, 0x03)
        XCTAssertEqual(d.commandClass, 0x0F)
        XCTAssertEqual(d.commandId, 0x04)
        XCTAssertEqual(d.arguments[0], 0x01)
        XCTAssertEqual(d.arguments[1], 0x00)
        XCTAssertEqual(d.arguments[2], 51)
    }

    func testRoundTripOffCommand() {
        let original = RazerCommand.off()
        let bytes = original.serialized()
        let decoded = RazerReport(from: bytes)

        XCTAssertNotNil(decoded)
        guard let d = decoded else { return }

        XCTAssertEqual(d.dataSize, 0x06)
        XCTAssertEqual(d.commandClass, 0x0F)
        XCTAssertEqual(d.commandId, 0x02)
        XCTAssertEqual(d.arguments[0], 0x01)
        XCTAssertEqual(d.arguments[1], 0x00)
        XCTAssertEqual(d.arguments[2], 0x00)
    }

    // MARK: - Deserialization rejection

    func testRejectWrongLengthBytes() {
        XCTAssertNil(RazerReport(from: []))
        XCTAssertNil(RazerReport(from: [0x00]))
        XCTAssertNil(RazerReport(from: [UInt8](repeating: 0, count: 89)))
        XCTAssertNil(RazerReport(from: [UInt8](repeating: 0, count: 91)))
    }

    func testAcceptExactly90Bytes() {
        let bytes = [UInt8](repeating: 0, count: 90)
        XCTAssertNotNil(RazerReport(from: bytes))
    }

    // MARK: - RazerCommand.staticColor

    /// Static color command layout:
    ///   init_report(&req, 0x0F, 0x02, 0x09);
    ///   req.arguments[0] = 0x01; req.arguments[1] = 0x00; req.arguments[2] = 0x01;
    ///   req.arguments[5] = 0x01; req.arguments[6] = r; req.arguments[7] = g; req.arguments[8] = b;
    func testStaticColorFieldValues() {
        let report = RazerCommand.staticColor(r: 0xFF, g: 0x80, b: 0x00)

        XCTAssertEqual(report.status, 0x00)
        XCTAssertEqual(report.transactionId, 0x1F)
        XCTAssertEqual(report.remainingPackets, 0)
        XCTAssertEqual(report.protocolType, 0)
        XCTAssertEqual(report.dataSize, 0x09)
        XCTAssertEqual(report.commandClass, 0x0F)
        XCTAssertEqual(report.commandId, 0x02)
        XCTAssertEqual(report.reserved, 0)
    }

    func testStaticColorArguments() {
        let report = RazerCommand.staticColor(r: 0xFF, g: 0x80, b: 0x00)

        XCTAssertEqual(report.arguments[0], 0x01, "args[0] = variable_storage")
        XCTAssertEqual(report.arguments[1], 0x00, "args[1] = led_id")
        XCTAssertEqual(report.arguments[2], 0x01, "args[2] = effect (static=1)")
        XCTAssertEqual(report.arguments[3], 0x00, "args[3] = 0")
        XCTAssertEqual(report.arguments[4], 0x00, "args[4] = 0")
        XCTAssertEqual(report.arguments[5], 0x01, "args[5] = num_colors")
        XCTAssertEqual(report.arguments[6], 0xFF, "args[6] = R")
        XCTAssertEqual(report.arguments[7], 0x80, "args[7] = G")
        XCTAssertEqual(report.arguments[8], 0x00, "args[8] = B")
    }

    func testStaticColorDeepPurpleExactBytes() {
        let report = RazerCommand.staticColor(r: 0x30, g: 0x00, b: 0x70)
        let bytes = report.serialized()

        // From protocol.md example:
        // 00 1f 00 00 00 09 0f 02 01 00 01 00 00 01 30 00 70 ...zeros... CRC 00
        XCTAssertEqual(bytes[0], 0x00, "status")
        XCTAssertEqual(bytes[1], 0x1F, "transaction_id")
        XCTAssertEqual(bytes[2], 0x00, "remaining_packets high")
        XCTAssertEqual(bytes[3], 0x00, "remaining_packets low")
        XCTAssertEqual(bytes[4], 0x00, "protocol_type")
        XCTAssertEqual(bytes[5], 0x09, "data_size")
        XCTAssertEqual(bytes[6], 0x0F, "command_class")
        XCTAssertEqual(bytes[7], 0x02, "command_id")
        XCTAssertEqual(bytes[8], 0x01, "args[0]")
        XCTAssertEqual(bytes[9], 0x00, "args[1]")
        XCTAssertEqual(bytes[10], 0x01, "args[2]")
        XCTAssertEqual(bytes[11], 0x00, "args[3]")
        XCTAssertEqual(bytes[12], 0x00, "args[4]")
        XCTAssertEqual(bytes[13], 0x01, "args[5]")
        XCTAssertEqual(bytes[14], 0x30, "args[6]=R")
        XCTAssertEqual(bytes[15], 0x00, "args[7]=G")
        XCTAssertEqual(bytes[16], 0x70, "args[8]=B")

        // Rest of arguments (args[9]..args[79]) should be 0
        for i in 17...87 {
            XCTAssertEqual(bytes[i], 0x00, "byte \(i) should be 0")
        }

        XCTAssertEqual(bytes[88], 0x45, "CRC")
        XCTAssertEqual(bytes[89], 0x00, "reserved")
    }

    func testStaticColorRemainingArgsAreZero() {
        let report = RazerCommand.staticColor(r: 0x30, g: 0x00, b: 0x70)
        // args[9] through args[79] should all be zero
        for i in 9..<80 {
            XCTAssertEqual(report.arguments[i], 0x00, "arguments[\(i)] should be 0")
        }
    }

    // MARK: - RazerCommand.brightness

    /// Brightness command layout:
    ///   init_report(&req, 0x0F, 0x04, 0x03);
    ///   req.arguments[0] = 0x01; req.arguments[1] = 0x00; req.arguments[2] = brightness;
    func testBrightnessFieldValues() {
        let report = RazerCommand.brightness(51)

        XCTAssertEqual(report.status, 0x00)
        XCTAssertEqual(report.transactionId, 0x1F)
        XCTAssertEqual(report.remainingPackets, 0)
        XCTAssertEqual(report.protocolType, 0)
        XCTAssertEqual(report.dataSize, 0x03)
        XCTAssertEqual(report.commandClass, 0x0F)
        XCTAssertEqual(report.commandId, 0x04)
        XCTAssertEqual(report.reserved, 0)
    }

    func testBrightnessArguments() {
        let report = RazerCommand.brightness(51)

        XCTAssertEqual(report.arguments[0], 0x01)
        XCTAssertEqual(report.arguments[1], 0x00)
        XCTAssertEqual(report.arguments[2], 51)
    }

    func testBrightnessRemainingArgsAreZero() {
        let report = RazerCommand.brightness(51)
        for i in 3..<80 {
            XCTAssertEqual(report.arguments[i], 0x00, "arguments[\(i)] should be 0")
        }
    }

    func testBrightnessCRC() {
        // Non-zero bytes in [2..87]: byte5=0x03, byte6=0x0F, byte7=0x04, byte8=0x01, byte10=51(0x33)
        // CRC = 0x03 ^ 0x0F ^ 0x04 ^ 0x01 ^ 0x33
        //     = 0x03 ^ 0x0F = 0x0C
        //     ^ 0x04 = 0x08
        //     ^ 0x01 = 0x09
        //     ^ 0x33 = 0x3A
        let report = RazerCommand.brightness(51)
        XCTAssertEqual(report.computeCRC(), 0x3A)
    }

    func testBrightnessExactBytes() {
        let report = RazerCommand.brightness(51)
        let bytes = report.serialized()

        XCTAssertEqual(bytes[0], 0x00)
        XCTAssertEqual(bytes[1], 0x1F)
        XCTAssertEqual(bytes[2], 0x00)
        XCTAssertEqual(bytes[3], 0x00)
        XCTAssertEqual(bytes[4], 0x00)
        XCTAssertEqual(bytes[5], 0x03)
        XCTAssertEqual(bytes[6], 0x0F)
        XCTAssertEqual(bytes[7], 0x04)
        XCTAssertEqual(bytes[8], 0x01)
        XCTAssertEqual(bytes[9], 0x00)
        XCTAssertEqual(bytes[10], 51)
        for i in 11...87 {
            XCTAssertEqual(bytes[i], 0x00, "byte \(i) should be 0")
        }
        XCTAssertEqual(bytes[88], 0x3A, "CRC")
        XCTAssertEqual(bytes[89], 0x00)
    }

    func testBrightnessZero() {
        let report = RazerCommand.brightness(0)
        XCTAssertEqual(report.arguments[2], 0)
    }

    func testBrightnessMax() {
        let report = RazerCommand.brightness(255)
        XCTAssertEqual(report.arguments[2], 255)
    }

    // MARK: - RazerCommand.off

    /// Off/no-effect command layout:
    ///   init_report(&req, 0x0F, 0x02, 0x06);
    ///   req.arguments[0] = 0x01; req.arguments[1] = 0x00; req.arguments[2] = 0x00;
    func testOffFieldValues() {
        let report = RazerCommand.off()

        XCTAssertEqual(report.status, 0x00)
        XCTAssertEqual(report.transactionId, 0x1F)
        XCTAssertEqual(report.remainingPackets, 0)
        XCTAssertEqual(report.protocolType, 0)
        XCTAssertEqual(report.dataSize, 0x06)
        XCTAssertEqual(report.commandClass, 0x0F)
        XCTAssertEqual(report.commandId, 0x02)
        XCTAssertEqual(report.reserved, 0)
    }

    func testOffArguments() {
        let report = RazerCommand.off()

        XCTAssertEqual(report.arguments[0], 0x01)
        XCTAssertEqual(report.arguments[1], 0x00)
        XCTAssertEqual(report.arguments[2], 0x00)
    }

    func testOffRemainingArgsAreZero() {
        let report = RazerCommand.off()
        for i in 3..<80 {
            XCTAssertEqual(report.arguments[i], 0x00, "arguments[\(i)] should be 0")
        }
    }

    func testOffCRC() {
        // Non-zero bytes in [2..87]: byte5=0x06, byte6=0x0F, byte7=0x02, byte8=0x01
        // CRC = 0x06 ^ 0x0F ^ 0x02 ^ 0x01
        //     = 0x06 ^ 0x0F = 0x09
        //     ^ 0x02 = 0x0B
        //     ^ 0x01 = 0x0A
        let report = RazerCommand.off()
        XCTAssertEqual(report.computeCRC(), 0x0A)
    }

    func testOffExactBytes() {
        let report = RazerCommand.off()
        let bytes = report.serialized()

        XCTAssertEqual(bytes[0], 0x00)
        XCTAssertEqual(bytes[1], 0x1F)
        XCTAssertEqual(bytes[2], 0x00)
        XCTAssertEqual(bytes[3], 0x00)
        XCTAssertEqual(bytes[4], 0x00)
        XCTAssertEqual(bytes[5], 0x06)
        XCTAssertEqual(bytes[6], 0x0F)
        XCTAssertEqual(bytes[7], 0x02)
        XCTAssertEqual(bytes[8], 0x01)
        XCTAssertEqual(bytes[9], 0x00)
        XCTAssertEqual(bytes[10], 0x00)
        for i in 11...87 {
            XCTAssertEqual(bytes[i], 0x00, "byte \(i) should be 0")
        }
        XCTAssertEqual(bytes[88], 0x0A, "CRC")
        XCTAssertEqual(bytes[89], 0x00)
    }

    // MARK: - Protocol report initialization behavior

    /// Reports default to zeroed fields plus transaction_id = 0x1F.
    /// Verify that all Swift command builders match this: everything zero except
    /// transactionId, dataSize, commandClass, commandId, and the relevant args.
    func testInitReportMatchesProtocolDefaults() {
        // Test with staticColor as representative
        let report = RazerCommand.staticColor(r: 0x30, g: 0x00, b: 0x70)

        // Fields that default to zero
        XCTAssertEqual(report.status, 0x00, "status defaults to zero")
        XCTAssertEqual(report.remainingPackets, 0, "remaining_packets defaults to zero")
        XCTAssertEqual(report.protocolType, 0x00, "protocol_type defaults to zero")
        XCTAssertEqual(report.reserved, 0x00, "reserved defaults to zero")

        // Fields that are explicitly set by default
        XCTAssertEqual(report.transactionId, 0x1F, "transaction_id defaults to 0x1F")
    }

    // MARK: - Protocol CRC range

    /// The C report_crc function XORs bytes at indices 2..87 (i.e., `for (int i = 2; i < 88; i++)`).
    /// This means it skips byte 0 (status) and byte 1 (transaction_id), and stops before
    /// byte 88 (crc) and byte 89 (reserved).
    /// Verify that changing byte 0 or 1 does NOT affect CRC, but changing byte 2 DOES.
    func testCRCSkipsStatusAndTransactionId() {
        let base = RazerReport()
        let baseCRC = base.computeCRC()

        // Changing status (byte 0) should NOT change CRC
        var withStatus = RazerReport()
        withStatus.status = 0xFF
        XCTAssertEqual(withStatus.computeCRC(), baseCRC,
                       "CRC should not include byte 0 (status)")

        // Changing transactionId (byte 1) should NOT change CRC
        let withTxId = RazerReport(transactionId: 0x00)
        XCTAssertEqual(withTxId.computeCRC(), baseCRC,
                       "CRC should not include byte 1 (transactionId)")
    }

    func testCRCIncludesBytes2Through87() {
        let base = RazerReport()
        let baseCRC = base.computeCRC()

        // Changing remainingPackets (bytes 2-3) should change CRC
        var withPackets = RazerReport()
        withPackets.remainingPackets = 0x0001
        XCTAssertNotEqual(withPackets.computeCRC(), baseCRC,
                          "CRC should include byte 3 (remainingPackets low)")

        // Changing protocolType (byte 4) should change CRC
        var withProto = RazerReport()
        withProto.protocolType = 0x01
        XCTAssertNotEqual(withProto.computeCRC(), baseCRC,
                          "CRC should include byte 4 (protocolType)")

        // Changing last argument byte (byte 87 = arguments[79]) should change CRC
        var withLastArg = RazerReport()
        withLastArg.arguments[79] = 0x01
        XCTAssertNotEqual(withLastArg.computeCRC(), baseCRC,
                          "CRC should include byte 87 (arguments[79])")
    }

    func testCRCDoesNotIncludeReserved() {
        let base = RazerReport()
        let baseCRC = base.computeCRC()

        // Changing reserved (byte 89) should NOT change CRC
        var withReserved = RazerReport()
        withReserved.reserved = 0xFF
        XCTAssertEqual(withReserved.computeCRC(), baseCRC,
                       "CRC should not include byte 89 (reserved)")
    }

    // MARK: - Serialized CRC is auto-computed

    /// The serialized() method should auto-compute and insert CRC at byte 88,
    /// regardless of the report's .crc property value.
    func testSerializedAutoComputesCRC() {
        var report = RazerReport()
        report.crc = 0xFF // Set a wrong CRC manually
        let bytes = report.serialized()
        XCTAssertEqual(bytes[88], report.computeCRC(),
                       "serialized() should compute CRC, not use stored .crc value")
    }

    // MARK: - Edge cases for different color values

    func testStaticColorBlack() {
        let report = RazerCommand.staticColor(r: 0x00, g: 0x00, b: 0x00)
        XCTAssertEqual(report.arguments[6], 0x00)
        XCTAssertEqual(report.arguments[7], 0x00)
        XCTAssertEqual(report.arguments[8], 0x00)
    }

    func testStaticColorWhite() {
        let report = RazerCommand.staticColor(r: 0xFF, g: 0xFF, b: 0xFF)
        XCTAssertEqual(report.arguments[6], 0xFF)
        XCTAssertEqual(report.arguments[7], 0xFF)
        XCTAssertEqual(report.arguments[8], 0xFF)
    }

    func testStaticColorCRCVariesWithColor() {
        // Use colors that differ in XOR result (not just position).
        // XOR is position-independent, so (0xFF,0,0) vs (0,0xFF,0) produce the same CRC.
        // Instead, use colors with genuinely different XOR-of-RGB values.
        let r1 = RazerCommand.staticColor(r: 0x30, g: 0x00, b: 0x70) // XOR = 0x30^0x70 = 0x40
        let r2 = RazerCommand.staticColor(r: 0xFF, g: 0x00, b: 0x00) // XOR = 0xFF
        let r3 = RazerCommand.staticColor(r: 0xAA, g: 0x55, b: 0x00) // XOR = 0xAA^0x55 = 0xFF -- same as r2

        // r1 vs r2 should differ
        XCTAssertNotEqual(r1.computeCRC(), r2.computeCRC())
        // r2 vs r3: both have RGB XOR = 0xFF, so their CRCs are equal -- verify that
        XCTAssertEqual(r2.computeCRC(), r3.computeCRC(),
                       "Colors with same XOR-of-RGB should produce same CRC (XOR is commutative)")
        // r1 vs r3 should differ
        XCTAssertNotEqual(r1.computeCRC(), r3.computeCRC())
    }

    // MARK: - Deserialization of known valid buffer

    func testDeserializationOfDocumentedStaticCommand() {
        // Manually construct the exact documented 90-byte static-color buffer
        // for apply_static(dev, 0x30, 0x00, 0x70)
        var bytes = [UInt8](repeating: 0, count: 90)
        bytes[0] = 0x00  // status
        bytes[1] = 0x1F  // transaction_id
        // bytes[2..3] = 0x0000 remaining_packets
        // bytes[4] = 0x00 protocol_type
        bytes[5] = 0x09  // data_size
        bytes[6] = 0x0F  // command_class
        bytes[7] = 0x02  // command_id
        bytes[8] = 0x01  // args[0]
        bytes[9] = 0x00  // args[1]
        bytes[10] = 0x01 // args[2]
        // bytes[11..12] = 0 (args[3..4])
        bytes[13] = 0x01 // args[5]
        bytes[14] = 0x30 // args[6] = R
        bytes[15] = 0x00 // args[7] = G
        bytes[16] = 0x70 // args[8] = B
        bytes[88] = 0x45 // CRC
        bytes[89] = 0x00 // reserved

        let report = RazerReport(from: bytes)
        XCTAssertNotNil(report)
        guard let r = report else { return }

        XCTAssertEqual(r.transactionId, 0x1F)
        XCTAssertEqual(r.dataSize, 0x09)
        XCTAssertEqual(r.commandClass, 0x0F)
        XCTAssertEqual(r.commandId, 0x02)
        XCTAssertEqual(r.arguments[0], 0x01)
        XCTAssertEqual(r.arguments[2], 0x01)
        XCTAssertEqual(r.arguments[5], 0x01)
        XCTAssertEqual(r.arguments[6], 0x30)
        XCTAssertEqual(r.arguments[7], 0x00)
        XCTAssertEqual(r.arguments[8], 0x70)
        XCTAssertEqual(r.crc, 0x45)

        // Verify the deserialized report computes the same CRC
        XCTAssertEqual(r.computeCRC(), 0x45)
    }

    // MARK: - Full buffer comparison: Swift output must exactly match C output

    /// Build exact documented 90-byte buffers for each command,
    /// then compare byte-for-byte with the Swift serialized() output.
    func testStaticColorFullBufferMatchesDocumentedProtocol() {
        // Static #300070 uses this exact buffer
        var expected = [UInt8](repeating: 0, count: 90)
        expected[0] = 0x00; expected[1] = 0x1F
        expected[5] = 0x09; expected[6] = 0x0F; expected[7] = 0x02
        expected[8] = 0x01; expected[10] = 0x01; expected[13] = 0x01
        expected[14] = 0x30; expected[16] = 0x70
        expected[88] = 0x45

        let actual = RazerCommand.staticColor(r: 0x30, g: 0x00, b: 0x70).serialized()

        XCTAssertEqual(actual.count, expected.count)
        for i in 0..<90 {
            XCTAssertEqual(actual[i], expected[i], "Mismatch at byte \(i): got 0x\(String(actual[i], radix: 16)) expected 0x\(String(expected[i], radix: 16))")
        }
    }

    func testBrightnessFullBufferMatchesDocumentedProtocol() {
        // Brightness 51 uses this exact buffer
        var expected = [UInt8](repeating: 0, count: 90)
        expected[0] = 0x00; expected[1] = 0x1F
        expected[5] = 0x03; expected[6] = 0x0F; expected[7] = 0x04
        expected[8] = 0x01; expected[10] = 51
        expected[88] = 0x3A

        let actual = RazerCommand.brightness(51).serialized()

        XCTAssertEqual(actual.count, expected.count)
        for i in 0..<90 {
            XCTAssertEqual(actual[i], expected[i], "Mismatch at byte \(i): got 0x\(String(actual[i], radix: 16)) expected 0x\(String(expected[i], radix: 16))")
        }
    }

    func testOffFullBufferMatchesDocumentedProtocol() {
        // Off/no-effect uses this exact buffer
        var expected = [UInt8](repeating: 0, count: 90)
        expected[0] = 0x00; expected[1] = 0x1F
        expected[5] = 0x06; expected[6] = 0x0F; expected[7] = 0x02
        expected[8] = 0x01
        expected[88] = 0x0A

        let actual = RazerCommand.off().serialized()

        XCTAssertEqual(actual.count, expected.count)
        for i in 0..<90 {
            XCTAssertEqual(actual[i], expected[i], "Mismatch at byte \(i): got 0x\(String(actual[i], radix: 16)) expected 0x\(String(expected[i], radix: 16))")
        }
    }
}
