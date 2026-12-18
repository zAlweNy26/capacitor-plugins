package com.danyalwe.capacitor.connection

import android.annotation.SuppressLint
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.ConnectivityManager.NetworkCallback
import android.net.Network
import android.net.NetworkCapabilities
import android.net.TrafficStats
import android.net.wifi.ScanResult
import android.net.wifi.WifiConfiguration
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import android.telephony.SubscriptionInfo
import android.telephony.SubscriptionManager
import android.telephony.TelephonyManager
import android.util.Log
import com.getcapacitor.JSArray
import com.getcapacitor.JSObject

class Connection(
    private val plugin: ConnectionPlugin,
    private val context: Context
) : NetworkCallback() {
    private var connectivityManager: ConnectivityManager? = null
    private var started = false

    private val airplaneModeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            notifyConnectionChange()
        }
    }

    init {
        connectivityManager = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
    }

    fun start() {
        if (started) return
        started = true
        connectivityManager?.registerDefaultNetworkCallback(this)
        try {
            val filter = IntentFilter(Intent.ACTION_AIRPLANE_MODE_CHANGED)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                context.registerReceiver(airplaneModeReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                context.registerReceiver(airplaneModeReceiver, filter)
            }
        } catch (e: Exception) {
            Log.d("Start", "Unable to register airplane mode receiver", e)
        }
        Log.d("Start", "Connection Plugin")
    }

    fun stop() {
        if (!started) return
        started = false
        connectivityManager?.unregisterNetworkCallback(this)
        try {
            context.unregisterReceiver(airplaneModeReceiver)
        } catch (e: IllegalArgumentException) {
            Log.d("Stop", "Airplane mode receiver was not registered", e)
        }
        Log.d("Stop", "Connection Plugin")
    }

    fun getInfos(): JSObject {
        val obj = JSObject()
        obj.put("sims", getSimData())
        obj.put("network", getNetworkData())
        return obj
    }

    private fun getNetworkData(): JSObject {
        val network = connectivityManager?.activeNetwork
        val capabilities = network?.let { connectivityManager?.getNetworkCapabilities(it) }
        val validated = capabilities?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) == true

        val obj = JSObject()
        obj.put("online", validated)
        obj.put("type", getNetworkType(capabilities))
        obj.put("validated", validated)
        obj.put("metered", connectivityManager?.isActiveNetworkMetered == true)
        obj.put("saveData", connectivityManager?.restrictBackgroundStatus == ConnectivityManager.RESTRICT_BACKGROUND_STATUS_ENABLED)
        obj.put("airplaneMode", isAirplaneModeEnabled())

        if (capabilities != null) {
            obj.put("captivePortal", capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_CAPTIVE_PORTAL))

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                obj.put("roaming", !capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_ROAMING))
            }

            val downlink = capabilities.linkDownstreamBandwidthKbps
            if (downlink > 0) {
                obj.put("downlink", downlink / 1000.0)
            }
            val uplink = capabilities.linkUpstreamBandwidthKbps
            if (uplink > 0) {
                obj.put("upstream", uplink / 1000.0)
            }

            if (capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) {
                getWifiData()?.let { obj.put("wifi", it) }
            }
        }

        getCellularData()?.let { obj.put("cellular", it) }
        network?.let { getLinkData(it)?.let { link -> obj.put("link", link) } }
        getTrafficData()?.let { obj.put("traffic", it) }

        return obj
    }

    private fun getNetworkType(capabilities: NetworkCapabilities?): String {
        if (capabilities == null) return "none"
        return when {
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_VPN) -> "vpn"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> "wifi"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> "cellular"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> "ethernet"
            capabilities.hasTransport(NetworkCapabilities.TRANSPORT_BLUETOOTH) -> "bluetooth"
            else -> "other"
        }
    }

    private fun getSimData(): JSArray {
        val telephonyManager = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
        val sims = JSArray()
        if (telephonyManager == null) return sims

        val totSim = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            telephonyManager.activeModemCount
        } else {
            telephonyManager.phoneCount
        }
        val subscriptions = getSubscriptions()
        val signalLevel = getSignalLevel()
        val defaultSlot = getDefaultDataSlot(subscriptions)

        for (i in 0 until totSim) {
            val sim = JSObject()
            val state = if (totSim > 1) {
                telephonyManager.getSimState(i)
            } else {
                telephonyManager.simState
            }

            sim.put("state", simStateToString(state))
            sim.put("slotIndex", i)

            val info = subscriptions.firstOrNull { it.simSlotIndex == i }
            if (info != null) {
                putSubscriptionInfo(sim, info)
                if (i == defaultSlot && Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                    putTelephonyFallback(sim, telephonyManager)
                }
            } else if (i == 0) {
                putTelephonyInfo(sim, telephonyManager)
            }

            if (i == defaultSlot) {
                signalLevel?.let { sim.put("signalLevel", it) }
            }

            sims.put(sim)
        }

        return sims
    }

    // READ_PHONE_STATE is not requested by the plugin; the SecurityException is caught below.
    @SuppressLint("MissingPermission")
    private fun getSubscriptions(): List<SubscriptionInfo> {
        val subscriptionManager = context.getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE) as? SubscriptionManager
            ?: return emptyList()

        return try {
            subscriptionManager.activeSubscriptionInfoList ?: emptyList()
        } catch (e: SecurityException) {
            emptyList()
        }
    }

    private fun getDefaultDataSlot(subscriptions: List<SubscriptionInfo>): Int {
        val subscriptionId = SubscriptionManager.getDefaultDataSubscriptionId()
        return subscriptions.firstOrNull { it.subscriptionId == subscriptionId }?.simSlotIndex ?: 0
    }

    private fun putSubscriptionInfo(sim: JSObject, info: SubscriptionInfo) {
        info.carrierName?.toString()?.takeIf { it.isNotEmpty() }?.let { sim.put("carrierName", it) }
        info.countryIso?.takeIf { it.isNotEmpty() }?.let { sim.put("countryIso", it) }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val mcc = info.mccString
            val mnc = info.mncString
            if (!mcc.isNullOrEmpty() && !mnc.isNullOrEmpty()) {
                sim.put("operatorCode", mcc + mnc)
            }
            sim.put("roaming", info.dataRoaming == SubscriptionManager.DATA_ROAMING_ENABLE)
        }
    }

    private fun putTelephonyInfo(sim: JSObject, telephonyManager: TelephonyManager) {
        telephonyManager.simOperatorName?.takeIf { it.isNotEmpty() }?.let { sim.put("carrierName", it) }
        telephonyManager.simOperator?.takeIf { it.isNotEmpty() }?.let { sim.put("operatorCode", it) }
        telephonyManager.simCountryIso?.takeIf { it.isNotEmpty() }?.let { sim.put("countryIso", it) }
        sim.put("roaming", try {
            telephonyManager.isNetworkRoaming
        } catch (e: SecurityException) {
            false
        })
    }

    private fun putTelephonyFallback(sim: JSObject, telephonyManager: TelephonyManager) {
        if (!sim.has("operatorCode")) {
            telephonyManager.simOperator?.takeIf { it.isNotEmpty() }?.let { sim.put("operatorCode", it) }
        }
        if (!sim.has("roaming")) {
            sim.put("roaming", try {
                telephonyManager.isNetworkRoaming
            } catch (e: SecurityException) {
                false
            })
        }
    }

    private fun getSignalLevel(): Int? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return null

        val telephonyManager = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return null

        return try {
            telephonyManager.signalStrength?.level
        } catch (e: SecurityException) {
            null
        }
    }

    private fun getWifiData(): JSObject? {
        val wifiManager = context.applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            ?: return null

        return try {
            @Suppress("DEPRECATION")
            val info = wifiManager.connectionInfo ?: return null

            val obj = JSObject()

            val ssid = info.ssid
            if (!ssid.isNullOrEmpty() && ssid != WifiManager.UNKNOWN_SSID) {
                obj.put("ssid", ssid)
            }

            val bssid = info.bssid
            if (!bssid.isNullOrEmpty() && bssid != "02:00:00:00:00:00") {
                obj.put("bssid", bssid)
            }

            obj.put("rssi", info.rssi)
            @Suppress("DEPRECATION")
            val signalLevel = WifiManager.calculateSignalLevel(info.rssi, 4)
            obj.put("signalLevel", signalLevel)

            if (info.frequency > 0) {
                obj.put("frequency", info.frequency)
            }

            @Suppress("DEPRECATION")
            val linkSpeed = info.linkSpeed
            if (linkSpeed > 0) {
                obj.put("linkSpeed", linkSpeed)
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                obj.put(
                    "standard",
                    when (info.wifiStandard) {
                        ScanResult.WIFI_STANDARD_LEGACY -> "legacy"
                        ScanResult.WIFI_STANDARD_11N -> "wifi4"
                        ScanResult.WIFI_STANDARD_11AC -> "wifi5"
                        ScanResult.WIFI_STANDARD_11AX -> "wifi6"
                        ScanResult.WIFI_STANDARD_11AD -> "wifi60ghz"
                        ScanResult.WIFI_STANDARD_11BE -> "wifi7"
                        else -> "unknown"
                    }
                )
                obj.put(
                    "securityType",
                    when (info.currentSecurityType) {
                        WifiConfiguration.SECURITY_TYPE_OPEN -> "open"
                        WifiConfiguration.SECURITY_TYPE_WEP -> "wep"
                        WifiConfiguration.SECURITY_TYPE_PSK -> "psk"
                        WifiConfiguration.SECURITY_TYPE_EAP -> "eap"
                        WifiConfiguration.SECURITY_TYPE_SAE -> "sae"
                        WifiConfiguration.SECURITY_TYPE_OWE -> "owe"
                        WifiConfiguration.SECURITY_TYPE_WAPI_PSK -> "wapi_psk"
                        WifiConfiguration.SECURITY_TYPE_WAPI_CERT -> "wapi_cert"
                        WifiConfiguration.SECURITY_TYPE_EAP_WPA3_ENTERPRISE -> "eap_wpa3_enterprise"
                        WifiConfiguration.SECURITY_TYPE_EAP_WPA3_ENTERPRISE_192_BIT -> "eap_wpa3_enterprise_192"
                        else -> "other"
                    }
                )
                obj.put("hidden", info.hiddenSSID)
            }

            obj
        } catch (e: SecurityException) {
            null
        }
    }

    private fun getCellularData(): JSObject? {
        val telephonyManager = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return null

        val obj = JSObject()
        getSignalLevel()?.let { obj.put("signalLevel", it) }
        getSignalDbm()?.let { obj.put("signalDbm", it) }
        getCellularGeneration()?.let { obj.put("generation", it) }

        try {
            telephonyManager.networkOperatorName?.takeIf { it.isNotEmpty() }?.let { obj.put("operatorName", it) }
            telephonyManager.networkOperator?.takeIf { it.isNotEmpty() }?.let { obj.put("operatorCode", it) }
            telephonyManager.networkCountryIso?.takeIf { it.isNotEmpty() }?.let { obj.put("countryIso", it) }
        } catch (e: SecurityException) {
            // Serving operator information requires telephony permissions.
        }

        return if (obj.length() > 0) obj else null
    }

    private fun getSignalDbm(): Int? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null

        val telephonyManager = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return null

        return try {
            telephonyManager.signalStrength?.cellSignalStrengths?.firstOrNull()?.dbm
        } catch (e: SecurityException) {
            null
        }
    }

    // READ_PHONE_STATE is not requested by the plugin; the SecurityException is caught below.
    @SuppressLint("MissingPermission")
    private fun getCellularGeneration(): String? {
        val telephonyManager = context.getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
            ?: return null

        val networkType = try {
            telephonyManager.dataNetworkType
        } catch (e: SecurityException) {
            return null
        } catch (e: UnsupportedOperationException) {
            return null
        }

        return when (networkType) {
            TelephonyManager.NETWORK_TYPE_GPRS,
            TelephonyManager.NETWORK_TYPE_EDGE,
            TelephonyManager.NETWORK_TYPE_CDMA,
            TelephonyManager.NETWORK_TYPE_1xRTT,
            TelephonyManager.NETWORK_TYPE_IDEN -> "2g"
            TelephonyManager.NETWORK_TYPE_UMTS,
            TelephonyManager.NETWORK_TYPE_EVDO_0,
            TelephonyManager.NETWORK_TYPE_EVDO_A,
            TelephonyManager.NETWORK_TYPE_EVDO_B,
            TelephonyManager.NETWORK_TYPE_HSDPA,
            TelephonyManager.NETWORK_TYPE_HSUPA,
            TelephonyManager.NETWORK_TYPE_HSPA,
            TelephonyManager.NETWORK_TYPE_HSPAP,
            TelephonyManager.NETWORK_TYPE_EHRPD -> "3g"
            TelephonyManager.NETWORK_TYPE_LTE -> "4g"
            else -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && networkType == TelephonyManager.NETWORK_TYPE_NR) "5g" else "unknown"
        }
    }

    private fun getLinkData(network: Network): JSObject? {
        val linkProperties = try {
            connectivityManager?.getLinkProperties(network)
        } catch (e: Exception) {
            null
        } ?: return null

        val obj = JSObject()

        linkProperties.interfaceName?.takeIf { it.isNotEmpty() }?.let { obj.put("interfaceName", it) }

        val addresses = JSArray()
        linkProperties.linkAddresses.forEach { linkAddress ->
            addresses.put(linkAddress.address.hostAddress)
        }
        if (addresses.length() > 0) {
            obj.put("ipAddresses", addresses)
        }

        val dnsServers = JSArray()
        linkProperties.dnsServers.forEach { dnsServer ->
            dnsServers.put(dnsServer.hostAddress)
        }
        if (dnsServers.length() > 0) {
            obj.put("dnsServers", dnsServers)
        }

        linkProperties.domains?.takeIf { it.isNotEmpty() }?.let { domains ->
            val domainList = JSArray()
            domains.split(" ").filter { it.isNotEmpty() }.forEach { domainList.put(it) }
            obj.put("domains", domainList)
        }

        if (linkProperties.mtu > 0) {
            obj.put("mtu", linkProperties.mtu)
        }

        linkProperties.httpProxy?.let { proxy ->
            obj.put("proxy", "${proxy.host}:${proxy.port}")
        }

        return if (obj.length() > 0) obj else null
    }

    private fun getTrafficData(): JSObject? {
        val obj = JSObject()
        putTraffic(obj, "rxBytes", TrafficStats.getTotalRxBytes())
        putTraffic(obj, "txBytes", TrafficStats.getTotalTxBytes())
        putTraffic(obj, "mobileRxBytes", TrafficStats.getMobileRxBytes())
        putTraffic(obj, "mobileTxBytes", TrafficStats.getMobileTxBytes())
        return if (obj.length() > 0) obj else null
    }

    private fun putTraffic(obj: JSObject, key: String, value: Long) {
        if (value >= 0) {
            obj.put(key, value)
        }
    }

    private fun isAirplaneModeEnabled(): Boolean =
        Settings.Global.getInt(context.contentResolver, Settings.Global.AIRPLANE_MODE_ON, 0) == 1

    private fun simStateToString(state: Int): String = when (state) {
        TelephonyManager.SIM_STATE_ABSENT -> "ABSENT"
        TelephonyManager.SIM_STATE_PIN_REQUIRED -> "PIN_REQUIRED"
        TelephonyManager.SIM_STATE_PUK_REQUIRED -> "PUK_REQUIRED"
        TelephonyManager.SIM_STATE_NETWORK_LOCKED -> "NETWORK_LOCKED"
        TelephonyManager.SIM_STATE_READY -> "READY"
        TelephonyManager.SIM_STATE_NOT_READY -> "NOT_READY"
        TelephonyManager.SIM_STATE_PERM_DISABLED -> "PERMANENTLY_DISABLED"
        TelephonyManager.SIM_STATE_CARD_IO_ERROR -> "IO_ERROR"
        TelephonyManager.SIM_STATE_CARD_RESTRICTED -> "RESTRICTED"
        else -> "UNKNOWN"
    }

    private fun notifyConnectionChange() {
        this.plugin.notify("connectionChange", getInfos(), true)
    }

    override fun onUnavailable() {
        notifyConnectionChange()
    }

    override fun onAvailable(network: Network) {
        notifyConnectionChange()
    }

    override fun onLost(network: Network) {
        notifyConnectionChange()
    }

    override fun onCapabilitiesChanged(network: Network, networkCapabilities: NetworkCapabilities) {
        notifyConnectionChange()
    }
}
