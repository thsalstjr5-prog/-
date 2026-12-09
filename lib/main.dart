import 'package:material_ui/material_ui.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';

import 'config.dart';
import 'screens/map_screen.dart';
import 'services/trip_store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? mapError;
  if (AppConfig.naverClientId.isNotEmpty) {
    await FlutterNaverMap().init(
      clientId: AppConfig.naverClientId,
      onAuthFailed: (ex) => debugPrint('네이버 지도 인증 실패: $ex'),
    );
  } else {
    mapError = '네이버 지도 Client ID 가 설정되지 않았어요.';
  }
  final trip = await TripStore.load();
  runApp(MomTravelApp(mapError: mapError, trip: trip));
}

class MomTravelApp extends StatelessWidget {
  const MomTravelApp({super.key, this.mapError, required this.trip});

  final String? mapError;
  final TripStore trip;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '엄마 여행지도',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      // 달력 등을 한국어로.
      locale: const Locale('ko', 'KR'),
      supportedLocales: const [Locale('ko', 'KR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // 어머니가 보시기 편하도록 글씨를 조금 크게.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final scale = mq.textScaler.scale(1) < 1.2 ? 1.2 : mq.textScaler.scale(1);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        );
      },
      home: mapError == null
          ? MapScreen(store: trip)
          : Scaffold(body: Center(child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(mapError!, textAlign: TextAlign.center),
            ))),
    );
  }
}
