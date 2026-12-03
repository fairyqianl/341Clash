package com.sqlpxc.clash341.service.models

data class NotificationParams(
    val title: String = "NikkiClash",
    val stopText: String = "STOP",
    val onlyStatisticsProxy: Boolean = false,
    val showStopAction: Boolean = true,
)
