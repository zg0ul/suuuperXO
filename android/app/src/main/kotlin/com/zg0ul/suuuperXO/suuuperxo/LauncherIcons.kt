package com.zg0ul.suuuperXO.suuuperxo

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager

/** The launcher entries declared in AndroidManifest.xml. Exactly one is enabled. */
class LauncherIcons(private val context: Context) {
    private val packages = context.packageManager

    fun current(): String =
        aliases.keys.firstOrNull { state(it) == PackageManager.COMPONENT_ENABLED_STATE_ENABLED }
            ?: aliases.keys.first()

    fun change(icon: String) {
        // Enable before disabling, so the app never has zero launcher entries.
        set(icon, PackageManager.COMPONENT_ENABLED_STATE_ENABLED)
        aliases.keys.filter { it != icon }.forEach { set(it, PackageManager.COMPONENT_ENABLED_STATE_DISABLED) }
    }

    // The aliases share MainActivity's package, not the flavor's application ID. Release builds rename classes,
    // but never one the manifest names.
    fun component(icon: String) = ComponentName(
        context.packageName,
        "${MainActivity::class.java.name.substringBeforeLast('.')}.${aliases.getValue(icon)}",
    )

    private fun state(icon: String) = packages.getComponentEnabledSetting(component(icon))

    private fun set(icon: String, state: Int) =
        packages.setComponentEnabledSetting(component(icon), state, PackageManager.DONT_KILL_APP)

    companion object {
        /** Dart name to alias. The first one is enabled on install. */
        val aliases = linkedMapOf("zoom" to "IconZoom", "pop" to "IconPop", "board" to "IconBoard")
    }
}
