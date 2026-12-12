package com.amaltracker.app

import android.app.admin.DeviceAdminReceiver
import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent

/**
 * Device admin with no policies. While it is active Android does not let the
 * app be uninstalled, so a ringing alarm can't be escaped by uninstalling.
 * The user can turn it off any time from the app (Locks → strict alarm
 * protection) or Android's settings; while a mission rings, the guard's
 * accessibility service keeps those pages closed.
 */
class AlarmGuardDeviceAdminReceiver : DeviceAdminReceiver() {
    override fun onDisableRequested(context: Context, intent: Intent): CharSequence =
        context.getString(R.string.alarm_guard_admin_disable_warning)

    companion object {
        fun component(context: Context) =
            ComponentName(context, AlarmGuardDeviceAdminReceiver::class.java)

        fun isActive(context: Context): Boolean {
            val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
            return dpm?.isAdminActive(component(context)) == true
        }

        /** Removes the admin so the app can be uninstalled normally again. */
        fun remove(context: Context) {
            val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
            try {
                dpm?.removeActiveAdmin(component(context))
            } catch (_: Exception) {}
        }

        fun requestIntent(context: Context): Intent =
            Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).apply {
                putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN, component(context))
                putExtra(
                    DevicePolicyManager.EXTRA_ADD_EXPLANATION,
                    context.getString(R.string.alarm_guard_admin_explanation)
                )
            }
    }
}
