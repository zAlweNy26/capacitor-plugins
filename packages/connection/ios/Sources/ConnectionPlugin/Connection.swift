import CoreTelephony
import Darwin
import Foundation
import Network

@objc public class Connection: NSObject {
    static let connectionChangeEvent = "connectionChange"

    struct PathFacts: Equatable {
        let satisfied: Bool
        let interfaceType: NWInterface.InterfaceType?
        let isExpensive: Bool
        let isConstrained: Bool

        init(satisfied: Bool, interfaceType: NWInterface.InterfaceType?, isExpensive: Bool = false, isConstrained: Bool = false) {
            self.satisfied = satisfied
            self.interfaceType = interfaceType
            self.isExpensive = isExpensive
            self.isConstrained = isConstrained
        }

        init(path: NWPath) {
            self.satisfied = path.status == .satisfied
            self.interfaceType = Connection.activeInterfaceType(for: path)
            self.isExpensive = path.isExpensive
            self.isConstrained = path.isConstrained
        }
    }

    struct CarrierInfo: Equatable {
        let carrierName: String?
        let mobileCountryCode: String?
        let mobileNetworkCode: String?
        let isoCountryCode: String?

        init(carrierName: String?, mobileCountryCode: String?, mobileNetworkCode: String?, isoCountryCode: String?) {
            self.carrierName = Self.sanitized(carrierName)
            self.mobileCountryCode = Self.sanitized(mobileCountryCode)
            self.mobileNetworkCode = Self.sanitized(mobileNetworkCode)
            self.isoCountryCode = Self.sanitized(isoCountryCode)
        }

        var operatorCode: String? {
            guard let mobileCountryCode = mobileCountryCode, let mobileNetworkCode = mobileNetworkCode else { return nil }
            return mobileCountryCode + mobileNetworkCode
        }

        var hasData: Bool {
            return carrierName != nil || operatorCode != nil || isoCountryCode != nil
        }

        private static func sanitized(_ value: String?) -> String? {
            guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
            // iOS 16.4+ reports these placeholders for the deprecated CTCarrier
            // properties, so they must be treated as unavailable.
            if value == "--" || value == "65535" { return nil }
            return value
        }
    }

    struct InterfaceInfo: Equatable {
        let name: String
        var ipAddresses: [String]
        var mtu: Int?
        var rxBytes: UInt32
        var txBytes: UInt32

        init(name: String, ipAddresses: [String] = [], mtu: Int? = nil, rxBytes: UInt32 = 0, txBytes: UInt32 = 0) {
            self.name = name
            self.ipAddresses = ipAddresses
            self.mtu = mtu
            self.rxBytes = rxBytes
            self.txBytes = txBytes
        }
    }

    private let notify: ([String: Any]) -> Void
    private let telephonyInfo = CTTelephonyNetworkInfo()
    private let pathQueue = DispatchQueue(label: "com.danyalwe.capacitor.connection.path")
    private let lock = NSLock()

    private var monitor: NWPathMonitor?
    private var monitorGeneration: UInt64 = 0
    private var started = false
    private var cachedPathFacts: PathFacts?
    private var isObservingRadioChanges = false
    private var createdMonitorCount = 0

    // Internal for tests: proves getInfos() never creates a monitor.
    var monitorCreationCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return createdMonitorCount
    }

    // Internal for tests: the last path facts cached by the monitor.
    var lastKnownPathFacts: PathFacts? {
        lock.lock()
        defer { lock.unlock() }
        return cachedPathFacts
    }

    init(notify: @escaping ([String: Any]) -> Void = { _ in }) {
        self.notify = notify
        super.init()
        // Start the monitor eagerly so its path facts are cached for getInfos()
        // even when the app never calls start(). start() only enables events.
        _ = ensureMonitor()
    }

    deinit {
        monitor?.cancel()
        NotificationCenter.default.removeObserver(self)
    }

    @objc public func getInfos() -> [String: Any] {
        let path = currentPathFacts()
        let interfaces = interfaceInfos()
        let radioTechnologies = currentRadioTechnologies()
        let carriers = currentCarriers()

        let link = path.satisfied ? Self.linkData(for: path.interfaceType, interfaces: interfaces) : nil
        let traffic = Self.trafficData(from: interfaces)
        let network = Self.networkData(
            path: path,
            radioTechnology: Self.activeRadioTechnology(
                from: radioTechnologies,
                activeServiceIdentifier: telephonyInfo.dataServiceIdentifier
            ),
            carrier: Self.activeCarrier(
                from: carriers,
                radioTechnologies: radioTechnologies,
                activeServiceIdentifier: telephonyInfo.dataServiceIdentifier
            ),
            link: link,
            traffic: traffic
        )

        return [
            "sims": Self.simsData(carriers: carriers, radioTechnologies: radioTechnologies),
            "network": network
        ]
    }

    @objc public func getPermissions() -> [String: Any] {
        return [
            "connection": "granted"
        ]
    }

    @objc public func start() {
        lock.lock()
        started = true
        if !isObservingRadioChanges {
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(radioAccessTechnologyDidChange),
                name: .CTServiceRadioAccessTechnologyDidChange,
                object: nil
            )
            isObservingRadioChanges = true
        }
        let hasCachedPath = cachedPathFacts != nil
        lock.unlock()

        _ = ensureMonitor()

        // Only a cached path is known to be valid. Without one, the first path
        // update emits the initial reading (a fresh currentPath is not valid).
        if hasCachedPath {
            emitConnectionChange()
        }
    }

    @objc public func stop() {
        lock.lock()
        started = false
        if isObservingRadioChanges {
            NotificationCenter.default.removeObserver(self, name: .CTServiceRadioAccessTechnologyDidChange, object: nil)
            isObservingRadioChanges = false
        }
        let monitorToCancel = monitor
        monitor = nil
        monitorGeneration &+= 1
        // cachedPathFacts is intentionally kept so getInfos() keeps returning
        // the last known path after monitoring stops.
        lock.unlock()

        monitorToCancel?.cancel()
    }

    // MARK: - Monitoring

    private func currentPathFacts() -> PathFacts {
        lock.lock()
        let cachedPathFacts = cachedPathFacts
        let currentMonitor = monitor
        lock.unlock()

        if let cachedPathFacts = cachedPathFacts {
            return cachedPathFacts
        }
        // Before the first path update the eagerly started monitor's currentPath
        // is the only reading available; after stop() no monitor is created.
        if let path = currentMonitor?.currentPath {
            return PathFacts(path: path)
        }
        return PathFacts(satisfied: false, interfaceType: nil)
    }

    @discardableResult
    private func ensureMonitor() -> NWPathMonitor {
        lock.lock()
        defer { lock.unlock() }

        if let monitor = monitor {
            return monitor
        }

        let newMonitor = NWPathMonitor()
        monitorGeneration &+= 1
        let generation = monitorGeneration
        newMonitor.pathUpdateHandler = { [weak self] path in
            self?.handlePathUpdate(path, generation: generation)
        }
        monitor = newMonitor
        createdMonitorCount += 1
        newMonitor.start(queue: pathQueue)
        return newMonitor
    }

    private func handlePathUpdate(_ path: NWPath, generation: UInt64) {
        lock.lock()
        guard generation == monitorGeneration else {
            lock.unlock()
            return
        }
        cachedPathFacts = PathFacts(path: path)
        let shouldNotify = started
        lock.unlock()

        if shouldNotify {
            emitConnectionChange()
        }
    }

    @objc private func radioAccessTechnologyDidChange() {
        emitConnectionChange()
    }

    private func emitConnectionChange() {
        lock.lock()
        let shouldNotify = started
        lock.unlock()
        guard shouldNotify else { return }
        notify(getInfos())
    }

    // MARK: - CoreTelephony

    private func currentRadioTechnologies() -> [String: String] {
        return telephonyInfo.serviceCurrentRadioAccessTechnology ?? [:]
    }

    private func currentCarriers() -> [String: CarrierInfo] {
        guard let providers = telephonyInfo.serviceSubscriberCellularProviders else { return [:] }

        // CTCarrier is deprecated as of iOS 16 with no public replacement and
        // returns static placeholder values from iOS 16.4 on. The service
        // identifiers are still used so SIM slots are reported, but the
        // carrier properties are only read where they can return real data.
        if #available(iOS 16.4, *) {
            return providers.mapValues { _ in
                CarrierInfo(carrierName: nil, mobileCountryCode: nil, mobileNetworkCode: nil, isoCountryCode: nil)
            }
        }

        return providers.mapValues { carrier in
            CarrierInfo(
                carrierName: carrier.carrierName,
                mobileCountryCode: carrier.mobileCountryCode,
                mobileNetworkCode: carrier.mobileNetworkCode,
                isoCountryCode: carrier.isoCountryCode
            )
        }
    }

    static func activeRadioTechnology(from radioTechnologies: [String: String], activeServiceIdentifier: String?) -> String? {
        if let identifier = activeServiceIdentifier, let technology = radioTechnologies[identifier] {
            return technology
        }
        return radioTechnologies.keys.sorted().compactMap { radioTechnologies[$0] }.first
    }

    static func activeCarrier(from carriers: [String: CarrierInfo], radioTechnologies: [String: String], activeServiceIdentifier: String?) -> CarrierInfo? {
        if let identifier = activeServiceIdentifier, let carrier = carriers[identifier], carrier.hasData {
            return carrier
        }
        if let identifier = radioTechnologies.keys.sorted().first, let carrier = carriers[identifier], carrier.hasData {
            return carrier
        }
        return carriers.keys.sorted().compactMap { carriers[$0] }.first(where: { $0.hasData })
    }

    // MARK: - Pure helpers

    static func activeInterfaceType(for path: NWPath) -> NWInterface.InterfaceType? {
        guard path.status == .satisfied else { return nil }
        let preferredTypes: [NWInterface.InterfaceType] = [.wifi, .cellular, .wiredEthernet, .loopback]
        for type in preferredTypes where path.usesInterfaceType(type) {
            return type
        }
        // Virtual networks (VPN) and unknown transports map to "other".
        return .other
    }

    static func connectionType(for path: PathFacts) -> String {
        guard path.satisfied else { return "none" }
        switch path.interfaceType {
        case .some(.wifi):
            return "wifi"
        case .some(.cellular):
            return "cellular"
        case .some(.wiredEthernet):
            return "ethernet"
        default:
            return "other"
        }
    }

    static func cellularGeneration(forRadioTechnology radioTechnology: String?) -> String? {
        guard let radioTechnology = radioTechnology, !radioTechnology.isEmpty else { return nil }
        switch radioTechnology {
        case CTRadioAccessTechnologyGPRS, CTRadioAccessTechnologyEdge, CTRadioAccessTechnologyCDMA1x:
            return "2g"
        case CTRadioAccessTechnologyWCDMA, CTRadioAccessTechnologyHSDPA, CTRadioAccessTechnologyHSUPA,
             CTRadioAccessTechnologyCDMAEVDORev0, CTRadioAccessTechnologyCDMAEVDORevA,
             CTRadioAccessTechnologyCDMAEVDORevB, CTRadioAccessTechnologyeHRPD:
            return "3g"
        case CTRadioAccessTechnologyLTE:
            return "4g"
        case CTRadioAccessTechnologyNRNSA, CTRadioAccessTechnologyNR:
            return "5g"
        default:
            return "unknown"
        }
    }

    static func effectiveType(forGeneration generation: String) -> String? {
        switch generation {
        case "2g":
            return "2g"
        case "3g":
            return "3g"
        case "4g", "5g":
            return "4g"
        default:
            return nil
        }
    }

    static func simData(carrier: CarrierInfo?, slotIndex: Int, radioTechnology: String?) -> [String: Any] {
        let hasRadioTechnology = radioTechnology?.isEmpty == false
        var sim: [String: Any] = [
            "state": hasRadioTechnology || carrier?.hasData == true ? "READY" : "UNKNOWN",
            "slotIndex": slotIndex
        ]
        if let carrier = carrier {
            if let carrierName = carrier.carrierName {
                sim["carrierName"] = carrierName
            }
            if let operatorCode = carrier.operatorCode {
                sim["operatorCode"] = operatorCode
            }
            if let countryIso = carrier.isoCountryCode {
                sim["countryIso"] = countryIso
            }
        }
        return sim
    }

    static func simsData(carriers: [String: CarrierInfo], radioTechnologies: [String: String]) -> [[String: Any]] {
        let identifiers = Set(carriers.keys).union(radioTechnologies.keys).sorted()
        return identifiers.enumerated().map { index, identifier in
            simData(carrier: carriers[identifier], slotIndex: index, radioTechnology: radioTechnologies[identifier])
        }
    }

    static func networkData(path: PathFacts, radioTechnology: String?, carrier: CarrierInfo?, link: [String: Any]?, traffic: [String: Any]?) -> [String: Any] {
        var network: [String: Any] = [
            "online": path.satisfied,
            "type": connectionType(for: path),
            "validated": path.satisfied,
            "metered": path.isExpensive,
            "saveData": path.isConstrained
        ]

        if let generation = cellularGeneration(forRadioTechnology: radioTechnology) {
            if let effectiveType = effectiveType(forGeneration: generation) {
                network["effectiveType"] = effectiveType
            }
            var cellular: [String: Any] = ["generation": generation]
            if let carrier = carrier {
                if let carrierName = carrier.carrierName {
                    cellular["operatorName"] = carrierName
                }
                if let operatorCode = carrier.operatorCode {
                    cellular["operatorCode"] = operatorCode
                }
                if let countryIso = carrier.isoCountryCode {
                    cellular["countryIso"] = countryIso
                }
            }
            network["cellular"] = cellular
        }

        if let link = link {
            network["link"] = link
        }
        if let traffic = traffic {
            network["traffic"] = traffic
        }
        return network
    }

    static func linkData(for interfaceType: NWInterface.InterfaceType?, interfaces: [InterfaceInfo]) -> [String: Any]? {
        guard let interface = activeInterface(for: interfaceType, interfaces: interfaces) else { return nil }
        var link: [String: Any] = ["interfaceName": interface.name]
        if !interface.ipAddresses.isEmpty {
            link["ipAddresses"] = interface.ipAddresses
        }
        if let mtu = interface.mtu, mtu > 0 {
            link["mtu"] = mtu
        }
        return link
    }

    static func activeInterface(for interfaceType: NWInterface.InterfaceType?, interfaces: [InterfaceInfo]) -> InterfaceInfo? {
        let candidates = interfaceCandidates(for: interfaceType, interfaces: interfaces)
        return candidates.first(where: { !$0.ipAddresses.isEmpty }) ?? candidates.first
    }

    static func interfaceCandidates(for interfaceType: NWInterface.InterfaceType?, interfaces: [InterfaceInfo]) -> [InterfaceInfo] {
        let sorted = interfaces.sorted { $0.name < $1.name }
        let nonLoopback = sorted.filter { !$0.name.hasPrefix("lo") }
        switch interfaceType {
        case .some(.cellular):
            return sorted.filter { $0.name.hasPrefix("pdp_ip") }
        case .some(.wifi):
            return sorted.filter { $0.name == "en0" } + sorted.filter { $0.name.hasPrefix("en") && $0.name != "en0" }
        case .some(.wiredEthernet):
            return sorted.filter { $0.name.hasPrefix("en") && $0.name != "en0" } + sorted.filter { $0.name == "en0" }
        case .some(.other):
            let tunnels = sorted.filter { isTunnel($0.name) }
            return tunnels.isEmpty ? nonLoopback : tunnels
        default:
            return nonLoopback
        }
    }

    static func trafficData(from interfaces: [InterfaceInfo]) -> [String: Any]? {
        guard !interfaces.isEmpty else { return nil }

        var rxBytes: UInt64 = 0
        var txBytes: UInt64 = 0
        var mobileRxBytes: UInt64 = 0
        var mobileTxBytes: UInt64 = 0

        for interface in interfaces where !interface.name.hasPrefix("lo") {
            // if_data counters are 32-bit; widen them before summing so the
            // totals never truncate to 32 bits.
            rxBytes += UInt64(interface.rxBytes)
            txBytes += UInt64(interface.txBytes)
            if interface.name.hasPrefix("pdp_ip") {
                mobileRxBytes += UInt64(interface.rxBytes)
                mobileTxBytes += UInt64(interface.txBytes)
            }
        }

        return [
            "rxBytes": rxBytes,
            "txBytes": txBytes,
            "mobileRxBytes": mobileRxBytes,
            "mobileTxBytes": mobileTxBytes
        ]
    }

    private static func isTunnel(_ name: String) -> Bool {
        return name.hasPrefix("utun") || name.hasPrefix("ipsec") || name.hasPrefix("ppp") || name.hasPrefix("tap") || name.hasPrefix("tun")
    }

    // MARK: - getifaddrs

    private func interfaceInfos() -> [InterfaceInfo] {
        var interfaceList: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&interfaceList) == 0, let firstInterface = interfaceList else {
            return []
        }
        defer { freeifaddrs(interfaceList) }

        var interfaces: [String: InterfaceInfo] = [:]
        var cursor: UnsafeMutablePointer<ifaddrs>? = firstInterface

        while let interface = cursor {
            let entry = interface.pointee
            cursor = entry.ifa_next

            guard let address = entry.ifa_addr else { continue }
            let name = String(cString: entry.ifa_name)
            var info = interfaces[name] ?? InterfaceInfo(name: name)
            let family = address.pointee.sa_family

            if family == UInt8(AF_LINK) {
                if let data = entry.ifa_data?.assumingMemoryBound(to: if_data.self) {
                    info.mtu = Int(data.pointee.ifi_mtu)
                    info.rxBytes = data.pointee.ifi_ibytes
                    info.txBytes = data.pointee.ifi_obytes
                }
            } else if family == UInt8(AF_INET) || family == UInt8(AF_INET6) {
                if let host = Self.hostName(for: address), !info.ipAddresses.contains(host) {
                    info.ipAddresses.append(host)
                }
            }

            interfaces[name] = info
        }

        return interfaces.values.sorted { $0.name < $1.name }
    }

    private static func hostName(for address: UnsafeMutablePointer<sockaddr>) -> String? {
        var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
        let result = getnameinfo(
            address,
            socklen_t(address.pointee.sa_len),
            &host,
            socklen_t(host.count),
            nil,
            0,
            NI_NUMERICHOST
        )
        guard result == 0 else { return nil }
        return String(cString: host)
    }
}
