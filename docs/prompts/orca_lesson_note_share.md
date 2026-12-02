# Orca 지시문 — 수강료 없는 '수업 노트' 공유 (2026-12-02 작성) — ✅ 완료 (2026-12-02, v55)

> **완료**: 결정 4개는 CONTEXT.md 변경 이력 참고(결정 1은 '기본 노트 + 수강생별 마지막 선택 기억'으로 바뀜, 결정 2는 둘 다 뺌).

> 사용법(사용자): Orca → 프로젝트 **레슨요정** → `main` 작업 공간에서 **Claude** 채팅을 열고 아래 한 줄을 붙여 넣는다.
>
> `docs/prompts/orca_lesson_note_share.md를 읽고 '코디네이터' 역할로 진행해 줘.`
>
> Claude가 결정 4개를 먼저 묻고, Codex에게 구현을 맡기고, 리뷰·병합·확인까지 한다. 푸시(실사이트 배포)는 사용자 승인 후에만.

---

## 0. 한눈에 보기

### 왜 하나
- 수업이 끝나면 수강생(특히 학생 본인)이 **배운 내용 정리 노트**를 받고 싶어 할 수 있다.
- 지금 공유되는 것은 **학부모용 레슨 리포트**(`share.html?id=r_...`) 하나뿐이고, 여기에는 수강료·입금 계좌·남은 횟수가 항상 들어 있다.
- 학생 본인·친구·다른 가족에게 넘어가도 괜찮은, **돈 얘기가 빠진 노트**가 따로 있어야 한다. 선생님 입장에서도 학생마다 다를 수 있는 레슨비가 퍼지지 않는 게 중요하다.

### 핵심 원칙 (코디네이터·Codex 모두 지킬 것)
1. **화면에서 숨기는 게 아니라 데이터에서 뺀다.** 지금 리포트 링크는 `get_shared_report` RPC가 저장된 `payload`를 통째로 돌려준다. 그래서 수강료를 화면에서만 숨기면, 링크를 가진 사람이 개발자 도구로 금액·계좌를 볼 수 있다. 노트용 `payload`에는 처음부터 돈 관련 값을 넣지 않는다.
2. **기존 학부모 리포트는 그대로 둔다.** 이미 보낸 `r_` 링크, 학부모 고정 링크(`?p=`)는 바꾸지 않는다.
3. **운영 DB 변경 없이** 끝낸다. 같은 테이블(`fairy_shared_reports_v1`)에 다른 id(`n_...`)로 한 줄 더 저장하고, RPC는 그대로 쓴다.

### 역할

| 에이전트 | 역할 | 손대는 파일 | 하지 않는 것 |
| :--- | :--- | :--- | :--- |
| **Claude Code** (코디네이터) | 사용자 결정 받기, Codex에게 지시, diff 리뷰, 로컬 확인, 병합·`sw.js`·`CONTEXT.md`, 푸시 승인 받기 | `CONTEXT.md`, `sw.js`, 병합 | 코드 직접 수정(잔액 소진 등 예외만), 승인 없는 푸시 |
| **Codex** (구현) | 작업 공간 `lesson-note-share`에서 구현·자체 확인 | `index.html`, `share.html`, (필요 시) `tailwind.css` | `CONTEXT.md`·`sw.js`·`main` 병합·푸시, 운영 DB |

진행 순서:

```
[1] Claude: 사용자 결정 4개 받기
      │
      v
[2] Codex: 구현 (작업 공간 lesson-note-share)
      │
      v
[3] Claude: diff 리뷰 → 고칠 점은 Codex에게 다시 → 로컬 확인 → main 병합(푸시 전)
      │
      v
[4] Claude: sw.js 캐시 +1, CONTEXT.md 갱신, 커밋 → 사용자 푸시 승인 → 실사이트 확인 → 보고
```

---

## 1. 설계 (검토 완료안)

### 1-1. 무엇이 들어가고 무엇이 빠지나

| 항목 | 학부모 리포트 (`r_`, 지금 그대로) | **수업 노트 (`n_`, 새로)** |
| :--- | :--- | :--- |
| 날짜·과목·선생님 이름 | O | O |
| 회차 | `5/8회` | `5회차` (전체 횟수 없이) — 결정 3 |
| 칭찬 뱃지, 배운 곡·테크닉 | O | O |
| 선생님 코멘트(`feedback`) | O | O |
| 연습 과제(`homework`) | O | O |
| 수업 영상(`youtubeUrl`) | O | O |
| 학부모께 드리는 말씀(`parentMsg`) | O | 결정 2 |
| 수강권 현황(완료/전체/잔여, 진행바) | O | **X** |
| 출결 차감 문구(“1회 차감” 등) | O | **X** (출결 표시 자체도 뺌) |
| 수강료 금액 | O | **X** |
| 입금 계좌·예금주·[계좌번호 복사] | O | **X** |
| 응원 스탬프·홈 화면 추가 | O | O (문구만 학생용으로) |

노트 `payload` 모양(이 키들만 넣는다):

```
{
  kind: 'note',
  note: { id, studentName, subject, date, sessionNum, piece, technique, badge,
          feedback, homework, parentMsg(결정 2에 따라), youtubeUrl },
  student: { name, subject, type },
  teacher: { name }
}
```
`totalPass`, `usedPass`, `fee`, `bankName`, `accountNumber`, `accountHolder`, `attendanceStatus`는 **키 자체가 없어야** 한다.

### 1-2. 링크와 저장
- id: `'n_' + sha256Hex(getShareSecret() + '|' + base + '|note').slice(0, 32)` — 리포트 id(`r_`)와 겹치지 않고, 같은 노트는 어느 기기에서든 같은 링크.
- 저장: `fairy_shared_reports_v1`에 `{ id: n_..., user_id, payload }` upsert. 테이블·RLS·RPC 변경 없음.
- 수강생을 지울 때 클라우드 리포트도 지우는 곳(`index.html` 5503행 근처, `toShareReportId(id)` 목록)에 노트 id도 함께 넣는다. 안 넣으면 학생을 지워도 노트 링크가 계속 열린다.

### 1-3. 선생님 화면 (공유 시작점)
- 공유 모달(`#modal-share-link`) 위쪽에 두 칸 선택: **[학부모 리포트 · 수강료 포함] / [수업 노트 · 수강료 없음]**. 고르면 링크 주소·제목·[카카오톡 공유]·[미리보기]가 그 종류로 바뀐다.
- 노트 카드 하단(5241행 근처)에 작은 **[📒 수업 노트]** 버튼 추가 → 모달을 '수업 노트'가 선택된 상태로 연다. 기존 [카톡 카드 공유]는 지금처럼 리포트.
- 모달이 처음 열릴 때 기본값은 결정 1.

### 1-4. 카카오 카드
- 제목: `📒 {이름} 학생 • {N}회차 수업 노트` (성인은 `{이름}님`).
- 설명: `[과목] 곡 · N회차` / `🌟 뱃지` / `📝 과제` — **`(N/M회)` 같은 전체 횟수 없음.**
- 버튼: `수업 노트 보기`. 이미지는 지금 카드 이미지 그대로.

### 1-5. 열람 화면 (`share.html`)
- `payload.kind === 'note'`이면 노트 모드: 수강권 카드, 수강료·계좌 카드, 하단 [계좌번호 복사], 출결 배지를 **아예 그리지 않는다**(숨김이 아니라 제거하거나 렌더 생략).
- 혹시 노트 `payload`에 돈 관련 값이 섞여 들어와도 노트 모드에서는 읽지 않는다(이중 안전장치).
- 제목 배지 `📒 레슨요정 수업 노트`, 연습 가이드 라벨은 학생에게 말하는 말투로.
- `id`가 `n_`로 시작하는데 서버에서 못 찾으면, 지금처럼 이 기기의 `localStorage` 첫 노트로 대신 보여 주지 말고 “노트를 찾을 수 없어요” 안내를 띄운다(선생님 기기에서 계좌가 들어간 다른 노트가 뜨는 것 방지).

### 1-6. 이번에 하지 않는 것 (다음 후보)
- **학생별 '노트 모아보기' 고정 링크**: 학부모 고정 링크(`?p=`)처럼, 그 학생의 노트 전체를 수강료 없이 시간순으로. 새 RPC와 운영 DB SQL이 필요하므로 따로 한다.
- 노트를 이미지/PDF로 저장, 선생님만 보는 비공개 메모 칸.

---

## 2. 코디네이터(Claude) 지시

너는 이번 작업의 **코디네이터**다. `CLAUDE.md` 규칙 1~6과 `CONTEXT.md`를 먼저 읽는다. 사용자는 기획자이므로 질문과 보고는 쉬운 말로 한다.

### 2-1. Orca 준비
- Orca 명령은 `ORCA_CLI_COMMAND` 환경 변수가 있으면 그것을, 없으면 `/Applications/Orca.app/Contents/Resources/bin/orca`를 쓴다.
- 시작할 때 `<orca> skills get orchestration`으로 이 버전의 사용법을 한 번 읽고 따른다.
  - 워커 시작은 `orchestration worker-start --environment local ...`
  - 여러 줄 지시는 임시 파일로 만들어 `--spec-file`로 넘긴다(heredoc 금지, 이 파일은 커밋하지 않음).
  - 결과를 기다릴 때 확인 명령을 반복하지 말고 턴을 끝낸다. 끝나면 Orca가 깨워 준다.
- Codex 에이전트 id는 `codex`(OpenAI API 키 로그인). `insufficient_quota` 같은 잔액 오류가 나면 재시도하지 말고 사용자에게 알린 뒤, 사용자가 원하면 네가 직접 마무리한다.

### 2-2. [1] 사용자 결정 받기 (한 번에, 추천안을 첫 번째로)
1. **공유 모달을 열 때 기본 선택**
   - (추천) 학부모 리포트. 지금 쓰던 흐름이 그대로 유지되고, 노트는 일부러 골라야 나간다.
   - 다른 안: 성인 수강생은 수업 노트, 학생은 학부모 리포트.
2. **'학부모께 드리는 말씀'(`parentMsg`)을 노트에 넣을지**
   - (추천) 학생(아동)은 빼고, 성인은 '코칭 메시지'로 넣는다. 아동용 문구는 “어머님, …”처럼 보호자에게 쓴 말이라 학생 노트에 어색하다.
   - 다른 안: 둘 다 뺀다 / 둘 다 넣는다.
3. **회차 표시**
   - (추천) `5회차`만. 전체 횟수(`/8회`)는 결제 주기를 드러내서 뺀다.
   - 다른 안: 회차도 빼고 날짜만.
4. **노트에서 학생이 누를 버튼**
   - (추천) 응원 스탬프 + 홈 화면 추가는 남기고, 하단 바는 [확인 완료] 하나만.
   - 다른 안: 하단 바 없이 노트만.

답을 받으면 부록 A의 `{결정1}`~`{결정4}`에 그대로 넣는다.

### 2-3. [2] Codex 워커 시작
- 작업 공간: `--worktree new-child --name lesson-note-share`. 지시서는 **부록 A**.

### 2-4. [3] 리뷰 (Codex가 `worker_done` 하면 diff를 직접 읽는다)
꼭 볼 것:
- **노트 `payload` 만드는 함수에 돈 관련 키가 하나도 없는지**(기존 `buildReportSnapshot`을 복사한 뒤 지우는 방식이면 빠진 게 없는지 한 줄씩 대조). `getStudentFee`, `bankName`, `accountNumber`, `accountHolder`, `totalPass`, `usedPass`, `attendanceStatus`가 노트 경로에서 쓰이면 반려.
- 카카오 카드 설명·제목에 `/{totalPass}`가 남지 않았는지.
- 기존 리포트(`r_`) 경로의 동작·id 계산이 그대로인지(이미 보낸 링크가 깨지면 안 됨).
- 학생 삭제 시 클라우드 정리 목록(5503행 근처)에 노트 id가 들어갔는지.
- `share.html` 노트 모드가 돈 관련 카드를 그리지 않는지, `n_` id를 못 찾을 때 로컬 대체 노트로 빠지지 않는지.
- 사용자에게서 온 글자를 `innerHTML`로 넣는 새 코드가 있으면 `escapeHtml`을 거치는지.
- Tailwind 클래스를 새로 썼다면 `tailwind.css`도 다시 만들어 함께 커밋했는지.
- 동기화 대상 필드 목록(3595행 근처 `STORAGE_KEY_NOTES` 컬럼)이 바뀌지 않았는지(이번 작업은 노트 데이터 구조를 바꾸지 않는다).

고칠 점은 `orchestration send --to dispatch:<id>`로 Codex에게 돌려보낸다. 직접 고치지 않는다.

### 2-5. 로컬 확인 (병합 전, 네가 직접)
- `python3 server.py` 후, 로그인 없이 확인할 수 있는 방법: `share.html`은 주소의 `#d=`에 담긴 base64 JSON을 바로 읽는다(`getEmbeddedPayload`). 노트 모양 JSON과 **일부러 `fee`·`accountNumber`를 섞은 노트 JSON** 두 가지로 열어, 두 경우 모두 돈 관련 화면이 안 나오는지 본다. 리포트 모양 JSON으로는 기존 화면이 그대로인지 본다.
- 브라우저 콘솔 오류가 없는지 본다.
- 실제 저장 경로(로그인 → 노트 공유 → `get_shared_report`로 받은 JSON에 돈 관련 키가 없는지)는 로그인이 필요하므로, 실사이트 확인 단계에서 사용자에게 테스트 계정 로그인을 부탁해 함께 확인한다. 비밀번호는 사용자가 직접 입력한다.

### 2-6. [4] 마무리
- 리뷰·확인을 통과하면 `main`에 병합한다. **푸시는 아직 하지 않는다.**
- `index.html`·`share.html`이 바뀌었으므로 `sw.js` 캐시를 한 단계 올린다(규칙 3).
- `CONTEXT.md` 갱신: 변경 이력에 누가 무엇을 했는지(Codex 구현, Claude 리뷰·확인), 결정 4개, 확인 결과. 3장 핵심 결정에 “리포트(돈 포함)와 노트(돈 없음)는 링크 종류로 나눈다, 노트는 데이터에서 뺀다” 한 줄. 5장 남은 작업에 1-6의 다음 후보.
- 이 지시문 맨 위에 '완료' 표시.
- 커밋 후 사용자에게 **푸시 승인**을 받는다. 승인되면 푸시하고, 실사이트에서 캐시 버전 → 노트 공유 링크 열기 → RPC 응답에 돈 관련 키 없음 → 기존 리포트 링크 정상, 순서로 확인한다. 카톡 실기기 카드 확인은 사용자에게 부탁한다.
- 최종 보고: 결과, 근거(확인한 방법), 남은 일을 짧게.

---

## 부록 A. Codex 지시서 — 수업 노트 공유 구현

```
레슨요정: 수강료 없는 '수업 노트' 공유 (작업 공간 lesson-note-share)

먼저 AGENTS.md, CONTEXT.md, 그리고 docs/prompts/orca_lesson_note_share.md의 '1. 설계'를 읽어라.
너는 구현 담당 워커다. 이 작업 공간(브랜치)에서만 고치고 커밋한다.
CONTEXT.md·sw.js는 고치지 않는다. main 병합·푸시·운영 DB 실행은 하지 않는다.

사용자 결정:
1. 공유 모달 기본 선택: {결정1}
2. parentMsg를 노트에 넣을지: {결정2}
3. 회차 표시: {결정3}
4. 노트 하단 버튼: {결정4}

가장 중요한 규칙:
- 노트 payload에는 처음부터 돈 관련 값을 넣지 않는다. 화면에서 숨기는 것으로 대신하지 않는다.
  (get_shared_report RPC는 저장된 payload를 통째로 돌려주므로, 넣으면 링크를 가진 누구나 볼 수 있다.)
- 노트 payload에 없어야 할 키: totalPass, usedPass, fee, bankName, accountNumber, accountHolder, attendanceStatus
- 기존 학부모 리포트(r_ id, buildReportSnapshot, sendKakaoReportCard)의 결과와 id 계산은 바꾸지 않는다.
- 운영 DB·supabase_schema.sql은 바꾸지 않는다.

할 일 (index.html):
(1) 노트 id: toShareNoteId(localNoteId) = 'n_' + sha256Hex(getShareSecret() + '|' + base + '|note').slice(0, 32)
    (base는 toShareReportId와 같은 방식으로 구한다)
(2) buildNoteSnapshot(noteId): 설계 1-1의 payload 모양 그대로, 허용한 키만 새 객체로 만든다(리포트 객체를 복사해서 지우지 말 것).
(3) 저장: 노트 payload를 fairy_shared_reports_v1에 { id: n_..., user_id, payload, updated_at } upsert.
    기존 syncSharedReportToSupabase를 종류(kind)를 받도록 넓히거나 노트용 함수를 따로 만든다. 로그인·실패 처리는 기존과 같게.
(4) 링크 주소: https://lessonfairy.kr/share.html?id=<n_...>
(5) 카카오 카드: sendKakaoNoteCard(noteId) — 제목·설명·버튼 문구는 설계 1-4. Kakao.Share.sendDefault 호출 방식·이미지는 기존 함수와 같게.
    설명 문장에 전체 횟수(N/M회)가 들어가면 안 된다.
(6) 공유 모달(#modal-share-link, 1969행 근처): 상단에 [학부모 리포트 · 수강료 포함] / [수업 노트 · 수강료 없음] 선택.
    고르면 링크 입력칸, 제목·설명, [다시 복사하기], [카카오톡 공유], [미리보기]가 그 종류로 동작. 기본 선택은 결정 1.
    openShareLinkModal(noteId, kind)처럼 종류를 받을 수 있게 하고, 기존 호출은 그대로 동작해야 한다.
(7) 노트 카드 하단(5241행 근처)에 [📒 수업 노트] 버튼 → 모달을 '수업 노트' 선택 상태로 연다.
(8) 수강생 삭제 시 클라우드 정리(5503행 근처 toShareReportId 목록)에 toShareNoteId도 넣는다.

할 일 (share.html):
(9) payload.kind === 'note'면 노트 모드:
    - 수강권 카드(#report-pass-* 영역), 수강료·계좌 카드(#tuition-bill-card), 하단 [계좌번호 복사], 출결 배지를 그리지 않는다.
    - 노트 모드에서는 student.fee·teacher 계좌 값을 읽지도 않는다(값이 섞여 와도 무시).
    - 회차·parentMsg·하단 버튼은 결정 2~4대로. 제목 배지·라벨 문구는 학생에게 말하는 말투로.
    - document.title도 '수업 노트'로.
(10) ?id=가 n_로 시작하는데 RPC 결과가 없으면, localStorage 첫 노트로 대신 보여 주지 말고 "노트를 찾을 수 없어요" 안내를 띄운다.
(11) kind가 없거나 'report'면 지금과 완전히 똑같이 동작한다.

Tailwind 클래스를 새로 쓰거나 바꿨다면 npm install(처음 한 번) 후 npm run build:css를 돌리고 tailwind.css도 커밋한다.

확인 (증거로 보고):
- python3 server.py를 띄우고 가능하면 브라우저나 node로 확인한다. 방법과 결과를 적는다.
  ① buildNoteSnapshot이 만든 객체를 JSON으로 출력해 금지 키가 하나도 없음을 보인다(예시 노트 2개 이상, 학생 1·성인 1).
  ② share.html#d=<노트 JSON base64>로 열어 돈 관련 화면이 없음을 확인. 금지 키를 일부러 섞은 노트 JSON으로도 같은 결과인지.
  ③ share.html#d=<기존 리포트 JSON base64>로 열어 기존 화면(수강권·수강료·계좌)이 그대로인지.
  ④ 같은 노트에 대해 toShareReportId 결과가 수정 전과 같은지(수정 전 값과 비교).
  ⑤ 브라우저 콘솔 오류 없음.
- git diff --stat을 붙이고, 새로 만들거나 바꾼 함수 이름과 이유를 한 줄씩 적는다.

끝나면 worker_done으로 보고한다. 결정이 모호하거나 설계와 코드가 안 맞으면 추측하지 말고 ask로 코디네이터에게 묻는다.
```
