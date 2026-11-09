package com.amaltracker.app

import android.app.Activity
import android.content.Intent
import android.graphics.Color
import android.os.Bundle
import android.view.View
import java.lang.ref.WeakReference

/**
 * Fallback lock screen: [StrictLockService] shows [StrictLockOverlay] over a
 * blocked app; this activity is used only when the overlay can't be added
 * (some phones, e.g. ColorOS, block activity starts from the background,
 * which is why the overlay is the normal way). Content: [StrictLockScreen].
 */
class StrictLockActivity : Activity() {
    private var screen: StrictLockScreen? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        active = WeakReference(this)
        window.statusBarColor = Color.rgb(8, 35, 38)
        window.navigationBarColor = Color.rgb(8, 35, 38)
        render()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        render()
    }

    override fun onDestroy() {
        screen?.dispose()
        if (active?.get() === this) active = null
        super.onDestroy()
    }

    @Deprecated("Back goes home, not into the blocked app.")
    override fun onBackPressed() {
        goHome()
    }

    private fun goHome() {
        startActivity(
            Intent(Intent.ACTION_MAIN)
                .addCategory(Intent.CATEGORY_HOME)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        )
        finish()
    }

    private fun render() {
        screen?.dispose()
        val next = StrictLockScreen(
            context = this,
            blockedPackage = intent.getStringExtra(EXTRA_PACKAGE),
            limit = intent.getBooleanExtra(EXTRA_LIMIT, false),
            limitTotal = intent.getBooleanExtra(EXTRA_LIMIT_TOTAL, false),
            host = object : StrictLockScreen.Host {
                override fun show(view: View) = setContentView(view)
                override fun close() = finish()
                override fun goHome() = this@StrictLockActivity.goHome()
                override fun openBlockedApp(pkg: String) {
                    packageManager.getLaunchIntentForPackage(pkg)?.let {
                        startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                    }
                    finish()
                }
            },
        )
        screen = next
        next.render()
    }

    companion object {
        const val EXTRA_PACKAGE = "extra_package"
        const val EXTRA_LIMIT = "extra_limit"
        const val EXTRA_LIMIT_TOTAL = "extra_limit_total"
        private var active: WeakReference<StrictLockActivity>? = null

        fun isShowing(): Boolean = active?.get()?.let { !it.isFinishing } ?: false
    }
}
