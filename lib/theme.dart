import 'package:material_ui/material_ui.dart';

/// 맑은 날 여행 색. 맛집(감빛)·관광지(솔빛)·동선(쪽빛)은 지도와 목록에서 똑같이 써요.
class Palette {
  /// 바탕: 아주 옅은 하늘빛
  static const sky = Color(0xFFF3F7FB);

  /// 글자: 먹색
  static const ink = Color(0xFF1F2A37);
  static const inkSoft = Color(0xFF5B6878);

  /// 동선·주요 버튼: 쪽빛
  static const route = Color(0xFF2F4BA8);

  /// 쪽빛을 아주 옅게 깐 면
  static const routeWash = Color(0xFFE5EBFA);

  /// 맛집: 감빛 / 관광지: 솔빛
  static const persimmon = Color(0xFFE8741A);
  static const pine = Color(0xFF2E7D4F);

  /// 다녀온 곳: 자줏빛
  static const visited = Color(0xFF8A4FB0);
  static const visitedWash = Color(0xFFF3EAF8);

  static const line = Color(0xFFD9E1EA);
}

/// 하위 호환: 동선 색
const routeColor = Palette.route;

/// 제목용 글꼴 (고운돋움). 본문은 폰 기본 글꼴.
const titleFont = 'GowunDodum';

/// [bodyFont] 는 화면 이미지 만들 때만 써요. 앱에서는 폰 기본 글꼴.
ThemeData buildTheme({String? bodyFont}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.route,
    primary: Palette.route,
    surface: Colors.white,
    onSurface: Palette.ink,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: bodyFont);
  final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
  final btnText = base.textTheme.labelLarge!.copyWith(fontSize: 17, fontWeight: FontWeight.w700);
  return base.copyWith(
    scaffoldBackgroundColor: Palette.sky,
    textTheme: base.textTheme.apply(bodyColor: Palette.ink, displayColor: Palette.ink),
    appBarTheme: const AppBarTheme(
      backgroundColor: Palette.sky,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Palette.ink,
      titleTextStyle: TextStyle(fontFamily: titleFont, fontSize: 24, color: Palette.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        shape: pill,
        textStyle: btnText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        shape: pill,
        textStyle: btnText,
        foregroundColor: Palette.route,
        side: const BorderSide(color: Palette.line, width: 1.5),
        backgroundColor: Colors.white,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: btnText, foregroundColor: Palette.route),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.ink,
      contentTextStyle: const TextStyle(fontSize: 16, color: Colors.white, height: 1.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: Palette.routeWash,
      headerForegroundColor: Palette.route,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      todayBorder: const BorderSide(color: Palette.route, width: 1.5),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentTextStyle: const TextStyle(fontSize: 18, color: Palette.ink, height: 1.5),
    ),
  );
}
