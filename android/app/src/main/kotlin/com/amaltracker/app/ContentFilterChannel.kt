package com.amaltracker.app

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.VpnService
import android.os.Build
import android.provider.Settings
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The content filter for Dart (channel `iam/content_filter`): the plan, the
 * VPN consent dialog, the settings pages the guide opens, and the filter's
 * state (also Android's Private DNS, which the guide suggests).
 */
class ContentFilterChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private var pendingPrepare: MethodChannel.Result? = null

    init {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "getStatus" -> result.success(status(activity))
                "setConfig" -> {
                    val raw = call.argument<String>("config") ?: "{}"
                    ContentFilterStore.saveConfig(activity, raw)
                    FilterVpnService.sync(activity)
                    result.success(status(activity))
                }
                "prepareVpn" -> prepareVpn(result)
                "retry" -> {
                    ContentFilterStore.clearSelfTestFailed(activity)
                    FilterVpnService.sync(activity)
                    result.success(status(activity))
                }
                "clear" -> {
                    ContentFilterStore.clear(activity)
                    FilterVpnService.sync(activity)
                    result.success(true)
                }
                "openPrivateDnsSettings" -> result.success(
                    open(Intent(Settings.ACTION_WIRELESS_SETTINGS)) || open(Intent(Settings.ACTION_SETTINGS))
                )
                "openVpnSettings" -> result.success(
                    open(Intent(Settings.ACTION_VPN_SETTINGS)) || open(Intent(Settings.ACTION_WIRELESS_SETTINGS))
                )
                "openAccessibilitySettings" -> result.success(
                    open(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                )
                else -> result.notImplemented()
            }
        }
    }

    private fun open(intent: Intent): Boolean = try {
        activity.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (_: Exception) {
        false
    }

    /** Shows Android's VPN dialog when needed; answers true once allowed. */
    private fun prepareVpn(result: MethodChannel.Result) {
        val intent = try {
            VpnService.prepare(activity)
        } catch (e: Exception) {
            Log.w(TAG, "VPN prepare failed", e)
            result.success(false)
            return
        }
        if (intent == null) {
            result.success(true)
            return
        }
        pendingPrepare?.success(false)
        pendingPrepare = result
        try {
            activity.startActivityForResult(intent, REQUEST_VPN)
        } catch (e: Exception) {
            pendingPrepare = null
            result.success(false)
        }
    }

    /** From MainActivity.onActivityResult; true when it was ours. */
    fun onActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != REQUEST_VPN) return false
        val ok = resultCode == Activity.RESULT_OK
        pendingPrepare?.success(ok)
        pendingPrepare = null
        if (ok) {
            ContentFilterStore.clearSelfTestFailed(activity)
            FilterVpnService.sync(activity)
        }
        return true
    }

    companion object {
        const val CHANNEL = "iam/content_filter"
        private const val TAG = "IamFilter"
        private const val REQUEST_VPN = 7503

        fun status(context: Context): Map<String, Any?> {
            val config = ContentFilterStore.config(context)
            val privateDns = privateDns(context)
            return mapOf(
                "dnsOn" to config.dnsOn,
                "vpnPrepared" to FilterVpnService.isPrepared(context),
                "vpnRunning" to FilterVpnService.isRunning,
                "revokedAt" to ContentFilterStore.revokedAt(context),
                "selfTestFailedAt" to ContentFilterStore.selfTestFailedAt(context),
                "selfTestReason" to ContentFilterStore.selfTestReason(context),
                "otherVpn" to (!FilterVpnService.isRunning && otherVpnActive(context)),
                "accessibility" to AlarmGuardSettings.isAccessibilityServiceOn(context),
                "privateDnsMode" to privateDns.first,
                "privateDnsHost" to privateDns.second,
                "blockedToday" to ContentFilterStore.blockedToday(context),
                "shortsMinutesToday" to (ContentFilterStore.shortsMsToday(context) / 60_000L).toInt()
            )
        }

        /** Android's Private DNS: mode ("off", "opportunistic", "hostname") and host. */
        private fun privateDns(context: Context): Pair<String?, String?> {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return null to null
            return try {
                val resolver = context.contentResolver
                Settings.Global.getString(resolver, "private_dns_mode") to
                    Settings.Global.getString(resolver, "private_dns_specifier")
            } catch (_: Exception) {
                null to null
            }
        }

        private fun otherVpnActive(context: Context): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
            return try {
                val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
                val network = cm.activeNetwork
                network != null &&
                    cm.getNetworkCapabilities(network)?.hasTransport(NetworkCapabilities.TRANSPORT_VPN) == true
            } catch (_: Exception) {
                false
            }
        }
    }
}
