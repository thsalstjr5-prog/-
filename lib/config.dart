/// API 키는 코드에 직접 적지 않고, 빌드할 때 --dart-define 으로 넣어요.
/// (저장소가 공개되어 있어서 키가 노출되지 않도록 하기 위함)
///
/// 예) flutter build apk --dart-define-from-file=keys.json
class AppConfig {
  /// 네이버 클라우드 플랫폼 > Maps > Application 의 Client ID
  static const naverClientId = String.fromEnvironment('NAVER_CLIENT_ID');

  /// 공공데이터포털 한국관광공사_국문 관광정보 서비스 인증키 (Decoding 키 권장)
  static const tourApiKey = String.fromEnvironment('TOUR_API_KEY');

  static bool get hasKeys => naverClientId.isNotEmpty && tourApiKey.isNotEmpty;
}
