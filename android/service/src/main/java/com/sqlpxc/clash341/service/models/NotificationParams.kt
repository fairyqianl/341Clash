package com.sqlpxc.clash341.service.models

import com.sqlpxc.clash341.common.NikkiDefaults

data class NotificationParams(
    val title: String = NikkiDefaults.APP_NAME,
    val stopText: String = "STOP",
    val onlyStatisticsProxy: Boolean = false,
    val showStopAction: Boolean = true,
)
