# 앱(아이폰·안드로이드) 빌드·실행 방법

> 2026-12-03 1단계(앱 골격) 완료 기준. 설계·남은 단계는 `docs/app_packaging_plan.md`.
> 앱 ID(번들 ID·패키지 이름): **`kr.lessonfairy.app`** (사용자 확정, 스토어에 올리면 못 바꿈) · 앱 이름: 레슨요정 · 도구: Capacitor 9

## 구조 한눈에

- **웹사이트**(lessonfairy.kr)는 지금처럼 저장소 루트의 `index.html` 등을 GitHub Pages가 그대로 보여 준다. 빌드 없음.
- **앱**은 같은 화면 파일을 `www/`에 모아(앱 안에 담음) 아이폰(`ios/`)·안드로이드(`android/`) 프로젝트에 복사한다. 앱이 웹사이트를 원격으로 불러오지 않는다(애플 심사 4.2 대비).
- 로그인·데이터는 웹과 똑같이 Supabase를 쓴다. 앱 안에서 바뀌는 점은 `index.html` 맨 위 `window.IS_NATIVE_APP`으로 구분:
  - 홈 화면 설치 버튼·배너(`.web-only`) 숨김, 서비스 워커(`sw.js`) 안 씀
  - 화면이 상태 표시줄·홈 막대 아래까지 차지하고, 그 높이만큼 비움(`env(safe-area-inset-*)`, 상태 표시줄 자리는 흰 띠)
  - 카카오·Google 로그인(12-11~): 휴대폰 브라우저 창(`@capacitor/browser`: 아이폰 Safari 창, 안드로이드 Chrome 창)으로 열고, 끝나면 앱 주소 `kr.lessonfairy.app://auth/callback`으로 돌아와 앱이 로그인을 마무리(PKCE 방식, `handleNativeAuthCallback`). 비밀번호 재설정 메일 링크도 같은 주소로 돌아옴
  - 앱 주소 등록 위치: 아이폰 `ios/App/App/Info.plist`(`CFBundleURLTypes`), 안드로이드 `android/app/src/main/AndroidManifest.xml`(`intent-filter`, scheme `kr.lessonfairy.app`, host `auth`). **Supabase 대시보드 Auth > URL Configuration > Redirect URLs에 `kr.lessonfairy.app://auth/callback`이 있어야** 앱으로 돌아옴(없으면 웹사이트로 감)
  - 아이폰에서는 로그인 끝에 '레슨요정에서 열겠습니까?' 확인창이 한 번 뜸(브라우저 창이 앱 주소로 넘어갈 때 iOS가 묻는 것)
  - 이용 통계 `source`가 `app`으로 기록됨

## 화면을 고친 뒤 앱에 반영하기

```bash
npm run build:app
```
→ `scripts/build_app_web.mjs`가 `www/`를 새로 만들고 `npx cap sync`가 아이폰·안드로이드 프로젝트에 복사. (웹사이트 배포와는 별개. 웹은 지금처럼 `main` 푸시.)

## 아이폰 (Xcode 필요, 맥에 설치됨: Xcode 26.3)

```bash
npm run open:ios
```
→ Xcode가 열리면 위쪽에서 시뮬레이터(예: iPhone 17 Pro)를 고르고 ▶. 실제 아이폰에 올리거나 앱스토어에 내려면 **Apple Developer 가입(연 $99) 후 Xcode에 계정 로그인 → Signing에서 팀 선택**이 필요하다(아직 미가입).

명령줄로 시뮬레이터용 빌드만 할 때:
```bash
cd ios/App && xcodebuild -project App.xcodeproj -scheme App -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## 안드로이드 (Android Studio 필요, 설치됨)

```bash
npm run open:android
```
→ Android Studio에서 에뮬레이터나 연결한 폰을 고르고 ▶. 명령줄 빌드는 맥에 따로 Java가 없어서 Android Studio에 들어 있는 Java를 쓴다:
```bash
cd android && ANDROID_HOME=~/Library/Android/sdk JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home" ./gradlew assembleDebug
```
결과물: `android/app/build/outputs/apk/debug/app-debug.apk` (시험용, 스토어용 아님). `ANDROID_HOME`을 빼면 'SDK location not found' 오류(맥마다 만드는 `android/local.properties`가 없을 때, 12-11 맥미니).

참고: 이 맥(인텔)에서는 최신 안드로이드(API 37) 에뮬레이터가 무거워 시스템 화면이 자주 '응답 없음'이 뜬다. 앱 자체 문제는 아님. 가능하면 실제 안드로이드 폰을 USB로 연결해 시험.

## 아이콘·시작 화면 바꾸기

1. `python3 build_icons.py` → `icons/`(웹)와 `assets/`(앱 원본: `icon-only`, `icon-foreground`, `icon-background`, `splash`) 다시 만듦
2. `npx @capacitor/assets generate --iconBackgroundColor "#7C3AED" --iconBackgroundColorDark "#7C3AED" --splashBackgroundColor "#6D28D9" --splashBackgroundColorDark "#6D28D9" --ios --android`
3. `npm run build:app`

## 저장소에 올리는 것 / 안 올리는 것

- 올림: `ios/`, `android/`(네이티브 프로젝트), `assets/`, `capacitor.config.json`, `scripts/`
- 안 올림(자동 생성): `www/`, `ios/App/App/public`, `android/app/src/main/assets/public`, 빌드 폴더, `android/local.properties`

## 확인 기록 (2026-12-03, 1단계)

- 아이폰 시뮬레이터(iPhone 17 Pro, iOS 26.3): 시작 화면(새 아이콘) → 로그인 화면, 상태 표시줄 아래부터 표시, 카카오 버튼 → '준비 중' 안내. 첫 실행 때 화면이 그려지지 않다가 한 번 누르면 나타남(시뮬레이터 그래픽 문제로 보임, 실기기 확인 필요). 시뮬레이터에선 이모지가 `[?]`로 보임(실기기 사파리에선 정상).
- 안드로이드 에뮬레이터(API 37): 설치·실행, 로그인 화면 표시. 에뮬레이터 자체가 느려 세부 확인은 못 함.
- 아직: 로그인 후 화면(이메일 로그인 실기기), 카카오톡 공유(카카오 개발자 콘솔에 앱 등록 필요), 실기기.

## 다음 단계 (docs/app_packaging_plan.md 표)

2. 소셜 로그인 앱 복귀: `@capacitor/browser` + 딥링크 `kr.lessonfairy.app://auth/callback`, Supabase Redirect URLs에 추가(외부 설정 — 사용자 승인), Apple 로그인
3. 카카오 개발자 콘솔 iOS 번들 ID·Android 패키지·키 해시 등록, 유니버설 링크/앱 링크(`.well-known`)
4. 심사 대비: 로컬 알림(수업 전·수강료)·햅틱·공유 시트, 데모 계정
5. Apple Developer·Google Play 가입 → 서명·TestFlight·비공개 테스트
