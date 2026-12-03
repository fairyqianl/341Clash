package com.sqlpxc.clash341

import com.sqlpxc.clash341.plugins.AppPlugin
import com.sqlpxc.clash341.plugins.BatteryPlugin
import com.sqlpxc.clash341.plugins.LinkPlugin
import com.sqlpxc.clash341.plugins.ServicePlugin
import com.sqlpxc.clash341.plugins.TilePlugin
import com.sqlpxc.clash341.plugins.WifiSsidPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(AppPlugin())
        flutterEngine.plugins.add(BatteryPlugin())
        flutterEngine.plugins.add(LinkPlugin())
        flutterEngine.plugins.add(ServicePlugin())
        flutterEngine.plugins.add(TilePlugin())
        flutterEngine.plugins.add(WifiSsidPlugin())
        ServiceState.attachFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        flutterEngine?.let(ServiceState::detachFlutterEngine)
        super.onDestroy()
    }
}
