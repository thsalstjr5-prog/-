import 'package:url_launcher/url_launcher.dart';

import '../models/place.dart';

/// 네이버 지도 앱 내비로 그 장소까지 길안내 주소.
Uri naverNaviUri(Place p) => Uri.parse(
      'nmap://navigation'
      '?dlat=${p.lat}&dlng=${p.lng}'
      '&dname=${Uri.encodeComponent(p.title)}'
      '&appname=com.momtravel.map',
    );

const _naverMapPackage = 'com.nhn.android.nmap';

/// 네이버 지도 앱으로 길안내를 시작해요.
/// 앱이 없으면 플레이스토어의 네이버 지도 화면을 열고 false 를 돌려줘요.
Future<bool> startNaverNavi(Place p) async {
  try {
    if (await launchUrl(naverNaviUri(p), mode: LaunchMode.externalApplication)) return true;
  } catch (_) {}
  try {
    final ok = await launchUrl(Uri.parse('market://details?id=$_naverMapPackage'),
        mode: LaunchMode.externalApplication);
    if (!ok) throw Exception();
  } catch (_) {
    await launchUrl(Uri.parse('https://play.google.com/store/apps/details?id=$_naverMapPackage'),
        mode: LaunchMode.externalApplication);
  }
  return false;
}
