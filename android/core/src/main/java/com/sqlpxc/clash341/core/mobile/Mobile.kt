package com.sqlpxc.clash341.core.mobile

import com.sqlpxc.clash341.core.FrameReceiver
import com.sqlpxc.clash341.core.PlatformHost

object Mobile {
    init {
        System.loadLibrary("core_jni")
    }

    fun touch() {}

    @JvmStatic
    external fun openSession(receiver: FrameReceiver): Long

    @JvmStatic
    external fun sendFrame(
        session: Long,
        frame: ByteArray,
    ): Boolean

    @JvmStatic
    external fun closeSession(session: Long)

    @JvmStatic
    external fun setPlatformHost(host: PlatformHost?)

    @JvmStatic
    external fun adoptFd(fd: Int): Long
}
