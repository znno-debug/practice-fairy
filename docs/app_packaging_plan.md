# 레슨요정 앱스토어·플레이스토어 포장 계획서

작성 기준: 2026-12-01. 이 문서는 현재 `main`의 `index.html`을 grep으로 확인한 상태를 바탕으로 한 2회차 설계도다. 실행 전에는 파일이 바뀌었을 수 있으니 함수 이름으로 다시 찾는다.

## 먼저 읽을 결론

- 기존 웹사이트를 서버에서 매번 불러오는 포장보다, `index.html`과 화면 자산을 앱 안에 넣는 Capacitor 방식을 권한다. 로그인·데이터는 계속 Supabase를 쓰고, 앱은 네이티브 껍데기와 OS 기능을 더한다.
- 첫 출시 업데이트는 스토어 제출 방식으로 시작한다. 앱 안의 HTML·CSS·JavaScript가 바뀌면 새 앱 빌드를 만들어 심사를 받는다. 라이브 업데이트는 스토어 심사 없이 일부 화면 코드를 보낼 수 있지만 정책 경계와 운영 부담이 있으므로, 첫 버전에서는 켜지 않는 것을 권한다.
- 가장 중요한 코드 변경은 로그인 주소다. 지금은 로그인 후 돌아올 주소를 현재 페이지의 `window.location.origin`으로 만들지만, 앱 안의 주소는 웹 도메인이 아니다. 앱은 시스템 관리 브라우저를 열고, Supabase가 앱 딥링크로 돌려보내면 Capacitor가 앱 화면으로 전달하도록 바꿔야 한다.
- Apple 로그인, 앱 링크 파일, 카카오 플랫폼 설정을 앱 ID 확정 뒤에 함께 맞춘다. 앱 설치자에게는 앱이 열리고, 미설치자에게는 현재 웹 공유 화면이 열리는 흐름을 유지한다.
- Apple의 4.2 심사 위험을 낮추려면 앱 안에 유용한 앱 기능이 보여야 한다. 푸시 기능을 4단계에서 일부 앞당기는 안을 권한다. 푸시 하나만으로 심사 통과가 보장되는 것은 아니다.
- 사용자에게 먼저 필요한 결정은 번들 ID, Apple 개발자 계정의 개인/조직 등록, 첫 출시 순서, 앱 업데이트 방식, 첫 버전에 넣을 푸시 범위다. `레슨요정`이라는 이름 자체는 CONTEXT.md에서 이미 확정되어 있다.

## 시작 전: 웹에서 먼저 끝낼 일

CONTEXT.md 5장 ⑩의 “포장 전에 웹에서 먼저” 목록을 그대로 첫 관문으로 둔다. Tailwind CDN을 정적 CSS로 바꾸는 일은 2026-12-01에 완료된 것으로 기록되어 있다.

1. ⑪ 날짜 관련 결정 두 건: 새 계정의 이번 달 달력이 비어 보이는 문제와 연습 타임라인의 전체 날짜 합산.
2. 남은 실기기 테스트: Google 로그인, 계정 전환 때 데이터 분리, 카카오톡 인앱 브라우저.
3. 4장 6번의 테스트용 구형 리포트 링크 3건 삭제.
4. 심사자가 실제 기능을 볼 수 있도록 이메일 로그인 데모 계정에 샘플 데이터를 준비.

이 항목은 앱 포장과 별개로 웹에서 먼저 처리한다. Apple은 계정 기반 앱에서 심사자가 사용할 수 있는 데모 계정을 요구할 수 있다.

## 앱의 기본 구조와 업데이트

### 파일을 담는 방식

Capacitor는 웹 코드를 iOS·Android 프로젝트 안의 앱 자산으로 복사하고, WebView에서 실행하는 구조다. 공식 시작 안내는 앱에 `package.json`, 빌드 산출물 디렉터리(`webDir`), 그 안의 `index.html`을 요구하며, `npx cap sync`가 `webDir`의 파일을 네이티브 프로젝트로 복사한다고 설명한다.

현재 앱은 루트의 `index.html` 한 파일이 중심이다. 포장 작업에서는 이 파일과 함께 필요한 `share.html`, CSS, 아이콘, 이미지, 폰트 등 실제로 불러오는 정적 파일을 하나의 앱 자산 폴더(예: `www/`)로 모은다. 네이티브 iOS·Android 프로젝트는 같은 자산 묶음을 사용한다. Supabase 데이터와 Kakao 공유처럼 서버·외부 앱이 필요한 기능은 계속 인터넷 연결이 필요하다.

현재 HTML은 Pretendard 글꼴 CSS, Supabase JS, Kakao JavaScript SDK를 CDN에서 가져온다(`index.html` 21·23·25행). Supabase JS 주소의 `@supabase/supabase-js@2`는 정확한 패치 버전을 고정하지 않고 v2 메이저 계열을 지정하므로, 앱 자산에 넣거나 CDN 사용을 유지한다면 실제 버전을 정해 고정해야 한다. 외부 CDN 의존은 네트워크나 CDN 장애 때 화면이 멈출 수 있으므로, 필요한 자산을 앱 안에 넣고 버전을 고정하는 방안을 권한다. 이는 현재 상태를 보고 제안한 운영 권고이며, 세 CDN 자산을 어떤 방식으로 포함할지는 구현 단계에서 확인한다.

### 새 버전 배포 방식

| 방식 | 바뀌는 대상 | 절차 | 권고 |
| --- | --- | --- | --- |
| 스토어 빌드 | HTML·CSS·JS와 네이티브 설정 전부 | 웹 자산 갱신 → `npx cap sync` → Xcode/Android Studio에서 빌드 → App Store/Play 제출 | 첫 출시부터 사용 |
| 라이브 업데이트 | 배포 서비스가 보내는 일부 HTML·CSS·JS | 이용자 앱이 업데이트 묶음을 받아 적용 | 출시 후 검토. 첫 버전에서는 비활성화 |

Capacitor는 HTML·CSS·JS만으로 되는 업데이트를 실시간 배포하는 기능을 안내한다. 다만 Apple 지침 2.5.2는 앱 기능을 추가하거나 바꾸는 코드를 내려받아 실행하지 말라고 하고, Google Play도 외부 실행 코드 다운로드를 제한한다(해석 언어/WebView JavaScript는 별도 예외가 있지만 Play 정책을 계속 따라야 함). 따라서 라이브 업데이트를 도입하더라도 보안·오탈자·화면 수정처럼 기존에 제출한 앱의 목적과 기능을 바꾸지 않는 범위로 제한하고, 기능 추가·네이티브 플러그인·권한 변경은 스토어 빌드로 제출한다. 라이브 업데이트는 정책상 허용될 범위와 공급자별 동작을 출시 전에 다시 검토한다. **추천 판단이며 심사 결과를 예측하는 것은 아니다.**

웹사이트에 배포한 `index.html`을 그대로 앱에서 원격으로 읽게 하는 `server.url` 운용은 권하지 않는다. 공식 Capacitor 설치 문서는 `webDir` 자산을 네이티브 프로젝트에 복사하는 구성을 안내하며, Apple 4.2는 웹사이트를 감싸기만 한 앱을 위험 요소로 설명한다.

## 로그인 복귀: 웹 URL에서 앱 딥링크로

### 바뀌는 흐름

웹 로그인은 `https://lessonfairy.kr/...`로 돌아오면 된다. CONTEXT.md의 현재 가정은 앱 내부 주소가 `capacitor://localhost`인 것이지만, 실제 origin은 플랫폼과 Capacitor 설정에 따라 달라질 수 있으므로 구현 중 확인한다. 어느 경우든 앱의 로컬 origin은 공개 웹 URL이 아니므로 로그인 완료 후 앱으로 돌아올 주소를 따로 정해야 한다. 권장 흐름은 다음과 같다.

1. 앱에서 OAuth 시작 시 Supabase `redirectTo`에 앱 전용 주소(예: `kr.lessonfairy.app://auth/callback`)를 준다.
2. Kakao·Google·Apple 인증은 앱 내부 WebView가 아닌 OS가 관리하는 브라우저 창으로 연다. Capacitor Browser는 iOS의 `SFSafariViewController`와 Android 브라우저 창을 제공한다. Google은 개발자가 통제하는 임베디드 WebView에서 OAuth 인증을 막는다.
3. Supabase 인증이 끝나면 `kr.lessonfairy.app://auth/callback`으로 복귀한다. Capacitor App의 `appUrlOpen` 이벤트가 URL을 받고, Supabase 세션을 이어받아 로그인 화면에서 앱 화면으로 전환한다.
4. 웹 버전은 기존 `https://lessonfairy.kr` 복귀를 유지한다. 구현에서는 웹·앱의 복귀 URL을 만들어 주는 공통 함수를 두고, 웹 origin과 앱 딥링크를 분리한다.

예시 URI는 제안일 뿐이다. 최종 scheme, callback path, Supabase 클라이언트의 PKCE/콜백 처리 방식은 실제 Capacitor 설정과 함께 확정한다.

### Supabase 설정에서 구분할 주소

- **Supabase Auth URL Configuration의 Redirect URLs**: 기존 웹 URL과 앱 콜백 URI를 모두 허용한다. Supabase 문서는 모바일 딥링크를 Redirect URLs에 등록할 수 있다고 안내한다.
- **각 OAuth 제공자의 callback**: Google/Kakao/Apple 제공자 콘솔에는 보통 Supabase Auth의 `https://<프로젝트-ref>.supabase.co/auth/v1/callback`을 계속 등록한다. 로그인 뒤 앱으로 돌아갈 `redirectTo` URI와 혼동하지 않는다.
- **Supabase Site URL**: 웹에서 쓰는 공개 URL을 유지한다. 앱 딥링크를 Site URL로 대체하지 않는다.
- 가입 확인, OTP 재발송, 비밀번호 재설정 메일도 성공 후 앱으로 되돌아오는지 각각 확인한다. 이메일 앱·브라우저별 딥링크 복귀는 실기기 확인이 필요하다.

### main의 `index.html`에서 바꿀 위치

다음 행은 현재 `main:index.html`에 `git show main:index.html | rg -n 'window\.location\.origin'`로 확인했다. 행 번호는 현재 main 기준이며, date-fixes 등 다른 변경이 들어오면 이동할 수 있다.

| main 행 | 확인한 함수/코드 | 포장 때 할 일 |
| ---: | --- | --- |
| 2615, 2623 | `resendSignupOtp()` | 인증 메일 재발송의 `emailRedirectTo`를 웹/앱 환경별 주소로 분기 |
| 2732, 2756 | `handleOAuthLogin(provider)` | `redirectTo`는 앱 딥링크로, OAuth URL 열기는 시스템 관리 브라우저로, 복귀는 `appUrlOpen` 처리로 연결 |
| 2870, 2925 | `handleAuthSubmit(e)` 비밀번호 재설정 갈래 | `resetPasswordForEmail`의 `redirectTo`를 웹/앱에 맞게 설정하고 재설정 링크가 앱에서 새 비밀번호 화면을 여는지 확인 |
| 2870, 2948, 2953 | `handleAuthSubmit(e)` 가입 갈래 | `signUp`의 `emailRedirectTo`를 환경별로 설정해 인증 뒤 앱 복귀 지원 |
| 2870, 2985, 2994 | `handleAuthSubmit(e)` 이메일 미인증 로그인 갈래 | `resend`의 `emailRedirectTo`를 환경별로 설정 |

별도 확인 항목:

- 현재 main에는 `window.location.origin` 사용처가 총 7곳(2046, 2623, 2756, 2925, 2953, 2994, 5859행) 있다. 로그인용 5곳은 위 표에 적었고, 아래 두 곳은 별도로 처리한다.
- `index.html` 2046행의 시작 URL 정리 코드도 `window.location.origin`을 사용한다. 공유 링크가 앱으로 들어왔을 때 로컬 `share.html` 화면으로 안전하게 넘기도록 앱 URL 수신 경로와 함께 점검한다. 이 코드는 로그인용 5곳에는 포함하지 않았다.
- `buildParentLinkUrl(token, forLocalPreview)`는 5854행에 있고, localhost·사설망 주소면 미리보기 링크를 만드는 분기가 있다(5855–5860행). 이 분기 안의 `window.location.origin`(5859행)도 전체 7곳 가운데 하나다. `forLocalPreview`가 참이고 앱의 hostname이 localhost로 판정되면 링크가 `https://lessonfairy.kr`이 아니라 Capacitor 로컬 주소(예: iOS의 `capacitor://localhost`)로 만들어질 수 있다. 이 분기는 “로컬 웹 미리보기”에서만 실행되도록 Capacitor 네이티브 여부도 검사하고, 학부모에게 복사·공유하는 URL은 계속 `https://lessonfairy.kr/share.html?p=...`로 둔다.
- Apple 로그인을 넣을 위치는 `OAUTH_PROVIDERS`(2637행), 로그인 버튼 구성 코드(2710행 부근), `handleOAuthLogin(provider)`(2732행)다. 새 콜백 수신 함수는 아직 없으므로 이 문서에서 미리 행 번호를 만들지 않는다.

## Apple 로그인

Apple 가이드라인 4.8은 Google·Kakao 같은 제3자/소셜 로그인으로 주 계정을 만드는 앱에 개인정보 보호 기능을 갖춘 동등한 로그인 선택지를 요구한다. 레슨요정은 Google·Kakao 로그인을 제공하므로 Sign in with Apple을 제공하는 방향으로 설계한다. 메일/비밀번호 로그인만 있는 앱이라면 예외 조건이 적용될 수 있지만, 현재는 소셜 로그인도 함께 사용한다.

권장 처리:

1. Apple Developer에서 앱 ID에 Sign in with Apple 기능을 켜고, iOS 화면에 Apple 로그인 버튼을 추가한다.
2. Supabase Auth에서 Apple 제공자를 설정한다. iOS에서는 네이티브 Apple 인증을 우선 검토하고, Android에서는 Supabase OAuth를 브라우저로 열고 앱 딥링크로 돌아오는 구성을 검토한다.
3. 웹에서도 Apple 로그인을 쓸 계획이면 Services ID, 도메인, Supabase callback, 서명키 설정이 더 필요하다. Apple OAuth secret은 6개월마다 갱신해야 한다고 Supabase 문서가 안내한다. 처음 범위가 네이티브 앱만이면 웹용 설정을 추가할지 먼저 결정한다.
4. “내 이메일 가리기”로 만들어지는 Apple 비공개 릴레이 이메일도 실제 계정으로 연결되고, 가입 때 이름을 저장할 수 있는지 실기기에서 확인한다. Apple 이름 정보는 첫 허가 때만 얻을 수 있는 경우가 있으므로 이름 입력 흐름을 준비한다.

## 유니버설 링크·앱 링크와 카카오

### 웹 링크를 앱으로 이어주기

학부모 링크는 설치자와 미설치자 모두에게 같은 웹 주소를 쓴다. 앱이 설치되어 있으면 기기가 앱을 열고, 설치되어 있지 않으면 웹의 `share.html`이 열린다.

- iOS Universal Links: `https://lessonfairy.kr/.well-known/apple-app-site-association`에 확장자 없는 AASA JSON을 둔다. Xcode 앱의 Associated Domains에 `applinks:lessonfairy.kr`을 등록하고 AASA 안에 팀 ID + 번들 ID, `share.html` 경로 규칙을 넣는다. 파일은 HTTPS로 제공하고 리다이렉트가 없어야 한다.
- Android App Links: `https://lessonfairy.kr/.well-known/assetlinks.json`에 앱의 Android package name과 SHA-256 서명 지문을 넣고, Android manifest에 해당 HTTPS 도메인의 검증된 링크 규칙을 설정한다. Play App Signing을 쓴다면 로컬 업로드 키가 아니라 Play Console의 **앱 서명 인증서** 지문을 사용한다.
- GitHub Pages는 Jekyll을 켜서 배포하면 점(`.`)으로 시작하는 파일·폴더를 기본적으로 빌드하지 않는다. Pages 공개 소스의 루트에 빈 `.nojekyll`을 두어 Jekyll 빌드를 끄는 방법을 검토한다. 그 뒤 실제 공개 주소 두 개가 HTTPS로 응답하고, JSON 파일이 리다이렉트 없이 반환되는지 확인한다. Pages가 현재 어떤 브랜치/폴더/Actions로 게시되는지, `.well-known` URL을 현재 custom domain에서 제공할 수 있는지는 구현 때 확인한다.

### 카카오 플랫폼 등록

현재 코드는 Kakao JavaScript SDK를 초기화해 수업료·리포트·학부모 링크 카드를 공유한다. JavaScript 키의 허용 도메인과 Product Link의 웹 도메인 `lessonfairy.kr`은 웹용으로 계속 둔다.

카카오 개발자 콘솔의 네이티브 앱 설정에는 다음 정보를 추가한다.

- iOS: 확정한 Bundle ID.
- Android: 확정한 package/application ID와 개발·배포 서명 인증서의 key hash.
- Kakao Talk Share 메시지의 Product Link에는 계속 `https://lessonfairy.kr` 도메인을 등록한다. 웹 링크가 미등록이면 공유 카드에서 링크가 동작하지 않을 수 있다.

현재 웹 SDK를 Capacitor WebView에서 그대로 유지할지, 네이티브 SDK/브리지를 쓸지는 실기기 시험 후 확정한다. 카카오 문서는 웹·iOS·Android별 키/플랫폼 등록을 구분하고 있으므로, 웹에서 잘 되던 공유가 앱에서도 똑같이 열린다고 가정하지 않는다.

## 앱에서 끌 기능과 남길 기능

- PWA 설치 UI 끄기: `beforeinstallprompt` 처리(6789행), `triggerPwaInstall()`(6812행), `triggerNativeInstall()`(6820행), `openInstallModal()`(6841행), 설치 안내 모달(1735행 부근), 헤더 설치 버튼(280행)을 네이티브 앱에서 숨긴다. 웹 브라우저에는 현재 PWA 흐름을 유지한다.
- 서비스 워커 등록 끄기: `serviceWorker.register('./sw.js')`(6877–6881행)를 Capacitor 앱에서는 실행하지 않는다. 이 앱은 앱 번들 자체에서 화면 자산을 읽으므로 웹용 PWA 캐시 등록이 필요하지 않다. 웹 사이트에서는 Service Worker를 유지한다.
- 딥링크 처리: `https://lessonfairy.kr/share.html?p=...`로 온 학부모 링크를 앱 화면으로 전달하고, 앱 미설치자는 기존 웹 공유 페이지로 보낸다.
- 앱 계정 삭제: `confirmDeleteAccount()`(3178행) 흐름이 앱에서도 완결되는지 확인한다. Apple은 계정 생성을 제공하는 앱에 앱 안의 계정 삭제 기능을 요구한다.

## 4.2 심사 위험과 푸시 일부 앞당기기

Apple 4.2는 기능·콘텐츠·UI가 웹사이트를 감싼 수준을 넘어야 한다고 설명한다. 화면이 열리는지만 확인하지 말고 로그인 복귀, 앱 링크, 부모가 여러 선생님의 수업을 보는 핵심 흐름, OS 푸시 같은 앱 사용 이유를 보여준다.

권장안은 4단계 푸시 전체를 당겨오는 대신, 부모 앱에 직접 가치가 있는 한 가지 알림을 1차 출시 범위에 넣는 것이다. 예: 연결된 학부모에게 수업 완료 또는 납부 예정 알림 중 하나를 보낸다. 이는 읽기 전용 부모 계정·연결 권한·알림 동의와 함께 동작해야 하므로, 최소한의 부모 계정 연결 기능 일부도 앞당겨야 한다. 알림을 허용하지 않아도 핵심 기능을 쓸 수 있어야 한다.

푸시가 4.2 통과를 보장한다는 공식 규정은 없다. “푸시가 있으면 승인된다”가 아니라 앱 자체 효용을 설명하는 요소로 검토한다. 심사용 데모 계정과 미리 채운 부모/수업 데이터를 준비하고, 앱에서 어떤 도움을 받는지 리뷰 노트에 구체적으로 적는다.

## 사용자 준비물과 선택

| 사용자 결정 | 추천안 | 이유/확인할 점 |
| --- | --- | --- |
| Bundle ID / Android package ID | `kr.lessonfairy.app`을 후보로 유지하고 계정·도메인 네임스페이스 충돌을 확인한 뒤 확정 | CONTEXT.md의 제안이다. 로그인 제공자, 카카오, AASA, App Links, 앱 레코드에서 함께 쓴다. 첫 빌드 업로드 뒤 Apple Bundle ID는 바꿀 수 없고, Android application ID를 바꾸면 Play에서 별도 앱으로 취급하므로 미리 확정한다. |
| 앱 표시 이름 | 앱과 스토어의 한국어 이름은 `레슨요정`; 영문 표시명·부제는 별도로 정한다 | `레슨요정`은 CONTEXT.md에서 이미 결정됨. 스토어 판매자 이름과 앱 이름은 다른 항목이다. |
| Apple 계정 등록 유형 | 브랜드가 법적으로 등록된 조직/회사이고 조직 이름을 판매자로 표시하려면 조직 등록, 아니면 개인 등록 전에 판매자명 수용 여부를 결정 | 개인 등록은 법적 이름이 App Store 판매자명으로 표시된다. Apple Developer Program은 연 US$99(지역 통화 가능)다. |
| 업데이트 방식 | 처음에는 스토어 빌드만 | 심사 정책이 분명하고 첫 출시 흐름이 단순하다. 라이브 업데이트는 정책 검토 뒤 일부 화면 수정에만 도입한다. |
| 공개 출시 순서 | Android 비공개 테스트를 먼저 시작하고, iOS TestFlight를 병행; 공개 순서는 실사용자 기기 비율과 심사 준비를 보고 결정 | 신규 개인 Play 계정에 12명/14일 테스트가 적용될 수 있어 대기 기간을 일찍 시작한다. 어느 스토어를 먼저 공개할지는 사업 결정이다. |
| 4.2 대비 첫 푸시 | “수업 완료” 또는 “납부 예정” 중 부모에게 실제 필요한 한 종류만 우선 선택 | 작은 범위로 앱다운 효용을 보여주되, 알림 동의는 선택 사항으로 둔다. 효과는 심사 결과를 보장하지 않는다. |
| Kakao 앱 공유 방식 | 우선 현 JS SDK를 실제 iPhone·Android에서 검증하고, 한 플랫폼이라도 불안정하면 네이티브 SDK/브리지로 바꾼다 | 현재 구현과 공유 템플릿을 재사용하면서 플랫폼별 등록을 먼저 맞춘다. WebView에서의 현재 동작은 확인 필요다. |

### 준비할 계정·장비

- Xcode 정식 앱을 설치하고 Apple Developer 계정에 로그인해야 iOS 프로젝트를 열고 기기 빌드·서명·스토어 제출을 할 수 있다. CONTEXT.md의 2026-12-01 기록상 Mac에는 Command Line Tools만 있고 Xcode는 설치되지 않았으며 Android Studio와 Node는 준비되어 있다. 이 설치 상태는 포장 시작 때 다시 확인한다.
- Apple Developer Program: 연 US$99(현지 통화로 결제 가능). 개인으로 가입하면 앱의 판매자 이름이 법적 개인 이름으로 표시된다.
- Google Play Console: 등록비 US$25 1회.
- 2023-11-13 이후 만든 **개인** Play 개발자 계정은 프로덕션 공개 전 최소 12명의 테스터가 비공개 테스트에 연속 14일 이상 참여해야 production access를 신청할 수 있다. 사용자 계정의 생성일·개인/조직 유형을 먼저 확인한다.
- 부모·교사 계정 각각의 심사용 이메일 로그인과 실제 기능을 검토할 샘플 데이터.
- Android 실기기 또는 테스트 기기, iPhone 실기기. 카카오 인앱 브라우저, 앱 미설치/설치 상태의 같은 공유 링크, 로그인 뒤 복귀를 모두 시험한다.

## 작업 순서와 담당 제안

담당은 이 계획을 실행할 때의 제안이다. 실제 브랜치와 작업량에 맞춰 바꿀 수 있다.

| 단계 | 작업 | 주 담당 제안 | 완료 기준 |
| --- | --- | --- | --- |
| 0. 웹 선행 | 위 “포장 전에 웹에서 먼저” 4개 미완료 항목, 데모 계정, web-only PWA 정상 동작 | Codex: 코드 구현(1회차 작업 진행 중) / Claude: 결정·리뷰·병합·콘솔 안내 / 사용자: 업무 규칙·데모 데이터 결정 | 웹 실기기 체크리스트 통과 |
| 1. 앱 골격 | 패키지 구조·`webDir`·Capacitor iOS/Android 프로젝트, 고정 Bundle ID, 자산·앱 아이콘/스플래시 복사 | Codex: Capacitor·네이티브 프로젝트 / Antigravity: 아이콘·화면 시각 점검 / 사용자: ID·이름·계정 선택 | 새 설치에서 앱 내장 화면이 뜨고 Supabase에 연결 |
| 2. 인증 | 시스템 브라우저, Supabase URL allow-list, 딥링크 콜백, Apple 로그인, 이메일 링크 복귀 | Codex: `index.html` 인증 흐름·Capacitor 플러그인·링크 설정 / Claude: 결정·리뷰·병합·콘솔 안내 / 사용자: Apple·Google·Supabase 콘솔 권한 | Kakao·Google·Apple·이메일별 로그인/로그아웃/재설정 실기기 확인 |
| 3. 공유·플랫폼 | AASA, `assetlinks.json`, `.nojekyll` 게시, Kakao iOS/Android 등록, 부모 링크 라우팅, PWA UI·SW 끄기 | Codex: 앱 링크·네이티브 설정 / Antigravity: iOS·Android 화면 및 공유 UX 점검 / 사용자: 콘솔 등록·도메인 게시 | 앱 설치 여부에 따라 동일 링크가 앱 또는 웹을 열고 카카오 공유 카드가 연결됨 |
| 4. 심사 대응 | 부모가 쓸 최소 기능 + 푸시 한 종류, 개인정보/권한 문구, 계정 삭제와 데모 데이터, 4.2 사용자 경험 점검 | Codex: 범위 기능 구현 / Antigravity: 앱 사용성 검토 / Claude: 리뷰·결정 정리 / 사용자: 알림 내용·개인정보 정책 승인 | 앱 핵심 효용을 보여주는 테스트 시나리오와 리뷰 계정 준비 |
| 5. 배포 준비 | iOS TestFlight, Android 비공개 테스트 12명/14일(해당 계정이면), 목록·스크린샷·정책 답변, 스토어 제출 | Codex: 빌드와 배포 체크리스트 / 사용자: 개발자 계정·테스터·최종 제출 승인 | 양쪽 실기기 테스트 통과, 앱 심사 제출 자료 완성 |

푸시를 첫 앱에 넣으면 인증·부모 연결 기능과 함께 검증해야 하므로, 푸시 범위 결정을 0단계에서 끝낸다. 사용자에게 제공하는 실제 스토어 제출은 준비와 검토를 마친 뒤 별도 승인받는 단계로 둔다.

## 확인 필요 목록

- Apple Developer 계정이 개인/조직 중 어느 유형인지, 이미 등록되어 있는지, Seller Name으로 어떤 이름을 쓸 수 있는지.
- 최종 Bundle ID가 Apple Developer 계정에 등록 가능한지, Google Play에서 패키지 이름으로 이미 쓰이지 않았는지.
- 현재 Google Play 계정의 생성일과 계정 유형에 12명/14일 비공개 테스트 요구가 적용되는지.
- 현재 GitHub Pages의 실제 게시 소스와 `.well-known` 파일의 공개 URL·HTTPS·Content-Type·리다이렉트 여부.
- Capacitor 앱에서 현재 Kakao JavaScript SDK 2.7.2의 로그인/카카오톡 공유가 양쪽 실기기에서 정상인지, 네이티브 SDK나 플러그인이 필요한지.
- Apple 로그인에서 기존 Kakao·Google·이메일 계정과 같은 사람을 어떤 규칙으로 연결할지. Apple 비공개 릴레이 메일로 계정 중복 가능성이 있는지.
- 실제 Capacitor hostname/URL scheme, Supabase OAuth callback과 PKCE 세션 복구, 이메일 링크가 iOS 메일 앱과 Android 메일 앱에서 이어지는지.
- Xcode, Android Studio, Node의 실제 설치·버전 상태. 위 준비 상태는 CONTEXT.md 기록이라 작업 시작 때 재확인한다.
- 푸시를 이용하려면 APNs 및 Android push provider를 무엇으로 연결할지, 기존 Supabase/앱 구조와 맞는 구현이 있는지.
- 4.2 대응용 부모 화면·푸시만으로 앱이 충분한 사용성을 보여주는지. 이는 공식 심사 예측이 아니므로 테스트 빌드를 검토한 뒤 판단한다.

## 공식 문서 출처

공식 사이트에서 2026-12-01 확인. 가격·정책·도구 버전은 실제 가입/제출 시점에 다시 확인한다.

- Capacitor 기존 웹 프로젝트 설치, `webDir`, `npx cap sync`: https://capacitorjs.com/docs/getting-started
- Capacitor 앱 배포와 실시간 업데이트: https://capacitorjs.com/docs/guides/deploying-updates
- Capacitor 시스템 브라우저 플러그인: https://capacitorjs.com/docs/apis/browser
- Capacitor 딥링크·`appUrlOpen`: https://capacitorjs.com/docs/guides/deep-links
- Apple App Review Guidelines 2.5.2, 4.2, 4.8, 계정 삭제·데모 계정: https://developer.apple.com/app-store/review/guidelines/
- Google OAuth 임베디드 웹뷰 제한: https://developers.google.com/identity/protocols/oauth2/policies
- Supabase Redirect URLs 및 모바일 딥링크: https://supabase.com/docs/guides/auth/redirect-urls
- Supabase Apple 로그인 설정과 플랫폼별 유의점: https://supabase.com/docs/guides/auth/social-sign-in/auth-apple
- Supabase 네이티브 모바일 딥링크 예제: https://supabase.com/docs/guides/auth/native-mobile-deep-linking?os=android&platform=flutter
- Apple Associated Domains와 AASA: https://developer.apple.com/documentation/xcode/supporting-associated-domains
- Android App Links 개요: https://developer.android.com/training/app-links/about
- Android `assetlinks.json` 게시 위치·서명 지문: https://developer.android.com/training/app-links/configure-assetlinks
- Kakao 앱 플랫폼 설정(iOS Bundle ID, Android package/key hash): https://developers.kakao.com/docs/en/app-setting/app
- Kakao 플랫폼 키와 JS 도메인·Product Link 설정: https://developers.kakao.com/docs/en/getting-started/app-key-migration
- GitHub Pages의 Jekyll 기본 제외 규칙: https://docs.github.com/en/pages/setting-up-a-github-pages-site-with-jekyll/about-github-pages-and-jekyll
- GitHub Pages `.nojekyll` 게시 방법: https://docs.github.com/en/pages/getting-started-with-github-pages/creating-a-github-pages-site
- Apple Developer Program 등록비: https://developer.apple.com/help/account/membership/program-enrollment
- Apple 개인/조직 등록과 App Store 판매자 이름: https://developer.apple.com/programs/enroll/
- App Store Connect Bundle ID 변경 제한: https://developer.apple.com/documentation/xcode/changing-the-bundle-identifier
- Android application ID와 앱 식별: https://developer.android.com/build/configure-app-module
- Google Play Console 1회 등록비: https://support.google.com/googleplay/android-developer/answer/6112435
- Google 신규 개인 계정의 비공개 테스트 요건: https://support.google.com/googleplay/android-developer/answer/14151465
- Google Play 기기·네트워크 악용 정책(업데이트/실행 코드): https://support.google.com/googleplay/android-developer/answer/16559646
