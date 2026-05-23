import Foundation
import IOKit.hid
import RazerProtocol

public enum RazerUSBError: Error, Sendable {
    case deviceNotFound
    case openFailed(Int32)
    case transferFailed(Int32)
    case responseMismatch
    case badResponseStatus(UInt8)
}

public final class RazerUSBDevice: @unchecked Sendable {
    private var closed = false
    private let hidDevice: IOHIDDevice
    private let manager: IOHIDManager

    private init(hidDevice: IOHIDDevice, manager: IOHIDManager) {
        self.hidDevice = hidDevice
        self.manager = manager
    }

    private static func openManager(vendorId: UInt16, productId: UInt16) -> (IOHIDManager, [IOHIDDevice])? {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: NSDictionary = [
            kIOHIDVendorIDKey: Int(vendorId),
            kIOHIDProductIDKey: Int(productId),
        ]
        IOHIDManagerSetDeviceMatching(manager, matching)
        let openResult = IOHIDManagerOpen(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        guard openResult == kIOReturnSuccess else { return nil }

        guard let deviceSet = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>,
              !deviceSet.isEmpty else {
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
            return nil
        }
        return (manager, Array(deviceSet))
    }

    public static func find(vendorId: UInt16, productId: UInt16) -> RazerUSBDevice? {
        guard let (manager, devices) = openManager(vendorId: vendorId, productId: productId),
              let device = devices.first else {
            return nil
        }
        return RazerUSBDevice(hidDevice: device, manager: manager)
    }

    public static func isPresent(vendorId: UInt16, productId: UInt16) -> Bool {
        guard let (manager, _) = openManager(vendorId: vendorId, productId: productId) else {
            return false
        }
        IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
        return true
    }

    public func sendReport(_ report: RazerReport) throws -> RazerReport {
        var sendBytes = report.serialized()

        let sendResult = sendBytes.withUnsafeMutableBufferPointer { buf -> IOReturn in
            IOHIDDeviceSetReport(hidDevice, kIOHIDReportTypeFeature, 0, buf.baseAddress!, buf.count)
        }
        guard sendResult == kIOReturnSuccess else {
            throw RazerUSBError.transferFailed(Int32(sendResult))
        }

        usleep(31_000)

        var recvBytes = [UInt8](repeating: 0, count: RazerConstants.reportLength)
        var recvLength = CFIndex(recvBytes.count)
        let recvResult = recvBytes.withUnsafeMutableBufferPointer { buf -> IOReturn in
            IOHIDDeviceGetReport(hidDevice, kIOHIDReportTypeFeature, 0, buf.baseAddress!, &recvLength)
        }
        guard recvResult == kIOReturnSuccess else {
            throw RazerUSBError.transferFailed(Int32(recvResult))
        }

        guard let response = RazerReport(from: Array(recvBytes.prefix(recvLength))) else {
            throw RazerUSBError.transferFailed(-1)
        }

        if response.commandClass != report.commandClass || response.commandId != report.commandId {
            throw RazerUSBError.responseMismatch
        }

        if response.status != 0x02 && response.status != 0x01 {
            throw RazerUSBError.badResponseStatus(response.status)
        }

        return response
    }

    public func close() {
        guard !closed else { return }
        closed = true
        IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
    }

    deinit {
        if !closed {
            close()
        }
    }
}
