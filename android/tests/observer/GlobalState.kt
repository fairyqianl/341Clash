package com.sqlpxc.clash341.common

import android.net.ConnectivityManager

object GlobalState {
    val application = ConnectivityManager()
    fun log(text: String): Unit = error(text)
}
