package com.zg0ul.suuuperXO.suuuperxo

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Bundle
import android.os.Handler
import android.os.Looper

/**
 * Changes the launcher icon, then opens the app again.
 *
 * Android closes MainActivity whenever one of its aliases is disabled, which looks like a crash. This screen is
 * not behind an alias, so it survives. Android announces the change right after closing things, so the app is
 * safe to open from then on.
 */
class IconChangeActivity : Activity() {
    private val handler = Handler(Looper.getMainLooper())
    private val icon by lazy { intent.getStringExtra(ICON) ?: LauncherIcons.aliases.keys.first() }

    private val changed = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.data?.schemeSpecificPart == packageName) reopen()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        registerReceiver(changed, IntentFilter(Intent.ACTION_PACKAGE_CHANGED).apply { addDataScheme("package") })
        LauncherIcons(this).change(icon)
        // In case the announcement never comes.
        handler.postDelayed(::reopen, 5_000)
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        unregisterReceiver(changed)
        super.onDestroy()
    }

    private fun reopen() {
        if (isFinishing) return
        startActivity(
            Intent.makeMainActivity(LauncherIcons(this).component(icon)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
        )
        finishAndRemoveTask()
    }

    companion object {
        private const val ICON = "icon"

        fun intent(context: Context, icon: String): Intent =
            Intent(context, IconChangeActivity::class.java)
                .putExtra(ICON, icon)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }
}
