package com.sqlpxc.clash341.service.models

data class NotificationParams(
    val title: String = "341Clash",
    val stopText: String = "STOP",
    val onlyStatisticsProxy: Boolean = false,
    val showStopAction: Boolean = true,
)
