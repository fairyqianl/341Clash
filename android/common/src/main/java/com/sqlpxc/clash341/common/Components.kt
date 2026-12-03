package com.sqlpxc.clash341.common

import android.content.ComponentName

object Components {
    // The Android applicationId is NikkiClash's separate install identity;
    // this namespace remains the compiled Kotlin class and channel namespace.
    const val PACKAGE_NAME = "com.sqlpxc.clash341"

    val mainActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.MainActivity")

    val quickActionActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.QuickActionActivity")

    val serviceBroadcastReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.ServiceBroadcastReceiver")
}
