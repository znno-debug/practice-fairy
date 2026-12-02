# CONTEXT — 레슨요정 (Lesson Fairy) · 옛 이름 연습요정

> **최종 갱신**: 2026-12-02 (분석 탭 추가·마이 연습실 숨김) · `sw.js` 캐시 `fairy-cache-v51`
> **한 줄 요약**: 음악 1:1 레슨 선생님용 출결·수강료·레슨노트 관리 + 수강생 연습일지 PWA. 학부모에게는 카카오톡 카드로 1:1 리포트(`share.html`)를 보냄.
> **현재 단계**: 기능 시제품 완성, Supabase Auth 연동, GitHub Pages 배포 완료. 지금은 **카카오 공유 마무리와 모바일 다듬기** 단계.
> 이 문서는 작업 시작 전에 가장 먼저 읽고, 작업이 끝나면 곧바로 갱신한다(→ `CLAUDE.md` / `GEMINI.md` / `AGENTS.md`, 세 파일 같은 내용).

---

## 1. 인프라 / 환경

| 항목 | 값 | 소스 위치 |
| :--- | :--- | :--- |
| 배포 (GitHub Pages) | `https://lessonfairy.kr/` (2026-11-30부터, 옛 `https://znno-debug.github.io/practice-fairy/`는 자동 이동, HTTPS 강제) | `index.html` `buildShareReportUrl()`, `sendKakaoReportCard()` |
| Supabase 프로젝트 | **서울** `https://hpuodvlkkbfvewzlswpo.supabase.co` (`lessonfairy`, `ap-northeast-2`, Free, 12-02 전환). 옛 뭄바이 `zpfcocrqvmrotuiwpkru`(`practice-fairy`)는 2주 보관 후 삭제 예정 (Auth + PostgreSQL + JS SDK v2, 공개 키 `sb_publishable_`) | `index.html` (`SUPABASE_URL`, `SUPABASE_ANON_KEY`), `share.html` |
| Supabase 테이블 (7개 + 공유 2개) | `fairy_teacher_profile_v1`, `fairy_students_v1`, `fairy_lessons_v1`, `fairy_notes_v1`, `fairy_practice_v1`, `fairy_questions_v1`, `fairy_sessions_v1`, `fairy_shared_reports_v1`, `fairy_parent_links_v1` | `supabase_schema.sql`, `index.html:1950~` (LocalStorage 키와 같은 이름) |
| 카카오 개발자센터 | 앱 ID `1659300`, JS SDK `2.7.2`, `KAKAO_JS_KEY`는 `index.html:1933` | `index.html:25`, `:1933` |
| PWA | `sw.js` (현재 `fairy-cache-v51`), `manifest.json`, `icons/`, 루트 `icon-512.png` | |
| 로컬 테스트 서버 | `python3 server.py` → `http://localhost:8080` (같은 Wi-Fi 기기용 IP 자동 표시) | `server.py` |
| 기술 스택 | HTML5 + Vanilla JS + Tailwind CSS(v3.4.19, 미리 만든 `tailwind.css`) + Supabase + Web Audio API(체크 효과음만) + Service Worker + LocalStorage | |

## 2. 파일 구성

| 파일 | 역할 | 비고 |
| :--- | :--- | :--- |
| `index.html` (~7,100줄) | 메인 앱: 수업 캘린더, 레슨 노트, 수강생 관리, 분석(12-02), 마이 연습실(숨김), Auth 화면(`#auth-overlay`), PWA 설치 UI | 모든 로직이 이 파일 하나에 들어 있음 |
| `share.html` | 학부모/성인 수강생용 1:1 리포트(`?id=`) 및 학생별 고정 실시간 현황(`?p=`). 로그인 없이 전용 RPC로 열람 | `?p=<token>`은 `get_parent_student_status` RPC 실시간 조회, `?id=`는 `get_shared_report` RPC 조회 |
| `privacy.html` | 개인정보처리방침 및 서비스 이용약관 페이지 | 로그인 화면(`#auth-overlay`) 및 선생님 프로필 모달에서 연결 (스토어 심사 필수) |
| `sw.js` | 서비스 워커. HTML은 네트워크 우선, `/icons/`는 캐시 우선 | **HTML 수정 시 버전 +1 필수** |
| `manifest.json` | PWA 매니페스트 (상대 경로) | |
| `tailwind.css` + `tailwind.config.js` + `tailwind.input.css` + `package.json` | 화면 스타일. HTML 3개가 `tailwind.css?v=1`을 읽음(예전 CDN 대체, 12-01) | **HTML에서 클래스를 바꾸면 `npm run build:css`로 다시 만들기**(처음 한 번 `npm install`, `node_modules/`는 커밋 안 함) |
| `supabase_schema.sql` | 7개 테이블 + RLS 정책 SQL | **핵심 자산, 삭제 금지**. ⚠️ 4장 참고 |
| `build_icons.py` + `icons/` | PWA·파비콘 아이콘 생성 스크립트와 결과물 | **핵심 자산, 삭제 금지** |
| `icon-512.png` (루트) | 예전 카카오 카드 썸네일 (지금은 미사용, 예전 카드 표시용으로 보관) | 512×512 |
| `kakao-card.png` (루트) | 카카오 피드 카드 이미지 (`imageUrl`) | 800×400, 원본 `docs/assets/kakao_card.html` |
| `server.py` | 로컬 테스트 서버 | |
| `README.md` | 기능 소개 (11-06 기준이라 일부 내용이 예전 상태) | |
| `docs/social_login_setup.md` | 카카오·구글 소셜 로그인 웹 콘솔 설정 가이드 (카카오 개발자센터 / Google Cloud / Supabase) | 콘솔 설정이 바뀌면 함께 갱신 |
| `docs/email_verification_setup.md` | 이메일 6자리 인증번호 켜기 (Supabase SMTP → 메일 문구 → Confirm email) | Supabase 메일 설정이 바뀌면 함께 갱신 |
| `docs/sql/` | 운영 DB에 따로 실행할 변경 SQL (날짜별). 내용은 `supabase_schema.sql`에도 반영 | 실행했으면 변경 이력에 기록 |
| `docs/backup/` | DB 정기 백업 스크립트(`backup_db.sh`)와 설명·복원 메모(`README.md`). 백업 파일 자체는 `~/레슨요정-DB백업/`(개인정보라 저장소 밖) | 운영 DB 주소가 바뀌면 스크립트 HOST·USER도 갱신 |
| `docs/seoul_migration/` | 서울 이전 아침 체크리스트(`README.md`), DB 복사 스크립트(`migrate_db.sh`, 시험 실행 `--dry-run`), 옛 프로젝트 메일 문구 원본(`email_templates_exact.md`) | 이전 끝나면 '완료' 표시 |
| `docs/prompts/` | 다음 세션에 붙여 넣을 작업 지시문 (`parent_link_phase1.md`: 학부모 연결 0~1단계(완료), **`orca_batch1_prelaunch.md`: Orca 1회차 — Claude 코디네이터·Codex 구현·안티그래비티 QA로 출시 전 웹 마무리**) | 작업이 끝나면 해당 지시문을 지우거나 '완료' 표시 |
| `docs/app_packaging_plan.md` | 2회차 앱 포장(Capacitor) 설계도: 로그인 복귀 재설계, Apple 로그인, 유니버설 링크, 카카오 플랫폼, 4.2 대비, 사용자 결정 목록, 바꿀 위치(main 행 번호) | Codex 작성·Claude 리뷰(12-01). 2회차 지시문의 바탕 |
| `docs/qa/` | 안티그래비티 QA 보고서(`YYYY-MM-DD_*.md`)와 스크린샷(`img/`) | 코드 수정 없이 보고만 |
| `docs/handover_notes.md` | 예전 인수인계 문서 (설문 원본 수치·셀링 포인트·결정 이력) | 보관용. 현재 상태는 이 문서(`CONTEXT.md`)가 기준이며, 이 파일은 갱신하지 않음 |

## 3. 핵심 결정 사항 (요약)

- **리포트 링크에 데이터를 담는 방식**: 서버 비용 없이 학부모가 앱 설치·가입 없이 카톡에서 바로 열람.
- **5대 출결 체계**: `출석`(-1), `당일취소`(-1, 규정 차감), `결석`(0, 보강 필요), `순연`(0, 미리 연기), `보강`(-1).
- **수강료 골든타임**: 잔여 0~1회가 되면 모달이 뜨고 입금 계좌가 들어간 안내문을 자동 완성한 뒤 Web Share API로 공유(`executeShareKakaoTuition`).
- **보강 대기 위젯**: 결석 학생만 모아서 보강 일정을 잡게 함.
- **포지셔닝 피봇 (11-13)**: "출결 장부 앱"에서 **"수강료 누락을 막고 재등록률을 올리는 레슨 프로페셔널 패키지"**로 전환. 초기에는 유료화를 미루고 무료 배포로 사용자를 붙잡는다.
- **소셜 로그인 (11-24)**: 카카오·구글 로그인은 Supabase OAuth(`signInWithOAuth`)로 처리. 버튼은 `index.html`의 `OAUTH_PROVIDERS` 배열에서 자동 생성되며, 공통 핸들러는 `handleOAuthLogin(provider)`. Apple은 주석 처리된 한 줄로 대기 중. 돌아온 뒤에는 기존 `initSupabaseClient()` → `onAuthSessionEstablished()` 흐름을 그대로 사용.
- **멀티유저 (11-20)**: Supabase Auth 이메일/비밀번호 로그인. 7개 테이블을 `user_id` 기준으로 동기화하고, 유저별 PK 네임스페이스 적용.
- **카카오 공유 일원화 (11-20, `172b641`)**: 레슨 리포트 공유는 모두 `sendKakaoReportCard(noteId)` 하나로 처리(피드 카드 + `[레슨 리포트 상세보기]` 버튼, 링크는 GitHub Pages 절대경로).
- **학부모 고정 링크 1단계 (11-27)**: (B)안 확정 — `fairy_parent_links_v1` 테이블(3단계 확장용 `parent_user_id` 포함, anon 차단)과 화이트리스트 `SECURITY DEFINER` RPC `get_parent_student_status(p_token)`으로 실시간 조회. `index.html` 수강생 관리에서 생성·복사·카톡 카드(`sendKakaoParentLinkCard`)·켜기/끄기·재발급·학생 삭제 연동, `share.html?p=<token>`으로 열람.
- 시장 검증 (N=14, 뮬 설문): 10명 이하 소규모 레슨 78.6%, 횟수권 64.3%, 카톡 전달 64.3%, 관리 앱 지출 0%, 문제를 겪은 응답자 100%가 수강료 누락/안내 시점 놓침을 경험.

## 4. 코드와 문서를 대조하며 찾은 점 (주의)

1. **`supabase_schema.sql` 최신화 완료 (2026-11-23)**: 1~7번 테이블 `user_id UUID` 컬럼 및 `auth.uid() = user_id` RLS 정책, 8번 테이블(`fairy_shared_reports_v1`) 비로그인 학부모 열람(`SELECT`) + 작성자 쓰기 RLS 정책을 반영했습니다. Supabase SQL Editor에서 최신 SQL을 한 번 실행해 운영 DB와 맞춰 주세요.
2. **Kakao 공유 일원화는 코드상으로 끝난 상태입니다.** `Kakao.Share.sendDefault` 호출은 `sendKakaoReportCard()` 안 한 곳뿐이고, onclick 호출부는 두 곳(`index.html:1877` 공유 모달, `:3865` 노트 카드 하단)이며 둘 다 이 함수를 씁니다. 남은 것은 **실기기 검증**입니다.
3. 카카오 피드 카드는 `imageWidth: 800, imageHeight: 400`으로 선언했지만 실제 `icon-512.png`는 512×512입니다. 카드에서 이미지가 잘리거나 늘어나 보이면 800×400 썸네일을 따로 만드는 것을 검토하세요.
4. 수강료 골든타임 공유(`executeShareKakaoTuition`)는 Kakao SDK가 아니라 `navigator.share`(텍스트 공유)를 씁니다. 의도된 방식이며 통합 대상이 아닙니다.
5. `docs/handover_notes.md`에 적힌 내용 중 예전 정보: 캐시 버전(v3/v9 → 실제 v15), 작업 폴더 경로(`클로드작업/practice-fairy` → 실제 `test_1104`), 다음 할 일 중 "호스팅 배포"(이미 GitHub Pages로 완료).
6. **공유 리포트 전체 조회 문제 — 해결 완료 (2026-11-27)**: `fairy_shared_reports_v1` 읽기 정책이 `USING (true)`라 anon 키로 모든 리포트(학생 이름·노트·입금 계좌)를 목록 조회할 수 있었음(3건 조회 확인). 조치: anon 직접 조회 차단 + id가 정확히 일치하는 1건만 주는 `get_shared_report(p_id)` RPC(운영 DB 실행 완료, `docs/sql/2026-11-27_shared_report_lockdown.sql`), `share.html`은 RPC로만 조회, 새 링크 id는 `r_` + SHA-256(선생님 계정 전체 ID + 노트 id) 32자리(`toShareReportId`). 검증: anon 목록 조회 → `401 permission denied`, 기존 링크 2건 RPC로 열림, 없는 id는 `null`. 남은 참고: 예전 형식 링크 3건(`3752f7d5_n1`, `3752f7d5_n2`, `8dc4777d_n1`, 모두 테스트 데이터)은 앞 8자리를 아는 사람이 번호를 바꿔 볼 수 있는 형식이라, 정식 출시 전 지우는 것을 권장. → **12-01 삭제 완료**(사용자 승인, 백업 `2026-12-01_1953` 후 `docs/sql/2026-12-01_delete_legacy_report_links.sql` 실행, 3줄 삭제·남은 리포트는 새 형식 1건).

## 5. 남은 마무리 작업

- [x] **① 카카오 공유 최종 검증**: `fairy_shared_reports_v1` 단축 URL(`share.html?id=...`) 전환 및 `share.html` Supabase REST 조회 연동 완료(캐시 `v17`). (2026-11-25 확인: `fairy_shared_reports_v1` 테이블과 `delete_my_account` RPC 모두 운영 DB에 있음 → SQL 실행 완료). 남은 것: 실기기 카톡에서 두 진입점(공유 모달, 노트 카드 하단)으로 카드가 정상 발송되고 `[레슨 리포트 상세보기]` 버튼이 열리는지 확인. **2026-11-25 실기기 결과: 카드 발송은 됨, [상세보기] 버튼 클릭 안 됨.** `share.html?id=` 페이지 자체는 정상 열림(브라우저 확인) → 카카오 개발자센터의 링크 도메인 등록 문제로 추정. 확인할 곳: [앱] > [제품 링크 관리] > [웹 도메인](예전 콘솔은 [플랫폼] > [Web] > 사이트 도메인)에 `https://znno-debug.github.io` 등록. 등록 후에도 안 되면 오류 문구 캡처 필요. 예비안: 카드 대신 링크 문자 공유(도메인 등록 불필요). → **2026-11-25 원인 확인·조치**: [앱 설정] > [제품 링크 관리] > [웹 도메인]이 비어 있었음 → `https://znno-debug.github.io`(기본) 등록 완료(어사이드). **같은 날 실기기에서 [상세보기] 열림 성공 확인 → ① 완료.**
- [x] **② 카카오 개발자센터 앱(ID `1659300`) 기본 정보에 앱 아이콘 등록** (2026-11-24 `icons/icon-192.png`로 등록 완료) (사용자가 웹 콘솔에서 직접 진행. 플랫폼 > Web 사이트 도메인에 `https://znno-debug.github.io`가 등록되어 있는지도 함께 확인).
- [x] **③ 모바일(폭 ≤ 430px) 상단 헤더 반응형 다듬기**: `index.html:143` `<header>` 내 중복된 선생님 프로필 버튼(`#header-teacher-img`/`#header-teacher-name` ID 중복 포함)을 제거하고 모바일 패딩/간격을 컴팩트하게 정리. `sw.js` 캐시 `v18` 상향 완료.
- [x] (추가) `supabase_schema.sql`을 실제 운영 스키마(`user_id` + RLS)에 맞게 갱신 (4장 1번).
- [x] (추가) `README.md` 최신화 (Supabase Auth, 5대 출결, 카카오 카드 공유, 배포 URL).

- [x] **④ 소셜 로그인 콘솔 설정** (2026-11-24 완료): 카카오(로그인 ON, Redirect URI, 닉네임 필수·사진 선택, Client Secret), Google(프로덕션 게시, 웹 클라이언트), Supabase(Kakao·Google ON, Kakao "Allow users without an email" ON, Site URL·Redirect URLs). 로컬(localhost) Redirect URL은 미등록.
- [x] **⑤ 카카오 로그인 KOE205 해결** (2026-11-24 완료, 코드 수정 없음): 앱 기본 정보에 아이콘(`icons/icon-192.png`)·대표 도메인(`https://znno-debug.github.io`) 등록 → 카카오비즈니스 통합 약관 동의(필수만) → **개인 개발자 비즈 앱 전환**(목적: 이메일 필수 동의) → 동의항목 이메일 **선택 동의**(목적: 회원 식별 및 계정 안내). 닉네임 필수·사진 선택 유지, Supabase "Allow users without an email" ON 유지. iPhone Safari에서 카카오 로그인 성공 확인. (앱 아이콘 등록으로 ② 작업도 처리됨 — 카톡 공유 카드 표시 확인 필요)
- [x] **⑥ 소셜 로그인 남은 실기기 테스트** (12-02 완료: 계정 전환·카톡 인앱·구글 로그인 통과. 탈퇴 확인창·뒤로 가기는 이전 확인분): 구글 로그인, 로그아웃→다른 계정 로그인 시 데이터 분리, 같은 이메일 계정 합쳐짐 여부(Supabase Users의 Providers 열), 탈퇴 확인창 표시, 뒤로 가기 버튼 복구(v26), 카카오톡 인앱 브라우저.
- [x] **⑦ 이메일 인증번호 켜기** (2026-11-25 완료): Brevo SMTP(`smtp-relay.brevo.com:587`, 발신자 인증된 Gmail 주소, 이름 `연습요정`) 연결 → Confirm signup 메일을 `{{ .Token }}` 문구로 변경 → Confirm email ON(`mailer_autoconfirm: false`). 실제 가입 테스트(`+test2`)에서 인증 메일 발송 확인.
- [x] **⑨ 인증 메일 품질**: 인증번호 길이는 2026-11-25 6자리로 변경 완료(Email OTP Length 6). 남은 문제: 메일이 스팸함으로 감(Gmail 발신 → Brevo가 brevosend.com 주소로 바꿔 보냄). 근본 해결은 자체 도메인 구매 + Brevo 도메인 인증. → **2026-11-30 해결 작업 완료**: 자체 도메인 `lessonfairy.kr` Brevo 인증(DKIM·DMARC), 발신 주소 `no-reply@lessonfairy.kr`. 12-01 네이버 받은메일함 도착·SPF·DKIM(d=lessonfairy.kr)·DMARC 모두 pass 확인
- [x] **⑧ 가입 화면 2차 개선** (2026-11-25 완료, v31): 탭 제거 → 첫 화면은 카카오·Google '시작하기' + 이메일 로그인, 회원가입·비밀번호 찾기·인증은 뒤로 가기가 있는 하위 화면. 새 비밀번호 8자+영문+숫자, 확인 칸, 보기 버튼, 실시간 안내. 최근 로그인 방법 배지(`fairy_last_login_method_v1`).
- [ ] **⑩ 학부모 연결: 링크 + 앱 이원 운영 (2026-11-27 방향 확정)**: 배경은 워킹맘 교수님 피드백("여러 수업의 남은 횟수·납부 시점을 엄마가 알 수 없고, 선생님도 물어보면 그제서야 셈"). GPS·QR 출석은 1:1 레슨에 맞지 않아 **하지 않기로 결정**(도착 ≠ 차감, 미성년자 위치정보 부담). 학생 가입보다 **학부모 가입**이 우선(보호자가 직접 동의 → 만 14세 미만 문제 해결). 앱스토어 앱 기준. 원칙: **데이터는 하나, 보는 창은 두 개**(링크=가입 없이 이 수업의 현재 상태 / 앱=여러 선생님 수업 한 화면 + 푸시 알림), 링크를 일부러 불편하게 만들지 않음, 링크에서 앱 설치 시 자동 연결.
  - [x] 0단계: 공유 리포트 보안 수정 (4장 6번) — **완료** (2026-11-27, v35)
  - [x] 1단계: 학생별 고정 학부모 링크 — **완료**(11-27, 선생님이 카톡 공유로 실제 확인). 코드·SQL 구현 완료 (2026-11-27, v36, `docs/sql/2026-11-27_parent_links.sql`). 2026-11-27 운영 DB에 SQL 실행 완료(Success), 배포 완료. **실계정 테스트(11-27) 결과: 링크가 열리지 않음** — 원인은 기존 동기화 버그. 클라우드 학생·수업·노트에 옛 ID(`s1`)와 새 ID(`<uid8>_s1`)가 함께 있어, 저장 때 같은 ID가 한 번에 두 번 올라가 upsert가 매번 실패(21000 `ON CONFLICT DO UPDATE command cannot affect row a second time`). 그래서 새 학생이 클라우드에 없고 RPC는 null. (1)(2) 코드 수정 완료(v37): `dedupeCloudRowsByLocalId`(불러올 때 같은 항목은 최신 저장본 1개만), `dedupeRowsByKey`(업로드 직전 같은 ID 1개만), 링크 생성 전 동기화 실패 시 링크를 만들지 않고 안내. (4) 어사이드 재테스트 통과(11-27, 0~9단계 전부 성공). (3) 클라우드 옛 ID 중복 줄 정리 완료(11-27, 6개 테이블 24줄, `fairy_backup` 스키마에 백업). 선생님 프로필 옛 `default` 행도 백업(`fairy_backup.teacher_profile_legacy_20261127`) 후 삭제 완료(11-27, 남은 행 1개). 선생님 프로필 재입력 완료·어사이드 확인(11-27: 앱 헤더와 클라우드 행 일치, 계정 행 1개).
  - [ ] 2단계: 앱 포장(Capacitor 등 기존 HTML/JS 재사용) + Apple 로그인 + 유니버설 링크(앱 있으면 앱, 없으면 웹)
    - **포장 전에 웹에서 먼저 (12-01 점검)**: ~~① Tailwind CDN을 정적 CSS로 바꾸기~~(12-01 완료, v45) ~~② ⑪ 날짜 결정 2개~~(12-01 구현, v46) ~~③ ⑥ 남은 실기기 테스트~~(12-02 완료: 계정 전환 어사이드 통과, 카톡 인앱 실기기 통과, iPhone 시뮬레이터 로그인·회원가입 화면 정상) ~~④ 4장 6번 옛 형식 리포트 링크 3건 삭제~~(12-01 완료) ⑤ 심사용 데모 계정(이메일 로그인, 데이터 채움 — **사용자가 v46 배포 뒤 직접 가입**, 로그인 정보는 비밀번호 관리자에 보관). 설계도: `docs/app_packaging_plan.md`
    - **포장 단계에서 바뀌는 것**: 로그인 복귀 주소가 `window.location.origin` 기준(`index.html` 2647·2780·2949·2977·3018행) → 앱에서는 `capacitor://localhost`라 못 돌아옴. Google은 앱 내부 웹뷰 로그인을 막으므로 시스템 브라우저 + 딥링크로 복귀, Supabase Redirect URLs 추가. Apple 로그인 필수(카카오·구글이 있어서, 심사 규정 4.8). 웹사이트를 감싸기만 하면 반려 위험(4.2) → 푸시 알림(4단계) 일부 앞당기기 검토. 파일은 앱 안에 담는 방식 권장(사이트를 불러오는 방식은 반려 위험). 앱 안에서는 서비스 워커·설치 배너 끄기. `buildParentLinkUrl`의 localhost 미리보기 분기가 앱(`localhost`)에서 잘못 걸리지 않게 확인. 유니버설 링크용 `.well-known/apple-app-site-association`·`assetlinks.json`(GitHub Pages는 점으로 시작하는 폴더를 빼므로 `.nojekyll` 등 필요). 카카오 콘솔에 iOS·Android 플랫폼(번들 ID) 등록
    - **준비물(사용자)**: Xcode 설치 필요(지금 맥은 Command Line Tools만, Android Studio·Node 있음). Apple Developer 연 $99(개인 등록 시 스토어 판매자명이 본명), Google Play $25 1회(2023-11 이후 만든 개인 계정은 테스터 12명이 14일 연속 비공개 테스트해야 정식 출시). 번들 ID(예: `kr.lessonfairy.app`)는 나중에 못 바꾸니 먼저 확정
  - [ ] 3단계: 학부모 계정·아이 프로필·여러 선생님 수업 연결(읽기 전용 권한, 선생님이 공개 항목 선택)
  - [ ] 4단계: 푸시 알림(수업 완료·납부 미리 알림·보강), 선생님 카톡 공유와 중복 방지, 연결 해제
- [ ] (iOS 출시 시) Apple 로그인: `OAUTH_PROVIDERS`의 `apple` 줄 주석 해제 + Apple Developer/Supabase 설정.
- [x] **⑪ '오늘'을 실제 날짜로 바꾼 뒤 남은 날짜 관련 결정 (2026-11-27, v38)**:
  - **12-01 사용자 결정(Orca 1회차, 모두 추천안)**: ① '오늘 총 누적'은 오늘(한국 날짜) 기록만, 타임라인은 날짜별로 묶어 최근 7일 ② 예시 데이터는 처음 만드는 순간의 한국 날짜로 옮김(기존 계정 데이터는 그대로) ③ 학부모 '다음 수업'은 한국 날짜 오늘 이후 '예정'만(운영 DB SQL 실행 필요, 승인 후) ④ 옛 시각 보정 안 함 → **12-01 구현·운영 DB 반영 완료(v46)**
  - [x] 학생 마이 연습실 '오늘 총 누적 연습량'·타임라인이 날짜 구분 없이 **모든 날의 연습 기록을 합침**(`renderPracticeSessionsTimeline`). 예전엔 모든 기록이 11/06이라 티가 안 났음. 오늘 것만 보일지, 날짜별로 묶어 보일지 기획 결정 필요.
  - [x] 학부모 화면 '다음 수업'(`get_parent_student_status` RPC)은 날짜와 상관없이 상태가 `예정`인 가장 이른 수업을 고름 → 지난 날짜에 처리 안 한 `예정` 수업이 '다음 수업'으로 보일 수 있음(SQL 수정 시 운영 DB 실행 필요).
  - [x] 예시 데이터는 2026-11-06 장면으로 고정(`DEMO_SEED_DATE`). 12월 이후 가입한 새 계정은 캘린더 첫 화면(이번 달)과 '오늘 예정 레슨'에 예시 수업이 안 보이고, 지난달로 넘겨야 보임. 첫인상이 아쉬우면 가입일 기준으로 예시 날짜를 옮기는 방안 검토.
  - [x] (보정 안 함으로 결정) v38 이전에 남긴 질문 시각·노트 작성 시각(`createdAt`)은 UTC로 저장돼 9시간 이르게 보임(새로 남기는 것부터 한국 시간). 필요하면 기존 값 보정.

- [x] **앱스토어 심사 대비 회원 탈퇴(`delete_my_account`) & 개인정보처리방침(`privacy.html`) 추가**: `supabase_schema.sql`에 `delete_my_account()` RPC 추가, `index.html` 로그인/프로필 모달 연결, 캐시 `v22`. (2026-11-25 실사이트 탈퇴 테스트로 RPC 동작 확인)

## 5-1. 정식 배포 전 필수 체크 (리마인드)

> 정식 배포·홍보 전에 아래를 다시 확인한다. 에이전트는 "정식 배포/출시/오픈" 이야기가 나오면 이 목록을 먼저 알린다.

- [x] **인증 메일 스팸함 문제 (2026-11-25 보류 결정)** → 2026-11-30 처리: 자체 도메인 구매 → Brevo 도메인 인증(DKIM·DMARC) → Supabase SMTP 발신 주소를 도메인 주소로 변경. 도메인을 바꾸면 앱 주소 변경에 맞춰 카카오(플랫폼 도메인·Redirect), Google(JS 원본), Supabase(Site URL·Redirect URLs)도 함께 갱신.
  - **앱 이름 '레슨요정'으로 확정 (2026-11-27)**. 검토 후보였던 레슨데이와 함께 조회: `.com`은 둘 다 이미 등록됨(lessonfairy.com은 BrandBucket 판매 목록), `lessonfairy.kr`·`.co.kr`·`.app`은 미등록(11-27 조회). 같은 이름 앱 없음. 비슷한 '레슨○○' 앱(레슨북·레슨박스·레슨타임) 있음. 아이콘에는 글자가 없어 다시 만들 필요 없음. 내부 이름(`fairy_` 테이블·저장 키, 캐시 이름)은 바꾸지 않음.
  - **이름·도메인 변경 체크리스트** (순서대로)
    - [x] 키프리스 상표 검색 (11-27, 어사이드): '레슨요정'·'레슨 요정'·'lessonfairy'·'연습요정' 0건, 'lesson fairy' 2건은 무관(루이비통 도형 상표). 9·41·42류에 같은 이름 없음. 참고: 41류에 'OO요정' 다수 등록(국어요정·자세요정 등), 9·42류에 '요정' 단독 출원 중((주)이유있는다이어트, 2026.08) → 출원 전 변리사 확인 권장
    - [x] (사용자) 도메인 구매: `lessonfairy.kr`, 가비아, 2026-11-30 등록 (whois 확인. 이날 네임서버는 아직 비어 있음)
    - [x] (에이전트) 화면에 보이는 이름 변경 (11-27, v40): `manifest.json`, `index.html`, `share.html`, `privacy.html`, `server.py`, `sw.js` 주석, 카톡 카드 이미지 `kakao-card.png` 새로 생성(카카오 이미지 캐시를 피하려고 주소에 `?v=2`), 레슨비 안내 문구, 백업 파일명, `CLAUDE.md`·`GEMINI.md`·README·docs. 마이 연습실 캐릭터 문구 중 '연습요정의 매일 응원'만 사용자 요청으로 유지('연습요정 Lv.4'는 '레슨요정 Lv.4'로 변경). 백업 파일 내부 표시값 `app: 'practice-fairy'`, 저장소 주소, `fairy_` 내부 이름은 그대로. **카카오·Google 콘솔의 앱 이름은 아직 연습요정**(아래 외부 설정 단계에서 변경)
    - [x] (어사이드, 11-30) DNS: 루트 주소 A 레코드 4개(GitHub Pages `185.199.108~111.153`) + `www` CNAME → `znno-debug.github.io`. GitHub 계정에서 도메인 소유 확인(가로채기 방지)
    - [x] (에이전트) 저장소에 `CNAME` 파일 추가, `index.html`의 고정 주소 4곳(`buildShareReportUrl`, 학부모 링크 주소, 카톡 카드 이미지 2곳)을 새 도메인으로 변경 → GitHub Pages 설정에서 HTTPS 강제 켜기 → 11-30 로컬 준비 완료(`CNAME`, 주소 4곳, 캐시 v41), **카카오 웹 도메인·Supabase Redirect URLs에 새 주소를 먼저 추가한 뒤 푸시** (새 주소에서 카카오 SDK와 소셜 로그인 복귀가 막히지 않게) → **11-30 완료**: 푸시(`0719c0c`), Let's Encrypt 인증서 발급, 어사이드로 Enforce HTTPS 켬. http·www·옛 github.io 주소 모두 `https://lessonfairy.kr`로 이동 확인
    - [x] (사용자) 외부 설정에 새 주소 **추가**(옛 주소는 당분간 유지): 카카오(앱 이름, 웹 도메인), Google(OAuth 동의 화면 앱 이름, JS 원본), Supabase(Site URL, Redirect URLs). 소셜 로그인 Redirect URI는 Supabase 주소라 변경 없음 → 11-30 어사이드: 카카오 웹 도메인·JS SDK 도메인, Supabase Redirect URLs 추가 완료. 같은 날 카카오 앱 이름·Google 브랜딩 앱 이름(프로젝트 `practice-fairy`) 레슨요정으로, Supabase Site URL `https://lessonfairy.kr/`로 변경 완료. **남은 선택 작업**: ~~카카오 대표 도메인~~(12-02 `https://lessonfairy.kr`로 변경, 앱 > 일반 > 앱 기본 정보), ~~Google 브랜딩 인증~~(12-01 완료·게시). 카카오 '제품 링크 관리 > 웹 도메인'의 기본 도메인도 12-02 `https://lessonfairy.kr`로 변경(옛 github.io는 목록에 유지)
    - [x] (어사이드, 11-30) 메일: Brevo 도메인 인증(DKIM·DMARC DNS 추가), 발신 주소를 `no-reply@lessonfairy.kr`로, 발신자 이름·인증 메일 제목·본문을 '레슨요정'으로(`docs/email_verification_setup.md`). 받는 메일 주소도 만들면 `privacy.html` 보호책임자 연락처로 사용 → Brevo 도메인 인증됨(레코드 4개 일치), 발신자 `레슨요정 <no-reply@lessonfairy.kr>` Verified(기존 Gmail 발신자는 Brevo 기본값으로 남아 있음), Supabase SMTP 발신 주소·이름 변경, Confirm signup 제목·본문 레슨요정으로. 받는 메일함은 아직 없음(보호책임자 연락처용은 별도)
    - [ ] (함께) 확인: 이메일·카카오·Google 로그인, 카톡 카드 [상세보기], 옛 `github.io` 링크가 새 주소로 넘어가는지, 인증 메일이 받은편지함으로 오는지 → 옛 주소 이동(11-30)·인증 메일 받은편지함(12-01)·**새 주소에서 휴대폰 카톡 공유(12-01, 사용자 확인)** 완료. 남은 것: Google 로그인 실기기
    - 참고: 주소가 바뀌면 기기에 저장된 데이터와 설치된 홈 화면 앱은 옛 주소에 남음 → 로그인 사용자는 클라우드에서 다시 불러오면 되지만 홈 화면 앱은 새로 설치해야 함. 실사용자가 적은 지금 바꾸는 것이 유리
- [x] **개인정보처리방침 문의처**: `privacy.html` 3장이 GitHub 저장소로만 안내됨 → 개인정보 보호책임자 이름·연락 이메일 기재. → 12-01 완료: 보호책임자 '레슨요정 운영자'(직책 표기, 사용자 결정), 문의 `help@lessonfairy.kr`. 수신은 ImprovMX 무료 전달(MX `mx1/mx2.improvmx.com`, SPF `include:spf.improvmx.com`, 별칭 `help`·`*` → 서비스 전용 Gmail). 테스트 메일 전달 성공했으나 받는 Gmail에서 **스팸함**으로 분류됨 → 12-01 받는 Gmail에 필터 `to:(lessonfairy.kr)` → '절대 스팸으로 신고하지 않음' 생성, 테스트 메일 받은편지함으로 이동
- [ ] **사업자 정보·보호책임자**: 유료화·사업자 등록 시 `privacy.html` 3장 TODO 주석 위치에 상호·대표자·사업자등록번호·연락처 기재.
- [ ] **Supabase 서버 지역 → 서울 전환 12-02 (메일 해결 완료, 옛 프로젝트 정리 남음)** (2026-11-25 확인: `ap-south-1` 인도 뭄바이, Free 플랜)**: `privacy.html` 표에 반영 완료. 사용자가 한국이라 서울(`ap-northeast-2`)보다 응답이 느림. 지역은 바꿀 수 없어 새 프로젝트를 만들어 옮겨야 하므로, **실사용자가 쌓이기 전에** 이전 여부 결정(옮기면 URL·키·카카오/구글 Redirect·SMTP 설정 모두 다시).
  - **12-02 전환 완료(메일 제외)**: 사용자가 비밀 키 입력·DB 복사 완료(계정 3·모든 테이블 개수 옛 DB와 일치), 메일 템플릿 6개 적용·글자 일치 확인, 푸시(`df7a539`, 캐시 v43). 실사이트 확인: 카카오·Google 로그인, 데이터, 기존 리포트 링크(`?id=`)·학부모 링크(`?p=`), 탈퇴 화면 통과. **❌ 인증 메일 발송 실패**: 서울 프로젝트 SMTP 로그인이 Brevo에서 거절됨(`535 5.7.8 Authentication failed`) → 이메일 가입 인증번호·비밀번호 찾기 메일이 안 나감. → **12-01 16:59 해결**: Username에 키 이름(`supabase-seoul`)이 들어가 있던 것이 원인. 어사이드가 Brevo SMTP 로그인 주소로 바꿔 넣고 사용자가 키 입력·저장 → 비밀번호 찾기 메일 약 15초 만에 네이버 받은메일함 도착, SPF·DKIM(lessonfairy.kr)·DMARC pass. 남은 것: 2주 뒤 옛 프로젝트 백업·삭제와 카카오·구글·Supabase 옛 주소 정리
  - 12-01 밤 준비 (사용자 승인, 어사이드): 서울 새 프로젝트 `lessonfairy`(`hpuodvlkkbfvewzlswpo`, Free, PG 17) 생성, 비밀 아닌 로그인 설정 복사·확인, 카카오·구글 리다이렉트 URI 추가(옛 주소 유지, 구글 브랜딩 인증 유지), 코드는 로컬 브랜치 `seoul-migration`(미푸시, 캐시 v43, 새 방식 공개 키 `sb_publishable_`). 서울 실측 요청당 약 0.06초. **남은 것(사용자 → 에이전트)**: `docs/seoul_migration/README.md` 1~7번 — 카카오·구글 Client Secret, Brevo SMTP 키 입력, 메일 템플릿 적용(SMTP 있어야 저장됨), DB 비밀번호 재설정, Postgres.app 설치 후 `migrate_db.sh` 시험·실제 실행, 그다음 푸시·실사이트 확인. **DB 복사 전에는 푸시 금지**. 옛 방식 anon 키는 2027년 초 폐지 예정(새 프로젝트 안내문)
  - 12-01 검토 결과: 이전 권장. 실측(맥, 한국): 뭄바이 DB까지 요청 1번 평소 약 0.2초, 가끔 0.4~0.8초. 서울 AWS까지 왕복은 뭄바이의 약 1/5~1/8 → 이전 후 요청당 약 0.15초 이상 단축 예상(서울 Supabase 실측은 아님). 앱은 불러오기 9개를 동시에 보내(`Promise.all`) 체감 차이는 화면 열 때·저장할 때·학부모 링크 열 때 0.2~0.5초 수준. 비용 0원(무료 플랜은 프로젝트 2개까지라 옛 프로젝트와 잠시 공존 가능)
  - 방식(권장): **통째 이사** — DB를 스키마+데이터+로그인 계정까지 복사해 계정 ID 유지 → 이미 보낸 학부모 링크(`?p=`)·리포트 링크(`?id=`) 그대로 열림, 비밀번호·카카오/구글 연결 유지. 사용자는 한 번만 다시 로그인. 대안(새로 시작+JSON 백업 복원)은 계정 ID가 바뀌어 보낸 링크가 깨짐
  - 할 일: ① (사용자) 서울 새 프로젝트 생성 ② DB 복사(맥에 Postgres 도구 설치 필요 — 지금 psql·pg_dump·brew 없음, DB 비밀번호는 사용자가 터미널에서 직접 입력) ③ 대시보드 재설정: Site URL·Redirect URLs 4개, 카카오·Google 공급자(Client Secret 재입력 — Google·Brevo 키는 다시 보기 안 될 수 있어 새로 발급), Allow users without an email, Confirm email, OTP 6자리, Brevo SMTP, 메일 템플릿(`docs/email_templates.md`), Rate Limits ④ 카카오·Google 콘솔 Redirect URI에 새 `https://<새ref>.supabase.co/auth/v1/callback` 추가(옛 주소 유지) ⑤ 코드: `index.html`·`share.html`의 `SUPABASE_URL`·`SUPABASE_ANON_KEY`, `privacy.html` 서버 위치 서울, `docs/social_login_setup.md`, 캐시 +1 ⑥ 확인: 세 가지 로그인·데이터·옛 링크·인증 메일·탈퇴 ⑦ 옛 뭄바이 프로젝트는 2주쯤 두었다가 백업 후 삭제
- [ ] **Supabase 무료 플랜 제약**: 7일간 사용이 없으면 프로젝트가 일시 정지되고 자동 백업이 없음 → **12-01 결정: 수익화 전까지 무료 플랜 유지 + 정기 백업**(Pro 안 씀). 12-01 백업 스크립트 완성: `bash docs/backup/backup_db.sh`(설명 `docs/backup/README.md`), 저장 위치 `~/레슨요정-DB백업/<날짜_시각>/`(저장소 밖, 최근 12개 보관), 권장 주 1회. 12-01 18:47 첫 실제 백업 성공(`~/레슨요정-DB백업/2026-12-01_1847`, 68KB, 데이터 표 16개, 비밀번호 키체인 저장됨 → 다음부터 입력 없이 실행). 남은 것: 주 1회 실행 습관(또는 알림) 참고: 백업은 일시 정지를 막지 못함 → 사용이 뜸한 기간(예: 앱 심사 대기)에 정지되면 대시보드에서 다시 켜기(데이터는 유지)
- [ ] **메일 마무리 (2026-12-01)**: ~~기본 템플릿 한국어로~~(12-01 완료, `docs/email_templates.md`), ~~Brevo 링크 클릭 추적 끄기~~(12-01 확인: 무료 플랜 트랜잭션 메일은 끌 수 없음, Supabase SMTP는 헤더 추가 불가 → 받은편지함 도착에 문제 없어 유지. 스팸 문제 재발 시 클릭 추적이 기본 꺼진 Resend 등으로 SMTP 교체 검토), 몇 주 안정 후 DMARC `p=none` → `p=quarantine` 검토.
- [ ] **발송 한도**: Brevo 무료 하루 300통, Supabase 인증 메일 시간당 30통(Rate Limits) → 가입 몰림 대비 확인.

## 6. 변경 이력

| 날짜 | 내용 |
| :--- | :--- |
| 2026-12-01 | **T4 로컬 브라우저 QA 및 발견 사항 7건 수정(안티그래비티)**: `http://localhost:8080`에서 휴대폰(`375×812`)·데스크톱(`1280×800`) 17개 화면(로그인/하위 화면, 4개 탭, 6종 모달, `privacy.html`, 실제 학부모 고정 링크 `share.html?p=...`) 점검 → 보고서 `docs/qa/2026-12-01_batch1_qa.md`(막힘 0·불편 1·사소 6, 콘솔/네트워크 오류 0, 기존 계정 11월 예시 데이터 보존 정상). 이어서 사용자 요청으로 7건 모두 수정: ① 회원가입 하위 화면 상단 로고·배지 잘림(`#auth-overlay` `items-start` + 카드 `my-auto`) ②~⑤ 375px 줄바꿈 4건(`#calendar-view-badge`, 노트 과제 `연습:/루틴:`, 마이 연습실 질문 카테고리 칩·`selectQuestionCategory`, 수강료 골든타임 모달 학생 이름·과목 배지에 `shrink-0`/`whitespace-nowrap`/`flex-wrap` 보강) ⑥ `privacy.html` `#privacy`·`#terms` 고정 헤더 여백(`scroll-mt-20`) 및 외부 스크립트 안내에서 로컬 전환된 `Tailwind CSS` 문구 정리 ⑦ 첫 방문 후 새로고침·OAuth 복귀 시에도 새 계정 시드 리베이스가 유지되도록 `fairy_fresh_demo_seed_v1` 플래그 보완(`markDemoSeedModified`). `npm run build:css`로 `tailwind.css` 재빌드, 캐시 `v47` |
| 2026-12-01 | **Codex를 OpenAI API 키 로그인으로 전환**(사용자가 직접 `codex login --with-api-key` 실행, 학교에서 받은 $80 크레딧, 12-04 금요일 발표 전까지 사용 예정). 확인: `codex login status` API key, Orca 계정 화면도 api-key, 짧은 실제 요청 응답 OK(가장 짧은 요청도 약 1.5만 토큰). 사용자가 `~/.npm` 권한 복구(`sudo chown`), Orca 레슨요정 설정 스크립트 `npm install` 저장(새 작업 공간마다 실행). 1회차 지시문 역할 재분배: Codex가 T1 날짜 수정 + T5 앱 포장 계획서(부록 C)를 동시에, Claude는 결정·리뷰·T3 SQL·병합 |
| 2026-12-01 | **Orca 3에이전트 협업 준비**: Codex용 `AGENTS.md` 추가(CLAUDE·GEMINI와 같은 내용), 규칙 5를 세 파일 동기화로, 규칙 6(여러 에이전트 작업: `index.html` 한 번에 한 명, `CONTEXT.md`·`sw.js`·병합·푸시는 코디네이터만, 운영 DB·푸시는 사용자 승인 + 사전 백업, 비밀번호는 사용자) 추가. 1회차 지시문 `docs/prompts/orca_batch1_prelaunch.md`: 사용자 결정 4개(⑪) → Codex T1 날짜 수정(작업 공간 `date-fixes`) → Claude 리뷰·병합 → 안티그래비티 T4 로컬 QA → 마무리·푸시 승인. Claude는 그사이 T3 옛 링크 삭제 SQL(T5 계획서는 이후 Codex로 이동). 참고: 이 맥에 `agy`(안티그래비티 CLI)가 PATH에 없어 Orca 워커가 안 열리면 안티그래비티 앱에 부록 B를 붙여 넣는 방식. Codex는 무료 플랜 |
| 2026-12-01 | **첫 실제 DB 백업**(사용자가 터미널에서 비밀번호 입력, 키체인 저장): `~/레슨요정-DB백업/2026-12-01_1847`, 68KB. 계정 3·학생 11·수업 17·노트 8·연습 12·질문 11·연습기록 8·리포트 4·학부모 링크 1·선생님 프로필 3, `fairy_backup` 7개 표 포함(서울 이전 때 개수와 일치). 파일은 나만 읽기 권한, RPC 함수·보안 규칙 24개 포함 확인 |
| 2026-12-01 | **DB 정기 백업 스크립트**(`docs/backup/backup_db.sh`, 운영 DB는 읽기만): `db.dump`(public·fairy_backup 구조+데이터, pg_dump 사용자 지정 형식), `auth.sql`(로그인 계정), `counts.txt`(표별 줄 수)를 `~/레슨요정-DB백업/<날짜_시각>/`에 나만 읽기 권한으로 저장, 파일 점검 후 최근 12개만 보관, 비밀번호는 입력 또는 맥 키체인(선택). 검증: 이 맥의 임시 시험 DB로 틀린 비밀번호(폴더 안 생김)·정상 백업·오래된 백업 정리(13→12, 다른 폴더 유지)·새 DB로 복원(계정 2·표 10개) 확인 후 시험 DB 삭제. 운영 DB로는 아직 안 돌림(비밀번호는 사용자 입력). **오르카 정리**: 기존 프로젝트 '작업'(폴더 없음)·'Orca'(빈 저장소, 작업 공간 '기본작업' 비어 있음) 삭제, 바탕화면 빈 `Orca` 폴더는 휴지통으로. 이 폴더를 오르카 프로젝트 **'레슨요정'**으로 새로 등록(main 작업 공간) |
| 2026-12-01 | **Tailwind CDN → 미리 만든 `tailwind.css`**(앱 포장 준비, 앱 안에서 인터넷 없이도 화면 유지): `index.html`·`share.html`의 `tailwind.config`를 `tailwind.config.js` 하나로 옮김(privacy도 같은 파일 사용), `npm run build:css`(Tailwind v3.4.19, 압축 약 51KB). 직접 만든 `<style>`보다 뒤에 두어 예전 CDN과 같은 우선순위. `sw.js`가 `tailwind.css?v=1`도 미리 저장. 검증: 세 페이지의 모든 요소(index 1,376·share 143·privacy 134개) 스타일 값 55종을 바꾸기 전후로 비교 → 차이는 색 반올림(138↔139) 5건과 깜빡임 애니메이션 순간값 1건뿐, 콘솔 오류 없음. 로그인 뒤 화면은 로그인 없이 볼 수 없어 직접 클릭 확인은 안 함(숨은 요소까지 비교에 포함). 에이전트 규칙 3-1 추가(`CLAUDE.md`·`GEMINI.md`). 캐시 `v45`. 푸시(`c03b513`) 후 실사이트 확인: `sw.js` v45, `tailwind.css` 200, 페이지에 CDN 없음, 로그인 화면 정상(브랜드 색·글꼴)·콘솔 오류 없음 |
| 2026-12-01 | **운영 결정·앱 포장 사전 점검**: 수익화 전까지 Supabase 무료 플랜 + 정기 백업으로 가기로 함(Pro 안 씀). 남은 마무리는 오르카(프로젝트 '레슨요정')에서 이어서 진행. 앱스토어 포장 전 웹에서 먼저 할 일·포장 때 바뀌는 것·준비물을 ⑩ 2단계 아래에 정리. 코드 변경 없음 |
| 2026-12-01 | **Orca 1회차 (출시 전 웹 마무리)** — 역할: Claude 코디네이터(결정·리뷰·병합·DB), Codex 구현·조사, 안티그래비티 QA. 사용자 결정 4개 모두 추천안(⑪). **T1 날짜 수정**(Codex `date-fixes` `db4d041`, Claude 리뷰 후 병합): `renderPracticeSessionsTimeline`은 '오늘 총 누적'을 한국 날짜 오늘 기록만 합산('(오늘 N개 세션)'), 타임라인은 최근 7일을 날짜 머리글('오늘'·'어제'·'11월 28일 (토)')로 묶어 최신순, 7일 안에 없으면 빈 상태 문구. 예시 데이터 `DEMO_SEED_DATE`는 고정값 대신 처음 만드는 날의 한국 날짜, 로그인 직후 `rebaseFreshDemoSeedForAccount()`가 이 기기 저장소가 비어 있던 경우에만 **계정 생성일(한국 날짜)** 기준으로 옮김 → 여러 기기에서 처음 동기화해도 날짜가 같음, 기존 저장 데이터는 그대로(`shiftKoreaDateStr`·`getKoreaDateStrFromTimestamp` 추가). `get_parent_student_status`는 한국 날짜 오늘 이후 '예정'만 다음 수업으로(`supabase_schema.sql`, `docs/sql/2026-12-01_parent_next_lesson.sql`, 두 함수 정의 일치 확인). Codex 브라우저 확인(로컬 8081): 새 계정 12월 캘린더·오늘 수업 4개, 옛 11-06 데이터 보존, 오늘 60분(25+35), 8일 전 제외·빈 상태, 콘솔 오류 없음. Tailwind 클래스 변경 없음. **T5 앱 포장 계획서**(Codex `packaging-plan` `3ac9688`+`d375e45`): `docs/app_packaging_plan.md`, Claude가 행 번호 16곳을 main과 대조(모두 일치)·수정 3건 요청 후 병합. **T3 운영 DB**(사용자 승인, Claude 실행, 백업 `~/레슨요정-DB백업/2026-12-01_1953` 먼저): 옛 형식 리포트 링크 3건 삭제(남은 리포트 1건 `r_…`), 다음 수업 함수 교체(anon·authenticated 실행 권한 유지, 기존 학부모 링크 RPC 응답 정상, 그 학생은 오늘 이후 예정 수업이 없어 다음 수업 `null`). 캐시 `v46`. **푸시 전**: 안티그래비티 로컬 QA(T4) 대기 |
| 2026-12-02 | **분석: 진행 중인 기간은 같은 날짜까지만 비교**: 달 초에 '전월 대비 ▼'로 보이던 문제(12/2에 11월 전체와 비교). 선택 기간에 오늘이 들어 있으면 현재 기간은 오늘까지, 비교 기간도 같은 날짜까지만 셈(`anShiftDate`, `anComputeMetrics(..., maxDate)`; 예: 12/2 월간 전월 대비 → 11/1~2, 3개월·연간·최근 3개월 평균·전년 동기도 같은 방식, 말일은 그 달 마지막 날로 맞춤). 카드에 '· 같은 날짜까지' 표시. 로컬 손계산 일치(전월·3개월 평균·전년 동월·지난 기간은 전체 비교). 배포 후 v50 확인: 실계정 11월 진행 3·출석률 75%·수입 12.5만원, 콘솔 오류 없음. 캐시 `v51` |
| 2026-12-02 | **분석 탭 추가 · 마이 연습실 숨김**: 연습실은 학생 로그인이 없어 선생님 계정 안 흉내 화면이라 출시 버전에서 탭 버튼만 숨김(`tab-btn-practice`·`mobile-tab-practice`에 `hidden`, 코드·데이터 유지, 학부모 앱 단계에서 재검토). 그 자리에 **📊 분석 탭**(`#view-analytics`, `renderAnalytics()`): 기간 월간/3개월/연간 + 좌우 이동, 비교 기준 칩(월간: 전월·최근 3개월 평균·전년 동월 / 3개월: 직전 3개월·전년 동기 / 연간: 전년), 요약 카드 4개(진행한 수업=출석·보강·당일취소, 출석률=(출석+보강)÷(출석+보강+당일취소+결석), 레슨 수입=수강료÷수강 횟수×진행 수업 **소진 기준 추정**, 수업한 학생·재등록 필요), 월별 추이 막대(수업 수=출결별 쌓기 / 레슨 수입, 외부 라이브러리 없이 SVG, 선택 기간 진하게), 출결 구성, 자동 알림 문장(비교 증감·가장 바쁜 요일·시간대·결석 2회 이상 학생·재등록·미처리 보강), 학생별 목록(정렬 4종, 누르면 수강생 관리에서 검색). 실제 입금 기록은 없어서 수입은 추정치(납부 기록은 2차). 로컬 확인: 예시 데이터 계산 일치(11월 진행 3·출석률 75%), 임시 18개월 데이터로 모드·비교·정렬·차트 전환, 375px 가로 넘침 없음, 콘솔 오류 없음. `tailwind.css` 재빌드·`?v=2`, 캐시 `v50` |
| 2026-12-02 | **실기기·시뮬레이터 점검**: Xcode 26.3 설치(macOS 15.8이라 App Store 최신판 불가 → 개발자 사이트 26.3, iOS 26.2 플랫폼만). iPhone 17 시뮬레이터 Safari에서 로그인·이메일 회원가입 화면 정상(시뮬레이터는 이모지·기본 한글 글꼴이 없어 `?`로 보임 — Pretendard는 정상, 실기기 무관). 사용자 휴대폰 카톡 인앱 브라우저: 화면 정상, 카카오 로그인·데이터 표시 정상, **Google 로그인도 정상**(계정 선택 → 복귀, 차단 없음) → ⑥ 완료. 참고: 카톡 인앱에서도 '앱으로 열기·설치하기' 배너가 뜨지만 인앱에선 설치 불가 → 숨기거나 Safari 안내로 바꾸는 것 검토(작은 개선). 코드 변경 없음 |
| 2026-12-02 | **계정 전환 테스트(어사이드, 실사이트)**: 구글(JUNO.L, 학생 4)→로그아웃→카카오(이준오, 학생 3, 이메일 없음·다른 계정)→로그아웃→구글, 데이터 섞임 없음·최근 로그인 배지 이동 정상·콘솔 오류 없음(⑥ 계정 전환 데이터 분리 통과). 참고: 로그아웃 후에도 이전 계정 데이터가 브라우저 저장소·숨은 화면에 남음(다른 계정 로그인 시 `resetLocalDataToDefault`로 초기화됨) → 공용 기기 대비 로그아웃 시 정리 검토. **버그 수정**: 대시보드 '이번 달 총 수업'이 0건이면 가짜 28을 보여 주던 `monthTotal \|\| 28` 제거, 초기 표시도 0. 로컬 확인(12월 수업 0건 → 0). 캐시 `v48` |
| 2026-12-02 | 카카오 앱 대표 도메인 `https://znno-debug.github.io` → `https://lessonfairy.kr`(어사이드, 로그인 불필요). 웹 도메인 3개·JS SDK 도메인 3개·리다이렉트 URI는 그대로. 이어서 웹 도메인 '기본'도 `https://lessonfairy.kr`로 변경(목록 3개 유지, 대표 도메인 그대로) |
| 2026-12-02 | **'최근 로그인' 배지 수정**: ① 버튼이 페이지를 열 때만 그려져 로그아웃 뒤 이전 방법(예: 구글로 로그인했는데 카카오)에 배지가 남던 문제 → `resetAuthScreen()`에서 다시 그림 ② 계정의 첫 가입 방법(`app_metadata.provider`) 대신 실제 누른 방법을 로그인 직전 `sessionStorage`(`fairy_pending_login_method_v1`)에 적어 두고 로그인 성공 때 저장(같은 이메일로 합쳐진 계정 대비). 저장된 로그인 상태로 다시 열릴 때는 기록 유지. 로컬 시뮬레이션 확인(카카오→구글 로그인→로그아웃 시 구글 배지, 이메일 로그인 시 이메일 배지). 실제 로그인 확인은 배포 후. 캐시 `v44` |
| 2026-12-02 | **Supabase 서울 전환**: 사용자 비밀 키·DB 복사 후 어사이드로 메일 템플릿 6개 적용, 개수 비교(계정 3, 학생 11, 수업 17, 노트 8, 리포트 4, 학부모 링크 1 등 모두 일치), main 푸시(`df7a539`, v43, 배포 약 45초). 실사이트 확인 통과: 요청이 모두 서울로 감, 카카오·Google 로그인(비밀번호 입력 없이)·동기화 오류 없음, 기존 `?id=`·`?p=` 링크 실데이터 표시, 탈퇴 화면(확인 안 누름). **실패**: 비밀번호 찾기 메일 — Brevo SMTP 인증 실패(535), 사용자 재입력 필요. 참고: 기존 브라우저는 서비스 워커 v41이 잠시 남을 수 있음(새로고침 몇 번 후 v43). 작은 버그: Google 로그인 뒤 '최근 로그인' 배지가 카카오 버튼에 붙음 |
| 2026-12-01 | **Supabase 서울 이전 준비**(밤, 어사이드, 운영 서비스 변경 없음): ① 옛 프로젝트 로그인 설정 읽기 ② 서울 새 프로젝트 `lessonfairy`(`hpuodvlkkbfvewzlswpo`) 생성(DB 비밀번호 자동 생성·미기록 → 재설정 필요) ③ URL·이메일 인증·OTP 6자리(기본 8에서 변경)·세션·보안·Data API·확장 기능 맞춤. 메일 템플릿은 무료 플랜에서 SMTP 없이는 저장 불가 → 보류 ④ 카카오(새 위치: 플랫폼 키 > REST API 키 > 리다이렉트 URI)·구글 리다이렉트 URI에 새 콜백 추가, 구글 승인 도메인 자동 추가·브랜딩 인증 유지 ⑤ 브랜치 `seoul-migration`: 서버 주소·공개 키(`sb_publishable_`, 두 헤더 방식 모두 동작 확인), `privacy.html` 서버 위치 서울·개정일 12-02, `docs/social_login_setup.md`, 캐시 `v43` ⑥ `docs/seoul_migration/`(체크리스트·DB 복사 스크립트·메일 문구 원본). 비밀 키·DB 비밀번호는 안전 규칙상 사용자가 직접 입력 |
| 2026-12-01 | 사용자가 휴대폰에서 새 주소(`lessonfairy.kr`) 카톡 공유 확인. **Supabase 서울 이전 검토**: 뭄바이 DB 응답 실측(요청당 평소 약 0.2초), 이전 권장·통째 이사 방식·할 일 7단계 정리(5-1장). 코드 변경 없음 |
| 2026-12-01 | 서비스 전용 Gmail에 필터 생성(어사이드): `to:(lessonfairy.kr)` → 절대 스팸으로 신고하지 않음(다른 동작 없음). 스팸함의 테스트 문의 메일 1건 스팸 해제 |
| 2026-12-01 | **Google 브랜딩 인증 완료**(어사이드): 브랜딩에 승인된 도메인 `lessonfairy.kr` 추가, 홈페이지 `https://lessonfairy.kr/`, 개인정보처리방침·서비스 약관 `https://lessonfairy.kr/privacy.html`. [브랜딩 확인] 약 1분 만에 통과(추가 제출 자료 없음) → [브랜딩 게시]. 상태: '브랜딩이 인증되었으며 사용자에게 표시되고 있습니다'. 앱 게시 상태 프로덕션·외부. 로고는 없음. 실제 Google 로그인 화면 표시는 미확인 |
| 2026-12-01 | **문의 메일·개인정보처리방침·Google 인증 준비**: ImprovMX로 `help@lessonfairy.kr` → 서비스 전용 Gmail 전달 설정(가비아 MX 2·SPF TXT 추가, 테스트 메일 약 9분 지연 후 DELIVERED, 받는 쪽 스팸함). `privacy.html` 3장 보호책임자 '레슨요정 운영자'·문의 이메일 기재, 최종 개정 12-01. 로그인 화면 하단에 서비스 소개·로그인 정보 사용 목적·문의 메일 추가(Google 브랜딩 심사 홈페이지 요건 대비). Google Search Console에서 lessonfairy.kr 도메인 소유권 확인(가비아 TXT `google-site-verification`, 레코드 총 13개). 캐시 `v42` |
| 2026-12-01 | Brevo 트랜잭션 메일 클릭 추적 끄기 시도(어사이드, 열람만): Settings > Transactional emails > Tracking에는 'Anonymous email tracking'(No)만 있고 끄기 스위치 없음. 변경 없음. 유지 결정 |
| 2026-12-01 | Supabase 인증 메일 템플릿 5종 한국어로 변경(어사이드): 비밀번호 재설정·로그인 링크·이메일 변경·초대·본인 재확인. 기존 변수(`{{ .ConfirmationURL }}`, `{{ .Token }}`, `{{ .NewEmail }}`) 유지, 새로고침 후 반영 확인. 문구 원본은 `docs/email_templates.md` |
| 2026-12-01 | **메일 도착 테스트 성공**(어사이드): 이메일 가입 계정(네이버)으로 비밀번호 찾기 → 약 8초 만에 **받은메일함** 도착, 보낸사람 `레슨요정 <no-reply@lessonfairy.kr>`, SPF pass(Brevo 반송 주소)·DKIM pass(d=lessonfairy.kr, s=brevo1)·DMARC pass(p=none). 링크는 누르지 않음. 남은 개선: 비밀번호 재설정 등 기본 템플릿이 영어, Brevo 링크 클릭 추적(sendibt3.com) 끄기 검토, 안정화 후 DMARC `p=quarantine` 검토 |
| 2026-12-01 | 메일 도착 테스트 1차(어사이드): 비밀번호 찾기로 이메일 가입 계정이 없는 Gmail 주소에 요청 → Supabase `/recover` 200이지만 메일 미발송(Brevo 기록 없음, Users에 해당 이메일 없음 = 없는 계정은 조용히 무시하는 정상 동작). 받은편지함 도착은 아직 미확인. 참고: 11-25 Brevo 기록상 예전 발신 주소가 `brevosend.com`으로 바뀌어 나간 것 확인(스팸함 원인 재확인) |
| 2026-11-30 | **인증 메일 자체 도메인 전환**(어사이드): Brevo에 `lessonfairy.kr` 도메인 추가·인증(가비아 DNS에 brevo-code TXT, DKIM CNAME 2개, DMARC TXT 추가, 공개 DNS 조회 확인), 발신자 `레슨요정 <no-reply@lessonfairy.kr>` 추가(Verified). Supabase SMTP 발신 주소 인증된 Gmail 주소 → `no-reply@lessonfairy.kr`, 이름 연습요정 → 레슨요정(호스트·비밀번호 유지), Confirm signup 템플릿의 연습요정 3곳 → 레슨요정. 나머지 템플릿은 기본 영어 문구라 그대로. 받은편지함 도착 테스트는 아직 |
| 2026-11-30 | 어사이드로 외부 이름·주소 정리: 카카오 앱 이름·Google 브랜딩 앱 이름(프로젝트 `practice-fairy`) 연습요정→레슨요정, Supabase Site URL → `https://lessonfairy.kr/`(Redirect URLs 4개 유지). 새로고침 후 반영 확인. Google 브랜딩은 미인증 상태라 로그인 화면 표시 이름은 미확인 |
| 2026-11-30 | **lessonfairy.kr 전환 완료**: 푸시 `0719c0c`(캐시 v41) → GitHub Pages가 CNAME 인식, 인증서 발급(Let's Encrypt, 2027-02-28 만료·자동 갱신), 어사이드로 Enforce HTTPS 켬(DNS check 성공). 확인: http·www·옛 github.io 링크(경로·쿼리 유지) 모두 https://lessonfairy.kr로 301 이동, share·카톡 카드 이미지 200, 새 주소에서 Kakao SDK 초기화 성공·콘솔 오류 없음 |
| 2026-11-30 | 어사이드로 카카오 앱 1659300에 새 주소 추가: 제품 링크 관리 > 웹 도메인, 플랫폼 키 > Default JS Key > JavaScript SDK 도메인 두 곳 모두 `https://lessonfairy.kr`, `https://www.lessonfairy.kr` (기존 `znno-debug.github.io` 유지). 이어서 도메인 전환 푸시 |
| 2026-11-30 | 어사이드로 Supabase Redirect URLs에 `https://lessonfairy.kr/**`, `https://www.lessonfairy.kr/**` 추가(Site URL 그대로, 새로고침 후 4개 확인). 카카오 웹 도메인 추가는 카카오 로그인 필요로 중단(변경 없음) |
| 2026-11-30 | 어사이드로 가비아 DNS 설정(A 4개 + www CNAME, 조회 확인). 도메인 전환 코드 로컬 준비(`CNAME`, `index.html` 고정 주소 4곳 → `https://lessonfairy.kr/`, 캐시 `v41`), 아직 푸시 안 함 |
| 2026-11-30 | 도메인 `lessonfairy.kr` 가비아에서 구매(whois 등록일 11-30 확인). 네임서버·DNS 레코드는 아직 없음 → 가비아 DNS 설정 값 안내 |
| 2026-11-27 | **화면에 보이는 앱 이름을 레슨요정으로 변경**: index·share·privacy·manifest·server·문서 전체('연습요정의 매일 응원'만 유지), 카톡 카드 이미지 다시 생성(`docs/assets/kakao_card.html` → Chrome headless 800×400, `imageUrl`에 `?v=2`). 로컬 확인: 로그인 화면·학부모 링크 차단 화면·개인정보처리방침 제목과 본문에 옛 이름 없음, manifest 정상. 내장 브라우저에서는 서비스 워커 등록이 원래 안 됨(코드는 캐시 이름만 바뀜). 캐시 `v40`. 11-29 푸시(`e66e4a8`) 후 실사이트에서 새 이름·v40·새 카드 이미지 확인 |
| 2026-11-27 | **앱 이름 '레슨요정'으로 확정**(연습요정은 학생 연습 앱처럼 보이고 로마자 도메인이 길어서). 도메인·같은 이름 앱 조회 결과와 이름·도메인 변경 체크리스트를 5장에 기록. 코드 변경 없음 |
| 2026-11-27 | **'오늘' 날짜를 실제 한국 날짜로 변경**: 예전 시연용 고정값(`todayStr = '2026-11-06'`, `new Date(2026, 10, 6)`)을 `getKoreaTodayStr()`(Asia/Seoul 기준, `toISOString()` UTC 밀림 방지, 옛 브라우저는 기기 시간)로 교체. 캘린더 첫 화면·[오늘] 버튼·대시보드 '오늘 예정 레슨'/'이번 달 수업'·새 노트 기본 날짜·연습 기록 날짜가 실제 오늘 기준. 앱을 켜 둔 채 자정이 지나면 화면 복귀 시 '오늘'을 새로 맞춤(`refreshTodayIfDateChanged`, `visibilitychange`). 질문 시각·노트 작성 시각도 UTC → 한국 시간(`getKoreaNowStamp`). 예시(시드) 데이터는 `DEMO_SEED_DATE = '2026-11-06'`으로 고정해 그대로 유지(기기·가입일마다 예시 날짜가 달라져 동기화 충돌이 나지 않게). 날짜가 6일로 고정돼 숨어 있던 월 이동 버그(31일에서 다음 달 누르면 한 달 건너뜀) 수정. 로컬 확인: 캘린더 11/27로 열림·[오늘] 버튼·월 이동(1/31→2월, 3/31→2월)·주간 보기·자정 경과 흉내 모두 정상, LA 시간대 기기에서도 한국 날짜 계산 확인. 캐시 `v38` |
| 2026-11-27 | 어사이드로 v37 재테스트(localhost 탭): 학생 목록 8→4명 정상, 저장 후 `☁️ 동기화됨`, 링크 생성→열람(8회)→출석 후 7회·출석 표시→끄기 차단→켜기 열림→재발급(옛 링크 차단·새 링크 열림)→학생 삭제 후 차단까지 모두 성공. 21000 오류 없음. 테스트 데이터 삭제, 기존 학생 횟수 변화 없음. 참고: 앱 '오늘'이 `todayStr = '2026-11-06'`·`new Date(2026, 10, 6)`으로 고정됨(예전 시연용 값) |
| 2026-11-27 | 선생님이 카톡 링크 공유로 학부모 화면 실제 확인 → ⑩ 1단계 완료 표시. 코드 변경 없음 |
| 2026-11-27 | 선생님이 프로필 재입력 → 어사이드로 읽기 전용 확인(개인정보는 입력 여부만): 앱 헤더 이름과 클라우드 행 일치, `☁️ 동기화됨`, 프로필 행 1개. 코드 변경 없음 |
| 2026-11-27 | 어사이드로 선생님 프로필 옛 `default` 행 백업 후 삭제(1행, 계정 행 1개만 남음). v38(오늘 날짜)·v39(프로필 행 선택) 푸시 |
| 2026-11-27 | **클라우드 옛 ID 중복 정리**(어사이드로 운영 DB 실행): 미리보기(`docs/sql/2026-11-27_legacy_id_preview.sql`)로 계정 8dc4777d에만 중복 24쌍, 모두 새 ID 줄이 최신임을 확인 후 `docs/sql/2026-11-27_legacy_id_cleanup.sql`로 `fairy_backup.*_legacy_20261127`에 백업하고 삭제(학생 4·수업 6·노트 3·질문 4·연습 4·연습기록 3). `fairy_backup`은 외부 API 비노출 확인(PGRST106). 정리 후 앱: 학생 4·노트 3·수업 6 그대로, 중복 경고·동기화 오류 없음. **발견된 사고**: 선생님 프로필에도 옛 `default` 행(예시 프로필 '김민주')이 남아 있었고, 앱이 불러올 때 순서 없는 `data[0]`을 써서 v37 재테스트 중(15:58 KST, 링크 생성 전 동기화) 실제 프로필(이름 '이준오' 등)이 예시 값으로 덮어써짐. 수정: `pullAllFromSupabase`가 `id = user_id` 행을 우선 사용. 캐시 `v39` |
| 2026-11-27 | **클라우드 동기화 실패 수정**(11-20부터 있던 버그): 옛 ID와 새 ID가 같은 항목으로 합쳐져 upsert가 21000으로 매번 실패하던 문제. `pullAllFromSupabase`에서 `dedupeCloudRowsByLocalId`로 최신 저장본 1개만 남기고, `syncTableToSupabase`에서 `dedupeRowsByKey`로 같은 ID 중복 업로드 차단. `createParentLinkForCurrentStudent`는 사전 동기화 실패 시 링크를 만들지 않고 안내. 캐시 `v37` |
| 2026-11-27 | 어사이드로 학부모 링크 실계정 테스트(localhost 탭, 로그인 계정). 테스트 학생 추가→링크 생성→출석→끄기/켜기→재발급→삭제까지 진행했으나 공유 화면은 모두 '열람할 수 없는 링크'. 원인: 클라우드 ID 중복으로 동기화 upsert 실패(11-20부터 있던 버그). 테스트 학생·링크는 삭제 완료, 기존 학생 데이터 변경 없음. 코드 변경 없음 |
| 2026-11-27 | 어사이드로 운영 DB에 `2026-11-27_parent_links.sql` 실행(Success). 확인: `get_parent_student_status` 없는 토큰에 null 반환, `fairy_parent_links_v1` anon 직접 조회 거부(42501), 기존 `get_shared_report` 정상. v36 배포(푸시) |
| 2026-11-27 | **학부모 연결 1단계(학생별 고정 학부모 링크) 구현**: (B)안 실시간 전용 RPC 채택. `fairy_parent_links_v1` 테이블(anon 차단, 3단계 확장용 `parent_user_id` 포함) + 화이트리스트 `get_parent_student_status(p_token)` RPC 및 `delete_my_account` 연동(`supabase_schema.sql`, `docs/sql/2026-11-27_parent_links.sql`). `index.html` 수강생 카드에 `[학부모 링크]` 관리 모달(생성·복사·`sendKakaoParentLinkCard` 카톡 카드 공유·켜기/끄기·재발급) 및 `deleteStudent` 삭제 연동 추가. `share.html?p=<token>` 실시간 현황 화면(남은 횟수·다음 수업·납부 강조/계좌 복사·최근 5대 출결·최근 레슨 노트·무효 링크 차단 안내) 구현. 캐시 `v36` |
| 2026-11-27 | 어사이드로 운영 DB에 `2026-11-27_shared_report_lockdown.sql` 실행(Success). anon 목록 조회 차단·기존 링크 열림 확인 후 `share.html` 임시 폴백 제거, 캐시 `v35` |
| 2026-11-27 | **공유 리포트 보안 수정**(4장 6번): `get_shared_report` RPC 추가·공개 읽기 정책 삭제(`supabase_schema.sql`, `docs/sql/2026-11-27_shared_report_lockdown.sql`), `share.html` RPC 조회(미실행 DB 폴백), 새 링크 id를 추측 불가한 해시로(`toShareReportId`, 동기식 `sha256Hex`), 수강생 삭제 시 새 id 리포트도 삭제. 쓰이지 않던 `fairy_notes_v1` 직접 조회 폴백 제거. 캐시 `v34` |
| 2026-11-27 | 기획 결정: GPS·QR 출석 안 함, 학부모 연결을 '링크 + 앱' 이원 운영으로 진행(남은 작업 ⑩). 공유 리포트 테이블 전체 조회 보안 문제 발견(4장 6번). 다음 세션 지시문 `docs/prompts/parent_link_phase1.md` 작성. 코드 변경 없음 |
| 2026-11-25 | 학생 마이 연습실에서 메트로놈 카드와 관련 코드(박자·BPM·재생) 삭제. 체크리스트를 눌렀을 때 나는 짧은 효과음은 `playTickSound`로 이름만 바꿔 유지. 예시 과제 문구 속 '메트로놈 ♩=84'와 칭찬 뱃지 '완벽한 메트로놈 박자'는 레슨 내용이라 그대로 둠. 캐시 `v33` |
| 2026-11-25 | 카카오 [상세보기] 실기기 성공(① 완료). 카톡 공유 카드 이미지를 정사각 아이콘에서 800×400 전용 이미지 `kakao-card.png`로 교체(원본 `docs/assets/kakao_card.html`, Chrome headless로 생성). Supabase 서버 지역 확인(인도 뭄바이) → `privacy.html` 위탁 표 반영. 캐시 `v32` |
| 2026-11-25 | 카카오 [상세보기] 버튼 미동작 원인: 제품 링크 관리 > 웹 도메인 미등록. `https://znno-debug.github.io` 등록(코드 수정 없음) |
| 2026-11-25 | **가입 화면 2차 개선**: 로그인/회원가입 탭 제거, 첫 화면 '카카오로 시작하기'·'Google로 시작하기' + 이메일 로그인, 회원가입·비밀번호 찾기·이메일 인증·새 비밀번호는 뒤로 가기 있는 하위 화면, 새 비밀번호 규칙 8자 이상+영문+숫자(기존 계정 로그인은 제한 없음)와 확인 칸·보기 버튼·실시간 안내, '최근 로그인' 배지, 입력칸 label 연결. 캐시 `v31` |
| 2026-11-25 | **법·신뢰·접근성 점검 1차 (20개 체크리스트 중 현재 단계 항목)**: ① 수강생 개별 삭제(`deleteStudent`: 일정·노트·질문·연습 기록·공유 리포트 링크를 기기와 클라우드에서 함께 삭제, 학부모 삭제 요청 대응), 지운 예시 수강생(`s4`) 자료가 다시 생기던 문제 차단(`hasStudentLocally`) ② 수강생 등록 창에 만 14세 미만 보호자 동의 안내 ③ 기본 프로필을 외부 인물 사진(Unsplash)에서 자체 아이콘 `icons/avatar-default.svg`로 교체(기존 계정도 자동 교체) ④ 접근성: 키보드 포커스 테두리, Esc로 창 닫기, 아이콘 버튼 이름(aria-label), 연회색 글자 대비 보강(index·share), 설치 배너 키보드 조작 ⑤ 과장 문구 '1초만에' 삭제 ⑥ `privacy.html`: 불필요 정보 미수집, 처리 위탁·국외 이전 표(Supabase·Brevo·GitHub·카카오·Google), 쿠키·기기 저장소(추적 쿠키 없음 → 동의 배너 불필요), 아동 정보, 이용자 권리(열람·내려받기·삭제, 광고 메일 없음), 이용약관 제5조 이용 요금(현재 무료·유료화 시 30일 전 고지·별도 동의), 글꼴·오픈소스 이용 안내 ⑦ svg `viewBox` 오류 수정. 약관 버전(`TERMS_VERSION`)은 그대로라 기존 사용자 재동의 없음, 캐시 `v30` |
| 2026-11-25 | Supabase Email OTP Length 8 → 6 변경(일반 앱과 같은 6자리 인증번호) |
| 2026-11-25 | Supabase 이메일 인증 설정 완료(Brevo 커스텀 SMTP, 인증번호 메일 문구, Confirm email ON). 실사이트 가입 테스트에서 인증 메일 도착 확인: 8자리 번호, 스팸함 도착(남은 작업 ⑨) |
| 2026-11-24 | **새 계정은 연락처·소개·입금 계좌 빈칸으로 시작**(`defaultTeacherProfile`): 예시 계좌가 학부모 수강료 안내에 나가는 위험 제거. 예전 예시값(`010-9876-1234`, 예시 약력, `3333-01-2345678`)이 남은 기존 계정은 `stripLegacyDemoProfile`로 빈칸 처리(저장 시 클라우드에도 반영). 계좌가 없으면 수강료 안내 문구에서 계좌 줄 생략, 안내 모달은 '등록 전' 표시·복사 시 등록 안내, `share.html` 납부 카드는 '선생님께 문의' 표시·복사 버튼 숨김. 프로필 계좌번호 필수 입력 해제. 예시 수강생·수업·노트는 그대로 유지, 캐시 `v29` |
| 2026-11-24 | 테스트 계정으로 이메일 가입→탈퇴 실사이트 검증(약관 필수 체크, 탈퇴 화면, Supabase 사용자 삭제 확인). 발견 사항 수정: 로그아웃·탈퇴 후 로그인 화면 초기화(`resetAuthScreen`: 이름·이메일·약관 체크·인증번호 비움), 탈퇴 후 배지를 '💾 로컬'로 되돌리고 뒤쪽 화면을 처음 방문 상태로 다시 그림(`rerenderAllViews`), 탈퇴 시 마지막 로그인 계정 ID도 삭제. 참고: 새 계정은 예시 데이터(수강생 4명 등)로 시작하는 것이 현재 설계(다른 계정 데이터는 `fairy_last_auth_uid_v1` 비교로 초기화됨), 캐시 `v28` |
| 2026-11-24 | **가입·탈퇴 흐름을 일반 앱 방식으로 개선**: ① 약관 동의(전체 동의, [필수] 만 14세·이용약관·개인정보) — 이메일 가입은 가입 화면에서, 소셜 첫 로그인·동의 기록 없는 기존 계정은 로그인 직후 동의 화면(`ensureTermsConsent`, `user_metadata.terms_agreed_at/terms_version`), 거절 시 로그아웃 ② 이메일 6자리 인증번호 화면(`verify_email` 모드, 다시 받기 60초 제한, 미인증 계정 로그인 시 자동 재발송, 이미 가입된 이메일 안내) — Supabase Confirm email을 켜야 동작 ③ 회원 탈퇴 전용 화면(`modal-delete-account`: 삭제될 데이터 개수 안내, 백업 버튼, 카카오/구글 연결 끊는 방법, 확인 체크 후 탈퇴). `privacy.html`에 `#privacy`/`#terms` 앵커, 소셜 로그인 수집 항목, 가입 연령(만 14세) 조항 추가. 가이드 `docs/email_verification_setup.md`, 캐시 `v27` |
| 2026-11-24 | 카카오 비즈 앱 전환·이메일 선택 동의로 KOE205 해결, 실기기 카카오 로그인 성공. 이메일 없는 사용자 코드 경로 재점검(헤더·설정·탈퇴 확인창·동기화 모두 `user.id` 기준, 문제 없음) |
| 2026-11-24 | 실기기 카카오 로그인에서 `KOE205`(설정하지 않은 동의 항목: `account_email`) 확인. 코드로는 해결 불가 → 카카오 개인 비즈 앱 전환 후 이메일 동의항목 설정 필요(남은 작업 ⑤) |
| 2026-11-24 | 소셜 로그인 버튼 버그 수정: 카카오/구글 화면에서 뒤로 가기로 돌아오면(브라우저 페이지 복원) 버튼이 '이동 중...'으로 멈춰 있던 문제 → `pageshow` 시 버튼 다시 그리기, 이동 중에는 모든 소셜 버튼 잠금. 카카오 로그인 페이지 진입까지 실기기 확인(로그인 완료·KOE205 여부는 미확인), 캐시 `v26` |
| 2026-11-24 | 콘솔 설정 검토: 구글 정상, 카카오는 `account_email` 자동 요청으로 KOE205 위험 확인(남은 작업 ⑤). 회원 탈퇴 확인창에서 이메일 없는 카카오 계정이 `계정()`으로 보이던 문제 수정(닉네임/"카카오 계정" 표시), 캐시 `v25` |
| 2026-11-24 | **카카오·구글 소셜 로그인 추가**: 로그인 화면 소셜 버튼(`OAUTH_PROVIDERS` 기반 자동 생성, 비밀번호 재설정 화면에서는 숨김), `handleOAuthLogin(provider)` 공통 핸들러(이동 전 Provider 활성 여부 사전 점검), 리다이렉트 오류(`?error=`/`#error=`) 안내 및 주소창 정리, 소셜 프로필 이름·사진을 기본 선생님 프로필에 반영, 이메일 없는 카카오 계정의 헤더 표시 보완, 설정 가이드 `docs/social_login_setup.md`, 캐시 `v24` |
| 2026-11-24 | 로그인 화면 `비밀번호를 잊으셨나요?`(이메일 재설정 링크 발송 + `PASSWORD_RECOVERY` 새 비밀번호 설정) 추가, 캐시 `v23` |
| 2026-11-24 | 앱스토어 심사 대비 `privacy.html`(개인정보처리방침·이용약관) 신설, `handleDeleteAccount()` 및 Supabase `delete_my_account()` RPC 추가, 캐시 `v22` |
| 2026-11-24 | **배포 장애 수정**: v20에서 주간 캘린더 함수에 `const weekdayHeader`가 두 번 선언되어 메인 스크립트 전체가 SyntaxError로 멈춤(앱 모든 버튼 무반응). 예전 `remove('hidden')` 두 줄 삭제, 캐시 `v21` |
| 2026-11-24 | 모바일 주간 캘린더 1열 요일별 리스트 전환(이름 잘림 해결) 및 중복 요일 헤더 숨김(캐시 `v20`) |
| 2026-11-24 | 모바일 월간 캘린더 셀 도트 넘침(`max 3개` + `N건`) 및 당일 수업 카드 이름·과목·회차·배지 줄바꿈 정렬 수정(캐시 `v19`) |
| 2026-11-23 | 모바일 상단 헤더 중복 프로필 버튼 제거 및 반응형 간격 정리(캐시 `v18`), `supabase_schema.sql` 유저별 `user_id`/RLS 정책 최신화, `README.md` 최신화 |
| 2026-11-21 | `fairy_shared_reports_v1` 테이블 추가 및 단축 공유 URL(`share.html?id=...`) 전환(긴 `?d=` 제거), `share.html` Supabase REST 조회 연동, 캐시 v17 |
| 2026-11-21 | 공유 코드 병합 사고 복구(HEAD로 되돌린 뒤 unifiedLink·resolvedId만 다시 적용), ExecutionParams 제외, 캐시 v16 |
| 2026-11-20 | `CONTEXT.md` 신설(이 문서), `CLAUDE.md`/`GEMINI.md` 에이전트 공통 지침 추가, `handover_notes.md` → `docs/`로 이동(보관용) |
| 2026-11-20 | 카카오 공유를 `sendKakaoReportCard` 하나로 통일, 캐시 v15 (`172b641`) |
| 2026-11-20 | 카카오 SDK 피드 카드 공유 + `share.html` 모바일 인앱 리포트 UI, GitHub Pages 절대 `shareUrl` (`4f1d1f6`~`41a9659`) |
| 2026-11-20 | Supabase Auth 이메일/비밀번호 로그인 + `user_id` 멀티유저 동기화 (`07a73bd`) |
| 2026-11-18 | Supabase 7개 테이블 스키마 + JS 동기화 엔진, JSON 백업/복원, GitHub Pages 배포 |
| 2026-11-13 | 설문 분석 → 포지셔닝 피봇, 5대 출결·골든타임 모달·보강 위젯 |
| 2026-11-07 | PWA 시제품 완성 |
