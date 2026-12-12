class BackgroundUiRelease {
  BackgroundUiRelease(this._setAllowed);

  final void Function(bool) _setAllowed;
  int _generation = 0;
  bool _allowed = false;

  void cancel() {
    _generation++;
    if (!_allowed) return;
    _allowed = false;
    _setAllowed(false);
  }

  Future<void> arm({
    required bool Function() isSafe,
    required Future<bool> Function() save,
  }) async {
    cancel();
    if (!isSafe()) return;
    final generation = _generation;
    try {
      if (!await save()) return;
    } catch (_) {
      return;
    }
    if (generation != _generation || !isSafe()) return;
    _allowed = true;
    _setAllowed(true);
  }
}
