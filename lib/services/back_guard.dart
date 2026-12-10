/// 첫 화면에서 뒤로가기를 눌렀을 때 할 일.
enum BackAction { closeKeyboard, closeMessage, warn, exit }

/// 뒤로가기 판단. 실수로 한 번 눌러 앱이 꺼지지 않게,
/// 2초 안에 한 번 더 눌러야 닫혀요.
class BackGuard {
  BackGuard({this.window = const Duration(seconds: 2)});

  final Duration window;
  DateTime? _last;

  BackAction onBack({
    required bool keyboardOpen,
    required bool messageShown,
    DateTime? now,
  }) {
    if (keyboardOpen) return BackAction.closeKeyboard;
    if (messageShown) return BackAction.closeMessage;
    final t = now ?? DateTime.now();
    final last = _last;
    if (last != null && t.difference(last) < window) {
      _last = null;
      return BackAction.exit;
    }
    _last = t;
    return BackAction.warn;
  }
}
