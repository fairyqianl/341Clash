package com.sqlpxc.clash341.service.models

import com.sqlpxc.clash341.common.NikkiDefaults
data class NotificationParams(
    val title: String = NikkiDefaults.APP_NAME,
    val stopText: String = "STOP",
    val onlyStatisticsProxy: Boolean = false,
    val showStopAction: Boolean = true,
    val pause: PauseNotice? = null,
)

/** What is said in place of the title and the speed while the run is paused. */
data class PauseNotice(
    val title: String,
    val text: String,
    /** Null where the run cannot be resumed on this network. */
    val resumeText: String?,
)
