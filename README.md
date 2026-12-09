# 엄마 여행지도

어머니께 드릴 여행 계획 앱(안드로이드 APK)이에요. 네이버 지도 위에 **맛집과 관광지만** 보여줘요.

## 지금 되는 것 (1단계)
- 네이버 지도, 내 위치에서 시작
- 한국관광공사 관광정보에서 맛집(주황 핀)·관광지(초록 핀)만 표시
- 맛집/관광지 켜고 끄기, 지도를 옮긴 뒤 "이 지역에서 다시 찾기"
- 지역·이름 검색 (예: 경주, 해운대)
- 핀을 누르면 사진·주소·전화번호

## 필요한 키 (둘 다 무료)
| 이름 | 어디서 | 비고 |
|---|---|---|
| `NAVER_CLIENT_ID` | 네이버 클라우드 플랫폼 콘솔 > Maps > Application 등록 (Dynamic Map 선택) | Android 패키지 이름에 `com.momtravel.map` 입력 |
| `TOUR_API_KEY` | 공공데이터포털 "한국관광공사_국문 관광정보 서비스_GW" 활용신청 | 일반 인증키 (Decoding) |

저장소가 공개라서 키는 코드에 넣지 않아요. GitHub 저장소 **Settings > Secrets and variables > Actions** 에 위 두 이름으로 넣어두면, 올릴 때마다 Actions 가 APK 를 만들어요. (Actions 탭 > 실행 기록 > Artifacts 에서 받기)

## 직접 빌드할 때
```bash
echo '{"NAVER_CLIENT_ID":"...","TOUR_API_KEY":"..."}' > keys.json   # 커밋 금지
flutter build apk --release --dart-define-from-file=keys.json
```
