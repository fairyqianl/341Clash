package com.sqlpxc.clash341

import android.content.ActivityNotFoundException
import android.content.ComponentCallbacks2
import android.content.Intent
import android.os.Handler
import android.os.Looper
import androidx.core.net.toUri
import com.sqlpxc.clash341.plugins.ServicePlugin
import com.sqlpxc.clash341.plugins.VpnConsentPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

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
        val run = HostLink.state.value.run
        if (!run.running || !run.ready || run.suspended) return@Runnable
        // Tear down the FlutterActivity/FlutterEngine (freeing Dart VM + Impeller
        // GPU memory) while the foreground VPN/proxy service continues uninterrupted
        // in this process. Plain finish() keeps the recents entry intact so OEM ROMs
        // do not treat it as a user swipe-kill.
        finish()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(ServicePlugin())
        flutterEngine.plugins.add(VpnConsentPlugin())
        ServiceState.attachFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sqlpxc.clash341/nikki")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setBackgroundUiReleaseAllowed" -> {
                        setBackgroundUiReleaseAllowed(call.arguments == true)
                        result.success(null)
                    }
                    "openReleaseInBrowser" -> result.success(openReleaseInBrowser(call.arguments as? String))
                    else -> result.notImplemented()
                }
            }
    }

    private fun openReleaseInBrowser(url: String?): Boolean {
        val uri = url?.toUri() ?: return false
        if (uri.scheme != "https" || uri.host != "github.com") return false
        return try {
            val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                addCategory(Intent.CATEGORY_BROWSABLE)
                // Resolve a web browser, even when the GitHub app owns github.com links.
                selector = Intent(Intent.ACTION_VIEW, "https://example.invalid/".toUri())
                    .addCategory(Intent.CATEGORY_BROWSABLE)
            }
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: SecurityException) {
            false
        }
    }

    private fun setBackgroundUiReleaseAllowed(allowed: Boolean) {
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
