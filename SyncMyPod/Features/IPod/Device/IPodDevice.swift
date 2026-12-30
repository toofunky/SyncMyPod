import Foundation

nonisolated struct IPodDevice: Identifiable, Equatable, Sendable {
    let id: String                 // FirewireGuid if present, else the volume path
    let volumeURL: URL
    let volumeName: String
    let capacityBytes: Int64?
    let availableBytes: Int64?
    let sysInfo: IPodSysInfo
    let usbIdentity: IPodUSBIdentity?
    /// The SQL the nano 6G/7G asks for after its library tables are written, from SysInfoExtended.
    var libraryCommands: NanoPostProcessCommands?

    // SysInfo is the authoritative source when iTunes has populated it, but it can be an
    // empty placeholder file (e.g. on a device iTunes never fully synced); the USB
    // descriptor read from IOKit is always available as a fallback.
    var modelNumber: String? {
        sysInfo.modelNumber ?? serialNumber.flatMap(IPodModelCatalog.modelNumber(forSerialNumber:))
    }
    var firmwareVersion: String? { sysInfo.firmwareVersion }
    var boardHardwareName: String? { sysInfo.boardHardwareName }
    var firewireGUID: String? { sysInfo.firewireGUID ?? usbIdentity?.serialNumber }
    var serialNumber: String? { sysInfo.serialNumber ?? usbIdentity?.serialNumber }
    var generation: IPodGeneration? {
        if let generation = modelNumber.flatMap(IPodModelCatalog.generation(forModelNumber:)) {
            return generation
        }
        if let generation = usbIdentity?.productID.flatMap(IPodModelCatalog.generation(forProductID:)) {
            return generation
        }
        guard usbIdentity?.productID == IPodModelCatalog.classicProductID else { return nil }
        return firmwareVersion.flatMap(IPodModelCatalog.classicGeneration(forFirmwareVersion:))
    }

    /// Falls back to the USB product ID, which settles the question even when the exact
    /// generation can't be pinned down (e.g. a 5G/5.5G with an empty SysInfo).
    var databaseSigning: IPodDatabaseSigning? {
        generation?.databaseSigning
            ?? usbIdentity?.productID.flatMap(IPodModelCatalog.databaseSigning(forProductID:))
    }

    /// `false` for the nano 6G/7G, which list lyrics in an SQLite table SyncMyPod doesn't write.
    var showsLyrics: Bool { databaseSigning != .hashAB }

    var supportsMusicVideos: Bool { databaseSigning == .unsigned || databaseSigning == .hash58 }

    var generationDescription: String? {
        generation?.displayName ?? usbIdentity?.productID.flatMap(IPodModelCatalog.familyName(forProductID:))
    }

    @concurrent
    static func scan(volumeAt url: URL) async -> IPodDevice? {
        IPodDevice(scanningVolumeAt: url)
    }

    init?(scanningVolumeAt url: URL) {
        let controlDir = url.appendingPathComponent("iPod_Control", isDirectory: true)
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: controlDir.path, isDirectory: &isDirectory),
              isDirectory.boolValue else { return nil }

        volumeURL = url
        let values = try? url.resourceValues(forKeys: [
            .volumeNameKey, .volumeTotalCapacityKey, .volumeAvailableCapacityKey
        ])
        volumeName = values?.volumeName ?? url.lastPathComponent
        capacityBytes = values?.volumeTotalCapacity.map(Int64.init)
        availableBytes = values?.volumeAvailableCapacity.map(Int64.init)
        usbIdentity = IPodUSBIdentity(volumeURL: url)
        (sysInfo, libraryCommands) = Self.loadSysInfo(controlDirectory: controlDir, usbIdentity: usbIdentity)
        id = sysInfo.firewireGUID ?? usbIdentity?.serialNumber ?? url.path
    }

    init(id: String, volumeURL: URL, volumeName: String, capacityBytes: Int64?,
         availableBytes: Int64?, sysInfo: IPodSysInfo, usbIdentity: IPodUSBIdentity?) {
        self.id = id
        self.volumeURL = volumeURL
        self.volumeName = volumeName
        self.capacityBytes = capacityBytes
        self.availableBytes = availableBytes
        self.sysInfo = sysInfo
        self.usbIdentity = usbIdentity
    }

    /// Reads SysInfoExtended over USB when the files on disk are missing fields, or when a hashAB model's
    /// disk copy lacks the library commands.
    private static func loadSysInfo(controlDirectory: URL,
                                    usbIdentity: IPodUSBIdentity?) -> (IPodSysInfo, NanoPostProcessCommands?) {
        var sysInfo = IPodSysInfo(loadingFrom: controlDirectory) ?? .empty
        let diskXML = try? String(contentsOf: controlDirectory.appending(path: "Device/SysInfoExtended"), encoding: .utf8)
        var commands = diskXML.flatMap(NanoPostProcessCommands.init(sysInfoExtended:))
        let needsCommands = commands == nil
            && usbIdentity?.productID.flatMap(IPodModelCatalog.databaseSigning(forProductID:)) == .hashAB
        if sysInfo.isMissingExtendedFields || needsCommands,
           let locationID = usbIdentity?.locationID,
           let xml = IPodUSBSysInfoReader.readSysInfoExtended(locationID: locationID) {
            sysInfo.mergeExtended(SysInfoExtendedParser.scalarValues(in: xml))
            commands = commands ?? NanoPostProcessCommands(sysInfoExtended: xml)
        }
        return (sysInfo, commands)
    }
}

#if DEBUG
nonisolated extension IPodDevice {
    static let preview = IPodDevice(
        id: "000A270015D4335D",
        volumeURL: URL(fileURLWithPath: "/Volumes/iPod"),
        volumeName: "Michael's iPod",
        capacityBytes: 125_503_913_984,
        availableBytes: 125_159_718_912,
        sysInfo: {
            var info = IPodSysInfo()
            info.modelNumber = "MA146"
            info.firmwareVersion = "1.2"
            info.boardHardwareName = "PP5021"
            return info
        }(),
        usbIdentity: IPodUSBIdentity(vendorString: "Apple", productString: "iPod",
                                      serialNumber: "000A270015D4335D", vendorID: 1452, productID: 4617)
    )

    static let previewNano = IPodDevice(
        id: "000A27001C8F2E11",
        volumeURL: URL(fileURLWithPath: "/Volumes/NANO"),
        volumeName: "Michael's nano",
        capacityBytes: 15_923_150_848,
        availableBytes: 4_102_553_600,
        sysInfo: IPodSysInfo(),
        usbIdentity: IPodUSBIdentity(vendorString: "Apple", productString: "iPod",
                                      serialNumber: "000A27001C8F2E11", vendorID: 1452,
                                      productID: IPodModelCatalog.nano7GProductID)
    )
}
#endif
