package com.sqlpxc.clash341

import com.sqlpxc.clash341.models.HostNetwork
import com.sqlpxc.clash341.models.HostRun
import com.sqlpxc.clash341.models.SharedState
import com.sqlpxc.clash341.service.models.PauseNotice

internal enum class TileLook { RUNNING, PAUSED, STOPPED }

internal val HostRun.tileLook
    get() = when {
        isPaused -> TileLook.PAUSED
        ready -> TileLook.RUNNING
        else -> TileLook.STOPPED
    }

private fun SharedState.nameOf(network: HostNetwork): String? = when (network.kind) {
    "wifi" -> network.ssid ?: "Wi-Fi"
    "cellular" -> cellularNetwork
    "ethernet" -> wiredNetwork
    else -> null
}

internal fun SharedState.pauseNotice(run: HostRun): PauseNotice? {
    if (!run.isPaused) return null
    val name = run.network?.let(::nameOf)
    return PauseNotice(
        title = name?.let { pausedOn.replace("{network}", it) } ?: suspended,
        text = resumesOnLeave,
        resumeText = keepRunning.takeIf { run.canResume },
    )
}
