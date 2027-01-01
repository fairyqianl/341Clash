# Desktop Core lifecycle

Since the FlClash v0.9.8 preview the desktop Host owns the Core process.
Use the following entry points.

- [Lifecycle and leases](../../../services/host/src/desktop/lifecycle.rs) serialize start, restart and stop requests.
  [Lifecycle tests](../../../services/host/src/desktop/tests/lifecycle.rs) cover competing requests and shutdown.
- [System proxy ownership](../../../services/host/src/engine/system_proxy.rs) coordinates updates with exit.
  [Windows adapter](../../../services/host/src/desktop/proxy/windows.rs) tracks per-connection settings.
- [Core controller](../controller.dart) exposes the client operations to Dart. The UI reads the Host run state.

For Windows packaging, service isolation and upgrade checks see [NikkiClash desktop notes](../../../.agents/nikki-handoff/05-windows-desktop.md).
