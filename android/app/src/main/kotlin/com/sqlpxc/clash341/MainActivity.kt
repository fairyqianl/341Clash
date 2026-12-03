package com.sqlpxc.clash341

import android.content.ComponentCallbacks2
import android.os.Handler
import android.os.Looper
import com.sqlpxc.clash341.plugins.AppPlugin
import com.sqlpxc.clash341.plugins.BatteryPlugin
import com.sqlpxc.clash341.plugins.LinkPlugin
import com.sqlpxc.clash341.plugins.ServicePlugin
import com.sqlpxc.clash341.plugins.TilePlugin
import com.sqlpxc.clash341.plugins.WifiSsidPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var isActivityStopped = false

    @Volatile
    private var backgroundUiReleaseAllowed = false

    private val backgroundReleaseRunnable = Runnable {
        if (!isActivityStopped ||
            !backgroundUiReleaseAllowed ||
            isFinishing ||
            isDestroyed ||
            isChangingConfigurations
        ) {
            return@Runnable
        }
        if (ServiceState.runState.value != RunState.STARTED ||
            !ServiceState.isRunRequested ||
            ServiceController.runtime == null
        ) {
            return@Runnable
        }
        // Tear down the FlutterActivity/FlutterEngine (freeing Dart VM + Impeller
        // GPU memory) while the foreground VPN/proxy service continues uninterrupted
        // in this process. Plain finish() keeps the recents entry intact so OEM ROMs
        // do not treat it as a user swipe-kill.
        finish()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(AppPlugin())
        flutterEngine.plugins.add(BatteryPlugin())
        flutterEngine.plugins.add(LinkPlugin())
        flutterEngine.plugins.add(ServicePlugin())
        flutterEngine.plugins.add(TilePlugin())
        flutterEngine.plugins.add(WifiSsidPlugin())
        ServiceState.attachFlutterEngine(flutterEngine)
    }

    internal fun setBackgroundUiReleaseAllowed(allowed: Boolean) {
        backgroundUiReleaseAllowed = allowed
        if (allowed && isActivityStopped) {
            scheduleBackgroundUiRelease()
        } else {
            cancelScheduledBackgroundUiRelease()
        }
    }

    private fun scheduleBackgroundUiRelease() {
        mainHandler.removeCallbacks(backgroundReleaseRunnable)
        mainHandler.postDelayed(backgroundReleaseRunnable, BACKGROUND_UI_RELEASE_DELAY_MS)
    }

    private fun cancelScheduledBackgroundUiRelease() {
        mainHandler.removeCallbacks(backgroundReleaseRunnable)
    }

    override fun onStart() {
        super.onStart()
        isActivityStopped = false
        backgroundUiReleaseAllowed = false
        cancelScheduledBackgroundUiRelease()
    }

    override fun onResume() {
        super.onResume()
        isActivityStopped = false
        backgroundUiReleaseAllowed = false
        cancelScheduledBackgroundUiRelease()
    }

    override fun onStop() {
        super.onStop()
        isActivityStopped = true
        // Prompt Flutter/Impeller + Dart VM to purge unused UI/GPU caches while
        // the activity is backgrounded, leaving the foreground VPN core intact.
        flutterEngine?.systemChannel?.sendMemoryPressureWarning()
        if (backgroundUiReleaseAllowed) {
            scheduleBackgroundUiRelease()
        }
    }

    @Suppress("DEPRECATION")
    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        if (level >= ComponentCallbacks2.TRIM_MEMORY_UI_HIDDEN) {
            flutterEngine?.systemChannel?.sendMemoryPressureWarning()
        }
    }

    override fun onDestroy() {
        cancelScheduledBackgroundUiRelease()
        flutterEngine?.let(ServiceState::detachFlutterEngine)
        super.onDestroy()
    }

    private companion object {
        private const val BACKGROUND_UI_RELEASE_DELAY_MS = 10_000L
    }
}
