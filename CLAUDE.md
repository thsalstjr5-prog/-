# 엄마 여행지도 — 작업 메모

어머니께 드릴 여행 계획 안드로이드 앱(APK). 맛집과 관광지만 보여준다. 다른 장소 종류는 넣지 않는다.

## 계획 (4단계)
1. ✅ 네이버 지도에 맛집·관광지 핀 표시 (TourAPI)
2. ✅ 일정과 동선: 핀을 "갈 곳"에 담고 날짜별 순서 정하기, 지도에 번호와 선으로 동선 표시. 데이터는 폰 안에만 저장
3. ✅ 장소마다 "길안내" 버튼 → 네이버 지도 앱 내비 실행 (`nmap://navigation?dlat=..&dlng=..&dname=..&appname=com.momtravel.map`), "다녀왔어요" 누르면 다른 색 핀으로 남기기
4. 글씨·버튼 크게 다듬고 릴리스 서명키로 APK 만들기 (같은 키여야 지우지 않고 업데이트 가능)

## 기술 메모
- Flutter 3.50 이상 (Dart ^3.14). 이 버전부터 머티리얼은 `package:material_ui/material_ui.dart` 로 import
- 지도: `flutter_naver_map` 1.4.x, 패키지 이름 `com.momtravel.map` (네이버 클라우드 Maps Application 에 등록한 이름과 같아야 함)
- 장소 데이터: 한국관광공사 `KorService2` (`locationBasedList2`, `searchKeyword2`), contentTypeId 39=음식점, 12=관광지
- 저장소가 공개라서 API 키는 절대 커밋하지 않는다. `keys.json` (gitignore 됨) 에 넣고 `--dart-define-from-file=keys.json` 으로 빌드
- 일정 저장: `shared_preferences` 키 `trip_v1` (JSON). 모델 `lib/models/trip.dart`, 저장 `lib/services/trip_store.dart`
- 여행 첫날(`startDate`)을 정하면 "12월 20일 (토)", 안 정하면 "1일째"
- 디자인: `lib/theme.dart` 의 `Palette`. 바탕은 옅은 회색·흰색, 글자 먹색, 넓게 쓰는 색은 쪽빛(동선·주요 버튼) 하나뿐. 맛집·관광지·다녀온 곳 색은 아이콘·점에만. 테두리·취소선·알약 버튼 쓰지 않기. 글꼴은 프리텐다드(`assets/fonts`, OFL) 한 가지, 굵기로 위계
- 길안내: `lib/services/navigation.dart` (`url_launcher`). 네이버 지도 앱이 없으면 플레이스토어를 열어요. 매니페스트 `<queries>` 에 `nmap` 스킴 등록
- 다녀온 곳: `shared_preferences` 키 `visited_v1` (일정과 따로 저장), 지도에 자줏빛(`Palette.visited`) 핀
- 가는 길 여행지: `lib/screens/along_screen.dart`, `lib/services/along_route.dart`. 출발·도착(앱 안 지역 목록 `lib/models/regions.dart` 또는 내 위치)을 잇는 직선 위 25km 이상 간격 점마다 TourAPI 주변 검색(반경 15km, 사진 있는 곳). 실제 도로 경로가 아님
- 앱 아이콘: 직접 그린 캐릭터(감빛 핀 얼굴). 기존 캐릭터(뽀로로 등)는 저작권 때문에 쓰지 않음
- 업데이트할 때마다 `pubspec.yaml` 의 `version` 뒤 숫자(+N)를 올린다
- 첫 화면에서 뒤로가기 한 번으로는 앱이 꺼지지 않음 (`PopScope`). 2초 안에 한 번 더 누르면 닫힘
- 확인: `flutter analyze`, `flutter test`

## 빌드
```bash
echo '{"NAVER_CLIENT_ID":"...","TOUR_API_KEY":"..."}' > keys.json
flutter pub get
flutter run --dart-define-from-file=keys.json            # 폰 연결해서 바로 실행
flutter build apk --release --dart-define-from-file=keys.json
# 결과: build/app/outputs/flutter-apk/app-release.apk
```
