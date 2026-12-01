# Supabase 서울 이전 — 아침 체크리스트 (12-02 전환 완료, SMTP 재입력만 남음)

> 2026-12-01 밤에 에이전트가 준비한 것과, 사용자가 직접 해야 하는 것을 정리했다.
> **지금 운영 중인 서비스(뭄바이 `practice-fairy`)는 아무것도 바뀌지 않았다.** 앱은 아직 뭄바이를 보고 있다.

## 밤사이 끝난 것 (에이전트·어사이드)

| 항목 | 결과 |
| :--- | :--- |
| 새 프로젝트 | `lessonfairy` (ref `hpuodvlkkbfvewzlswpo`), 서울 `ap-northeast-2`, Free, Postgres 17 |
| 속도 실측 | 서울 요청당 약 **0.06초** (뭄바이 약 0.2초, 가끔 0.4~0.8초) |
| 로그인 설정 복사 | Site URL, Redirect URLs 4개, 이메일 인증 ON, 인증번호 6자리(새 프로젝트 기본값 8 → 6), 비밀번호 규칙, 세션·보안·MFA, Data API, 확장 기능 — 옛 프로젝트와 같음 확인 |
| 카카오 | 리다이렉트 URI에 새 주소 추가 (옛 주소 유지). 위치가 바뀜: 앱 > 플랫폼 키 > REST API 키 > 카카오 로그인 리다이렉트 URI |
| 구글 | 승인된 리디렉션 URI에 새 주소 추가 (옛 주소 유지). 승인된 도메인에 새 주소가 자동 추가됨. **브랜딩 인증 상태 그대로 '인증됨'** |
| 코드 | 로컬 브랜치 `seoul-migration`에 준비 (아직 푸시 안 함): `index.html`·`share.html` 서버 주소·키, `privacy.html` 서버 위치 '대한민국 서울', `docs/social_login_setup.md`, 캐시 `v43` |
| 새 키 방식 | 옛 방식 키(anon JWT)는 **2027년 초 폐지 예정**이라 새 방식 공개 키(`sb_publishable_...`)로 바꿔 둠. 앱 요청 방식으로 동작 확인 |

새 콜백 주소: `https://hpuodvlkkbfvewzlswpo.supabase.co/auth/v1/callback`

## 아침에 할 일 (약 30분)

비밀 키는 에이전트가 다룰 수 없다(안전 규칙). **메모장에 옮길 필요 없이, 원래 화면에서 복사해 새 프로젝트 칸에 바로 붙여넣는 게 가장 안전하다.**
아래에서 "새 프로젝트"는 Supabase의 `lessonfairy`, "옛 프로젝트"는 `practice-fairy`.

### 1. 카카오 로그인 켜기 (새 프로젝트 → Authentication → Sign In / Providers → Kakao)
- [ ] Kakao **Enable** 켜기
- [ ] **REST API Key (Client ID)**: 옛 프로젝트의 같은 Kakao 화면에서 복사 → 붙여넣기
- [ ] **Client Secret**: 카카오 개발자센터 → 앱(1659300) → 카카오 로그인 → 보안(또는 플랫폼 키 화면) → Client Secret 복사 → 붙여넣기
- [ ] **Allow users without an email** 켜기 → Save

### 2. 구글 로그인 켜기 (새 프로젝트 → Kakao 아래 Google)
- [ ] Google **Enable** 켜기
- [ ] **Client ID**: 옛 프로젝트의 Google 화면에서 복사 (`717702685468-...apps.googleusercontent.com`)
- [ ] **Client Secret**: Google Cloud Console → 프로젝트 `practice-fairy` → Google 인증 플랫폼 → 클라이언트 → 웹 클라이언트 → 보안 비밀
  - 값이 보이면 복사. **안 보이면 [보안 비밀 추가]로 새로 만든다** — 옛 비밀은 그대로 살아 있어 뭄바이 서비스에 영향 없음. 새 비밀은 만드는 순간에만 보이니 바로 붙여넣기
- [ ] Skip nonce checks 꺼둔 채 Save

### 3. 메일 서버(SMTP) 연결 (새 프로젝트 → Authentication → Emails → SMTP Settings)
- [ ] Enable custom SMTP 켜기
- [ ] Sender email `no-reply@lessonfairy.kr` · Sender name `레슨요정`
- [ ] Host `smtp-relay.brevo.com` · Port `587` · Minimum interval `60`
- [ ] **Username / Password**: Brevo → 설정 → SMTP & API → SMTP 탭. 로그인(Username)은 화면에 보임. 비밀번호는 **[새 SMTP 키 만들기]**(이름 예: `supabase-seoul`)로 새로 만들어 바로 붙여넣기 (옛 키는 그대로 → 뭄바이 메일 영향 없음) → Save
- [ ] Authentication → Rate Limits → 이메일 발송 한도 `30`/시간 (SMTP 저장 후에야 바뀜)

### 4. 메일 문구 6개 → 에이전트에게 "메일 템플릿 적용해줘"
- SMTP가 있어야 저장된다(무료 플랜 제한). 옛 프로젝트 문구 원본은 `email_templates_exact.md`에 그대로 복사해 둠 → 어사이드로 붙여넣고 글자 하나까지 비교

### 5. DB 비밀번호 두 개 새로 정하기 (복사 스크립트용)
- [ ] 새 프로젝트 → Project Settings → Database → **Reset database password** (만들 때 자동 생성한 값은 아무도 모름)
- [ ] 옛 프로젝트도 같은 곳에서 Reset (DB 비밀번호는 앱이 쓰지 않으므로 바꿔도 서비스 영향 없음. 이미 알고 있으면 생략)
- 두 비밀번호는 비밀번호 관리자에 저장. 에이전트에게 알려주지 않는다

### 6. DB 복사 (계정·데이터 그대로 옮기기)
- [ ] https://postgresapp.com 에서 Postgres.app 내려받아 응용 프로그램 폴더로 옮기기 (실행은 안 해도 됨)
- [ ] 터미널에서 프로젝트 폴더로 이동 후 **시험 실행** (끝까지 넣어 보고 되돌림 — 새 DB는 그대로 빈 상태):
  ```bash
  bash docs/seoul_migration/migrate_db.sh --dry-run
  ```
- [ ] "✅ 시험 실행 성공"이 나오면 **실제 실행**:
  ```bash
  bash docs/seoul_migration/migrate_db.sh
  ```
- 비밀번호는 입력해도 화면에 안 보이는 게 정상. 오류가 나면 그 화면을 에이전트에게 보여주기(비밀번호는 화면에 나오지 않음)

### 7. 에이전트에게 "서울 이전 마무리해줘"
에이전트가 할 일: 브랜치 합치고 푸시 → 실사이트에서 이메일·카카오·구글 로그인, 내 데이터, 예전에 보낸 학부모 링크·리포트 링크, 인증 메일, 탈퇴 화면 확인 → 문서 갱신.
- 사용자 쪽 변화: 모두 **한 번 로그아웃**되어 다시 로그인해야 함(데이터·비밀번호는 그대로)
- **푸시는 6번(DB 복사)이 끝난 뒤에만.** 먼저 푸시하면 사람들이 빈 서울 DB에 로그인해 버린다

### 8. 2주 뒤
- [ ] 문제없으면 옛 프로젝트 백업 후 삭제(에이전트가 다시 알려줌). 그때 카카오·구글·Supabase에서 옛 주소도 정리

## 되돌리기
6번 전까지는 운영에 아무 영향이 없다. 7번 이후 문제가 생기면 `main`을 이전 커밋으로 되돌려 푸시하면 앱이 다시 뭄바이를 본다(그 사이 서울에 새로 생긴 데이터만 따로 옮기면 됨).
