import 'package:flutter_test/flutter_test.dart';
import 'package:mom_travel_map/services/back_guard.dart';

void main() {
  final t0 = DateTime(2026, 12, 10, 12);

  test('한 번 누르면 안내, 2초 안에 또 누르면 닫힌다', () {
    final g = BackGuard();
    expect(g.onBack(keyboardOpen: false, messageShown: false, now: t0), BackAction.warn);
    expect(
      g.onBack(keyboardOpen: false, messageShown: false, now: t0.add(const Duration(milliseconds: 800))),
      BackAction.exit,
    );
  });

  test('2초가 지나서 누르면 다시 안내부터', () {
    final g = BackGuard();
    g.onBack(keyboardOpen: false, messageShown: false, now: t0);
    expect(
      g.onBack(keyboardOpen: false, messageShown: false, now: t0.add(const Duration(seconds: 3))),
      BackAction.warn,
    );
  });

  test('키보드나 안내 문구가 있으면 그것부터 닫는다', () {
    final g = BackGuard();
    expect(g.onBack(keyboardOpen: true, messageShown: true, now: t0), BackAction.closeKeyboard);
    expect(g.onBack(keyboardOpen: false, messageShown: true, now: t0), BackAction.closeMessage);
    expect(g.onBack(keyboardOpen: false, messageShown: false, now: t0), BackAction.warn);
    expect(g.onBack(keyboardOpen: false, messageShown: false, now: t0), BackAction.exit);
  });
}
