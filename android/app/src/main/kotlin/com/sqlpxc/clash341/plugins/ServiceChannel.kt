package com.sqlpxc.clash341.plugins

import com.sqlpxc.clash341.HostLink
import com.sqlpxc.clash341.common.Components
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

internal class ServiceChannel(
    messenger: BinaryMessenger,
    private val onPluginCall: MethodChannel.MethodCallHandler,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, NAME)

    init {
        channel.setMethodCallHandler(this)
    }

    fun detach() = channel.setMethodCallHandler(null)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "leaveHost" -> {
                HostLink.leave()
                result.success(null)
            }
            "usageDirectory" -> result.success(HostLink.keptUsage.path)
            "updateDirectory" -> result.success(HostLink.updates?.path)
            else -> onPluginCall.onMethodCall(call, result)
        }
    }

    companion object {
        val NAME = "${Components.PACKAGE_NAME}/service"
    }
}
