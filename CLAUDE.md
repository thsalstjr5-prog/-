# 엄마 여행지도 — 작업 메모

어머니께 드릴 여행 계획 안드로이드 앱(APK). 맛집과 관광지만 보여준다. 다른 장소 종류는 넣지 않는다.

## 계획 (4단계)
1. ✅ 네이버 지도에 맛집·관광지 핀 표시 (TourAPI)
2. ✅ 일정과 동선: 핀을 "갈 곳"에 담고 날짜별 순서 정하기, 지도에 번호와 선으로 동선 표시. 데이터는 폰 안에만 저장
3. 장소마다 "길안내" 버튼 → 네이버 지도 앱 내비 실행 (`nmap://navigation?dlat=..&dlng=..&dname=..&appname=com.momtravel.map`), "다녀왔어요" 누르면 다른 색 핀으로 남기기
4. 글씨·버튼 크게 다듬고 릴리스 서명키로 APK 만들기 (같은 키여야 지우지 않고 업데이트 가능)

## 기술 메모
- Flutter 3.50 이상 (Dart ^3.14). 이 버전부터 머티리얼은 `package:material_ui/material_ui.dart` 로 import
- 지도: `flutter_naver_map` 1.4.x, 패키지 이름 `com.momtravel.map` (네이버 클라우드 Maps Application 에 등록한 이름과 같아야 함)
- 장소 데이터: 한국관광공사 `KorService2` (`locationBasedList2`, `searchKeyword2`), contentTypeId 39=음식점, 12=관광지
- 저장소가 공개라서 API 키는 절대 커밋하지 않는다. `keys.json` (gitignore 됨) 에 넣고 `--dart-define-from-file=keys.json` 으로 빌드
- 일정 저장: `shared_preferences` 키 `trip_v1` (JSON). 모델 `lib/models/trip.dart`, 저장 `lib/services/trip_store.dart`
- 동선 색은 파랑(`routeColor`), 날은 "1일째, 2일째" (실제 날짜는 아직 없음)
- 확인: `flutter analyze`, `flutter test`

## 빌드
```bash
echo '{"NAVER_CLIENT_ID":"...","TOUR_API_KEY":"..."}' > keys.json
flutter pub get
flutter run --dart-define-from-file=keys.json            # 폰 연결해서 바로 실행
flutter build apk --release --dart-define-from-file=keys.json
# 결과: build/app/outputs/flutter-apk/app-release.apk
```
