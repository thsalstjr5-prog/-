import 'package:material_ui/material_ui.dart';

/// 색은 적게: 바탕은 회색과 흰색, 글자는 먹색.
/// 쪽빛(동선·주요 버튼) 하나만 넓게 쓰고, 맛집·관광지·다녀온 곳 색은 작은 점과 아이콘에만.
class Palette {
  /// 화면 바탕: 아주 옅은 회색
  static const sky = Color(0xFFF4F5F7);

  /// 글자: 먹색 / 보조 글자
  static const ink = Color(0xFF191F28);
  static const inkSoft = Color(0xFF6B7684);

  /// 동선·주요 버튼
  static const route = Color(0xFF2F5BD3);
  static const routeWash = Color(0xFFEBF0FC);

  /// 맛집 / 관광지
  static const persimmon = Color(0xFFEB6A3A);
  static const pine = Color(0xFF1E9466);

  /// 다녀온 곳
  static const visited = Color(0xFF7B5CC4);
  static const visitedWash = Color(0xFFF1EDFA);

  /// 보조 버튼 바탕, 선
  static const fill = Color(0xFFF2F4F6);
  static const line = Color(0xFFE8EBEE);
}

/// 하위 호환: 동선 색
const routeColor = Palette.route;

/// 앱 글꼴: 프리텐다드 (OFL, assets/fonts)
const appFont = 'Pretendard';

ThemeData buildTheme({String bodyFont = appFont}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.route,
    primary: Palette.route,
    surface: Colors.white,
    onSurface: Palette.ink,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: bodyFont);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final btnText = base.textTheme.labelLarge!.copyWith(fontSize: 17, fontWeight: FontWeight.w600);
  return base.copyWith(
    scaffoldBackgroundColor: Palette.sky,
    textTheme: base.textTheme.apply(bodyColor: Palette.ink, displayColor: Palette.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: Palette.sky,
      surfaceTintColor: Colors.transparent,
      foregroundColor: Palette.ink,
      centerTitle: false,
      titleTextStyle: base.textTheme.titleLarge!
          .copyWith(fontSize: 21, fontWeight: FontWeight.w700, color: Palette.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 56),
        shape: shape,
        textStyle: btnText,
        elevation: 0,
      ),
    ),
    // 보조 버튼: 테두리 없이 옅은 회색 바탕
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 56),
        shape: shape,
        textStyle: btnText,
        foregroundColor: Palette.ink,
        backgroundColor: Palette.fill,
        side: BorderSide.none,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(textStyle: btnText, foregroundColor: Palette.route),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: Palette.line,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.ink,
      contentTextStyle: TextStyle(fontFamily: bodyFont, fontSize: 16, color: Colors.white, height: 1.45),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      headerBackgroundColor: Colors.white,
      headerForegroundColor: Palette.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      todayBorder: const BorderSide(color: Palette.route, width: 1.5),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: TextStyle(
          fontFamily: bodyFont, fontSize: 20, fontWeight: FontWeight.w700, color: Palette.ink),
      contentTextStyle: TextStyle(fontFamily: bodyFont, fontSize: 17, color: Palette.ink, height: 1.5),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    dividerTheme: const DividerThemeData(color: Palette.line, thickness: 1, space: 1),
  );
}
