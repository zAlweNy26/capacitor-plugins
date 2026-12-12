import CoreTelephony
import Network
import XCTest
@testable import ConnectionPlugin

final class ConnectionTests: XCTestCase {
    private var implementations: [Connection] = []

    override func tearDown() {
        implementations.forEach { $0.stop() }
        implementations.removeAll()
        super.tearDown()
    }

    private func makeConnection(notify: @escaping ([String: Any]) -> Void = { _ in }) -> Connection {
        let implementation = Connection(notify: notify)
        implementations.append(implementation)
        return implementation
    }

    private func makeCarrier(
        name: String? = "Example",
        mcc: String? = "310",
        mnc: String? = "260",
        iso: String? = "US"
    ) -> Connection.CarrierInfo {
        return Connection.CarrierInfo(
            carrierName: name,
            mobileCountryCode: mcc,
            mobileNetworkCode: mnc,
            isoCountryCode: iso
        )
    }

    func testGetPermissionsIsAlwaysGranted() {
        let implementation = makeConnection()

        XCTAssertEqual(implementation.getPermissions()["connection"] as? String, "granted")
    }

    func testGetInfosIncludesSimsAndNetwork() {
        let implementation = makeConnection()
        let infos = implementation.getInfos()

        XCTAssertNotNil(infos["sims"] as? [[String: Any]])

        let network = infos["network"] as? [String: Any]
        XCTAssertNotNil(network?["online"] as? Bool)
        XCTAssertNotNil(network?["type"] as? String)
        XCTAssertNotNil(network?["validated"] as? Bool)
    }

    func testStartEmitsInitialFullReading() {
        let firstEvent = expectation(description: "initial connectionChange")
        let lock = NSLock()
        var readings: [[String: Any]] = []
        var didFulfill = false
        let implementation = makeConnection { data in
            lock.lock()
            readings.append(data)
            let shouldFulfill = !didFulfill
            didFulfill = true
            lock.unlock()
            if shouldFulfill {
                firstEvent.fulfill()
            }
        }

        implementation.start()
        wait(for: [firstEvent], timeout: 5)

        lock.lock()
        let firstReading = readings.first
        lock.unlock()

        XCTAssertNotNil(firstReading)
        XCTAssertNotNil(firstReading?["sims"] as? [[String: Any]])
        XCTAssertNotNil(firstReading?["network"] as? [String: Any])
    }

    func testGetInfosAfterStopReturnsLastKnownPath() {
        let firstEvent = expectation(description: "initial connectionChange")
        let lock = NSLock()
        var didFulfill = false
        let implementation = makeConnection { _ in
            lock.lock()
            let shouldFulfill = !didFulfill
            didFulfill = true
            lock.unlock()
            if shouldFulfill {
                firstEvent.fulfill()
            }
        }

        implementation.start()
        wait(for: [firstEvent], timeout: 5)

        implementation.stop()
        let monitorCountAfterStop = implementation.monitorCreationCount
        let lastKnownPath = implementation.lastKnownPathFacts
        XCTAssertNotNil(lastKnownPath)

        let network = implementation.getInfos()["network"] as? [String: Any]

        XCTAssertEqual(network?["online"] as? Bool, lastKnownPath?.satisfied)
        XCTAssertEqual(network?["type"] as? String, lastKnownPath.map { Connection.connectionType(for: $0) })
        XCTAssertEqual(implementation.monitorCreationCount, monitorCountAfterStop)
    }

    func testRestartEmitsCachedReadingWithoutOfflineFlap() {
        let firstEvent = expectation(description: "initial connectionChange")
        let lock = NSLock()
        var readings: [[String: Any]] = []
        var didFulfill = false
        let implementation = makeConnection { data in
            lock.lock()
            readings.append(data)
            let shouldFulfill = !didFulfill
            didFulfill = true
            lock.unlock()
            if shouldFulfill {
                firstEvent.fulfill()
            }
        }

        implementation.start()
        wait(for: [firstEvent], timeout: 5)

        implementation.stop()
        let cachedPath = implementation.lastKnownPathFacts
        XCTAssertNotNil(cachedPath)

        lock.lock()
        readings.removeAll()
        lock.unlock()

        implementation.start()

        lock.lock()
        let restartedNetwork = readings.first?["network"] as? [String: Any]
        lock.unlock()

        XCTAssertNotNil(restartedNetwork)
        XCTAssertEqual(restartedNetwork?["online"] as? Bool, cachedPath?.satisfied)
        XCTAssertEqual(restartedNetwork?["type"] as? String, cachedPath.map { Connection.connectionType(for: $0) })
    }

    func testConnectionTypeMapping() {
        XCTAssertEqual(Connection.connectionType(for: Connection.PathFacts(satisfied: true, interfaceType: .wifi)), "wifi")
        XCTAssertEqual(Connection.connectionType(for: Connection.PathFacts(satisfied: true, interfaceType: .cellular)), "cellular")
        XCTAssertEqual(Connection.connectionType(for: Connection.PathFacts(satisfied: true, interfaceType: .wiredEthernet)), "ethernet")
        XCTAssertEqual(Connection.connectionType(for: Connection.PathFacts(satisfied: true, interfaceType: .loopback)), "other")
        XCTAssertEqual(Connection.connectionType(for: Connection.PathFacts(satisfied: true, interfaceType: .other)), "other")
        XCTAssertEqual(Connection.connectionType(for: Connection.PathFacts(satisfied: true, interfaceType: nil)), "other")
        XCTAssertEqual(Connection.connectionType(for: Connection.PathFacts(satisfied: false, interfaceType: .wifi)), "none")
        XCTAssertEqual(Connection.connectionType(for: Connection.PathFacts(satisfied: false, interfaceType: nil)), "none")
    }

    func testCellularGenerationMapping() {
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyGPRS), "2g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyEdge), "2g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyCDMA1x), "2g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyWCDMA), "3g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyHSDPA), "3g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyHSUPA), "3g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyCDMAEVDORev0), "3g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyCDMAEVDORevA), "3g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyCDMAEVDORevB), "3g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyeHRPD), "3g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyLTE), "4g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyNRNSA), "5g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: CTRadioAccessTechnologyNR), "5g")
        XCTAssertEqual(Connection.cellularGeneration(forRadioTechnology: "CTRadioAccessTechnologyUnknown"), "unknown")
        XCTAssertNil(Connection.cellularGeneration(forRadioTechnology: nil))
        XCTAssertNil(Connection.cellularGeneration(forRadioTechnology: ""))
    }

    func testEffectiveTypeMapping() {
        XCTAssertEqual(Connection.effectiveType(forGeneration: "2g"), "2g")
        XCTAssertEqual(Connection.effectiveType(forGeneration: "3g"), "3g")
        XCTAssertEqual(Connection.effectiveType(forGeneration: "4g"), "4g")
        XCTAssertEqual(Connection.effectiveType(forGeneration: "5g"), "4g")
        XCTAssertNil(Connection.effectiveType(forGeneration: "unknown"))
    }

    func testCarrierInfoSanitizesDeprecatedPlaceholders() {
        let carrier = makeCarrier(name: "--", mcc: "65535", mnc: "65535", iso: "--")

        XCTAssertNil(carrier.carrierName)
        XCTAssertNil(carrier.mobileCountryCode)
        XCTAssertNil(carrier.mobileNetworkCode)
        XCTAssertNil(carrier.operatorCode)
        XCTAssertNil(carrier.isoCountryCode)
        XCTAssertFalse(carrier.hasData)
    }

    func testCarrierInfoRequiresBothCodesForOperatorCode() {
        XCTAssertEqual(makeCarrier().operatorCode, "310260")
        XCTAssertNil(makeCarrier(mnc: nil).operatorCode)
        XCTAssertNil(makeCarrier(mcc: nil).operatorCode)
        XCTAssertFalse(makeCarrier(name: nil, mcc: nil, mnc: nil, iso: nil).hasData)
    }

    func testActiveRadioTechnologySelection() {
        let radioTechnologies = [
            "0000000100000001": CTRadioAccessTechnologyLTE,
            "0000000100000002": CTRadioAccessTechnologyNR
        ]

        XCTAssertEqual(
            Connection.activeRadioTechnology(from: radioTechnologies, activeServiceIdentifier: "0000000100000002"),
            CTRadioAccessTechnologyNR
        )
        XCTAssertEqual(
            Connection.activeRadioTechnology(from: radioTechnologies, activeServiceIdentifier: "missing"),
            CTRadioAccessTechnologyLTE
        )
        XCTAssertEqual(
            Connection.activeRadioTechnology(from: radioTechnologies, activeServiceIdentifier: nil),
            CTRadioAccessTechnologyLTE
        )
        XCTAssertNil(Connection.activeRadioTechnology(from: [:], activeServiceIdentifier: nil))
    }

    func testActiveCarrierSelection() {
        let alpha = makeCarrier(name: "Alpha")
        let beta = makeCarrier(name: "Beta")
        let noData = Connection.CarrierInfo(carrierName: nil, mobileCountryCode: nil, mobileNetworkCode: nil, isoCountryCode: nil)
        let carriers = [
            "0000000100000001": alpha,
            "0000000100000002": beta,
            "0000000100000003": noData
        ]

        XCTAssertEqual(
            Connection.activeCarrier(
                from: carriers,
                radioTechnologies: ["0000000100000002": CTRadioAccessTechnologyLTE],
                activeServiceIdentifier: "0000000100000002"
            ),
            beta
        )
        XCTAssertEqual(
            Connection.activeCarrier(
                from: carriers,
                radioTechnologies: ["0000000100000001": CTRadioAccessTechnologyLTE],
                activeServiceIdentifier: "0000000100000003"
            ),
            alpha
        )
        XCTAssertEqual(
            Connection.activeCarrier(from: carriers, radioTechnologies: [:], activeServiceIdentifier: nil),
            alpha
        )
        XCTAssertNil(Connection.activeCarrier(from: [:], radioTechnologies: [:], activeServiceIdentifier: nil))
    }

    func testSimDataUsesCarrierAndRadioState() {
        let sim = Connection.simData(carrier: makeCarrier(), slotIndex: 1, radioTechnology: CTRadioAccessTechnologyLTE)

        XCTAssertEqual(sim["state"] as? String, "READY")
        XCTAssertEqual(sim["slotIndex"] as? Int, 1)
        XCTAssertEqual(sim["carrierName"] as? String, "Example")
        XCTAssertEqual(sim["operatorCode"] as? String, "310260")
        XCTAssertEqual(sim["countryIso"] as? String, "US")
        XCTAssertNil(sim["roaming"])
        XCTAssertNil(sim["signalLevel"])
    }

    func testSimDataFallsBackToUnknown() {
        let sim = Connection.simData(carrier: nil, slotIndex: 0, radioTechnology: nil)

        XCTAssertEqual(sim["state"] as? String, "UNKNOWN")
        XCTAssertEqual(sim["slotIndex"] as? Int, 0)
        XCTAssertNil(sim["carrierName"])
    }

    func testSimDataIsReadyWithRadioTechnologyOnly() {
        let sim = Connection.simData(carrier: nil, slotIndex: 2, radioTechnology: CTRadioAccessTechnologyNR)

        XCTAssertEqual(sim["state"] as? String, "READY")
        XCTAssertEqual(sim["slotIndex"] as? Int, 2)
        XCTAssertNil(sim["carrierName"])
    }

    func testSimsAreSortedByServiceIdentifier() {
        let carriers = [
            "0000000100000002": makeCarrier(name: "Beta"),
            "0000000100000001": makeCarrier(name: "Alpha")
        ]
        let radioTechnologies = ["0000000100000003": CTRadioAccessTechnologyLTE]

        let sims = Connection.simsData(carriers: carriers, radioTechnologies: radioTechnologies)

        XCTAssertEqual(sims.count, 3)
        XCTAssertEqual(sims[0]["carrierName"] as? String, "Alpha")
        XCTAssertEqual(sims[0]["slotIndex"] as? Int, 0)
        XCTAssertEqual(sims[1]["carrierName"] as? String, "Beta")
        XCTAssertEqual(sims[1]["slotIndex"] as? Int, 1)
        XCTAssertEqual(sims[2]["state"] as? String, "READY")
        XCTAssertEqual(sims[2]["slotIndex"] as? Int, 2)
    }

    func testNetworkDataIncludesOnlySupportedFields() {
        let path = Connection.PathFacts(satisfied: true, interfaceType: .cellular, isExpensive: true, isConstrained: true)
        let interfaces = [
            Connection.InterfaceInfo(
                name: "pdp_ip0",
                ipAddresses: ["10.0.0.2", "2001:db8::1"],
                mtu: 1500,
                rxBytes: 100,
                txBytes: 200
            )
        ]
        let link = Connection.linkData(for: .cellular, interfaces: interfaces)
        let traffic = Connection.trafficData(from: interfaces)

        let network = Connection.networkData(
            path: path,
            radioTechnology: CTRadioAccessTechnologyLTE,
            carrier: makeCarrier(),
            link: link,
            traffic: traffic
        )

        XCTAssertEqual(network["online"] as? Bool, true)
        XCTAssertEqual(network["type"] as? String, "cellular")
        XCTAssertEqual(network["validated"] as? Bool, true)
        XCTAssertEqual(network["metered"] as? Bool, true)
        XCTAssertEqual(network["saveData"] as? Bool, true)
        XCTAssertEqual(network["effectiveType"] as? String, "4g")

        let cellular = network["cellular"] as? [String: Any]
        XCTAssertEqual(cellular?["generation"] as? String, "4g")
        XCTAssertEqual(cellular?["operatorName"] as? String, "Example")
        XCTAssertEqual(cellular?["operatorCode"] as? String, "310260")
        XCTAssertEqual(cellular?["countryIso"] as? String, "US")
        XCTAssertNil(cellular?["signalLevel"])
        XCTAssertNil(cellular?["signalDbm"])

        let linkData = network["link"] as? [String: Any]
        XCTAssertEqual(linkData?["interfaceName"] as? String, "pdp_ip0")
        XCTAssertEqual(linkData?["ipAddresses"] as? [String], ["10.0.0.2", "2001:db8::1"])
        XCTAssertEqual(linkData?["mtu"] as? Int, 1500)
        XCTAssertNil(linkData?["dnsServers"])
        XCTAssertNil(linkData?["domains"])
        XCTAssertNil(linkData?["proxy"])

        let trafficData = network["traffic"] as? [String: Any]
        XCTAssertEqual(trafficData?["rxBytes"] as? UInt64, 100)
        XCTAssertEqual(trafficData?["txBytes"] as? UInt64, 200)
        XCTAssertEqual(trafficData?["mobileRxBytes"] as? UInt64, 100)
        XCTAssertEqual(trafficData?["mobileTxBytes"] as? UInt64, 200)

        let unavailableFields = [
            "downlink",
            "downlinkMax",
            "upstream",
            "rtt",
            "roaming",
            "airplaneMode",
            "captivePortal",
            "wifi"
        ]
        for field in unavailableFields {
            XCTAssertNil(network[field], "\(field) should be omitted on iOS")
        }
    }

    func testNetworkDataWhenOffline() {
        let path = Connection.PathFacts(satisfied: false, interfaceType: .wifi)
        let network = Connection.networkData(path: path, radioTechnology: nil, carrier: nil, link: nil, traffic: nil)

        XCTAssertEqual(network["online"] as? Bool, false)
        XCTAssertEqual(network["type"] as? String, "none")
        XCTAssertEqual(network["validated"] as? Bool, false)
        XCTAssertNil(network["effectiveType"])
        XCTAssertNil(network["cellular"])
        XCTAssertNil(network["link"])
        XCTAssertNil(network["traffic"])
    }

    func testActiveInterfaceSelection() {
        let interfaces = [
            Connection.InterfaceInfo(name: "en0", ipAddresses: ["192.168.1.2"], mtu: 1500),
            Connection.InterfaceInfo(name: "en1", ipAddresses: ["10.0.0.3"], mtu: 1500),
            Connection.InterfaceInfo(name: "pdp_ip0", ipAddresses: ["10.1.1.1"], mtu: 1400),
            Connection.InterfaceInfo(name: "lo0", ipAddresses: ["127.0.0.1"], mtu: 16384),
            Connection.InterfaceInfo(name: "utun0", ipAddresses: ["172.16.0.1"], mtu: 1380)
        ]

        XCTAssertEqual(Connection.activeInterface(for: .wifi, interfaces: interfaces)?.name, "en0")
        XCTAssertEqual(Connection.activeInterface(for: .cellular, interfaces: interfaces)?.name, "pdp_ip0")
        XCTAssertEqual(Connection.activeInterface(for: .wiredEthernet, interfaces: interfaces)?.name, "en1")
        XCTAssertEqual(Connection.activeInterface(for: .other, interfaces: interfaces)?.name, "utun0")
        XCTAssertEqual(Connection.activeInterface(for: nil, interfaces: interfaces)?.name, "en0")
        XCTAssertNil(Connection.activeInterface(for: .cellular, interfaces: []))
    }

    func testTrafficDataWidensCountersAndSplitsMobileTraffic() {
        let interfaces = [
            Connection.InterfaceInfo(name: "en0", rxBytes: UInt32.max, txBytes: 1000),
            Connection.InterfaceInfo(name: "pdp_ip0", rxBytes: 100, txBytes: UInt32.max),
            Connection.InterfaceInfo(name: "lo0", rxBytes: 50, txBytes: 50)
        ]

        let traffic = Connection.trafficData(from: interfaces)

        XCTAssertEqual(traffic?["rxBytes"] as? UInt64, UInt64(UInt32.max) + 100)
        XCTAssertEqual(traffic?["txBytes"] as? UInt64, UInt64(UInt32.max) + 1000)
        XCTAssertEqual(traffic?["mobileRxBytes"] as? UInt64, 100)
        XCTAssertEqual(traffic?["mobileTxBytes"] as? UInt64, UInt64(UInt32.max))
        XCTAssertNil(Connection.trafficData(from: []))
    }
}
