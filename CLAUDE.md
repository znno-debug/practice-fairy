# 에이전트 공통 지침 — 레슨요정 (Lesson Fairy)

> 이 파일은 `CLAUDE.md`(Claude Code), `GEMINI.md`(Antigravity), `AGENTS.md`(Codex)에 **똑같은 내용**으로 들어 있다.

## 필수 규칙

1. **작업 시작 전 `CONTEXT.md`를 먼저 읽는다.** 인프라, 파일 구성, 결정 사항, 남은 작업을 확인한 뒤 시작한다.
2. **작업이 끝나면 곧바로 `CONTEXT.md`를 갱신한다.** 변경 사항은 "변경 이력"에, 남은 할 일은 "남은 마무리 작업" 체크리스트에 반영한다.
3. **`index.html` 또는 `share.html`을 수정하면 `sw.js`의 캐시 버전을 한 단계 올린다.** (`CACHE_NAME = 'fairy-cache-vN'` → `vN+1`, 첫 줄 주석도 함께 수정.) 모바일에 구버전 캐시가 남지 않게 하기 위함이다.
3-1. **HTML에서 Tailwind 클래스를 새로 쓰거나 바꾸면 `npm run build:css`로 `tailwind.css`를 다시 만들어 함께 커밋한다.** 다시 만들지 않으면 새 클래스가 화면에 적용되지 않는다. (처음 한 번 `npm install`. 설정은 `tailwind.config.js`.)
3-2. **화면(UI)을 만들거나 고칠 때는 `docs/DESIGN.md`의 색·글자 크기·간격·공통 컴포넌트를 따른다.** 브라우저 기본 `alert()`/`confirm()` 대신 `appAlert()`/`appConfirm()`, 글자는 11px 이상. 새 기준을 정하면 `DESIGN.md`도 함께 고친다. 기능 방향은 `docs/PRD.md`를 기준으로 한다.
4. **`build_icons.py`, `supabase_schema.sql`, `icons/` 폴더는 핵심 자산이다. 임의로 삭제하지 않는다.**
5. **프로젝트 규칙이 바뀌면 `CLAUDE.md`·`GEMINI.md`·`AGENTS.md` 세 파일을 항상 같은 내용으로 맞춘다.**
6. **여러 에이전트가 함께 일할 때 (Orca)** — 역할과 순서는 `docs/prompts/`의 그 회차 지시문을 따른다.
   - `index.html`은 한 번에 한 에이전트만 고친다(파일 하나에 앱 전체가 있어 동시에 고치면 충돌한다). 워커는 자기 작업 공간(브랜치)에서만 고친다.
   - `CONTEXT.md` 갱신, `sw.js` 캐시 버전 올리기, `main` 병합·푸시는 **코디네이터만** 한다. 워커는 바꾼 내용과 확인 결과를 보고만 한다(규칙 2·3은 코디네이터가 병합할 때 처리).
   - 운영 DB 변경(SQL 실행·데이터 삭제), `main` 푸시(=실사이트 배포), 외부 콘솔 설정 변경은 **사용자 승인 후**에만 한다. 운영 DB를 바꾸기 전에는 먼저 `bash docs/backup/backup_db.sh`로 백업한다.
   - 비밀번호·비밀 키는 에이전트가 입력하지 않는다. 사용자가 직접 입력한다.

## 참고

- 사용자는 기획자에 가까우므로 설명은 쉬운 서비스/비즈니스 언어로 한다.
- 배포: GitHub Pages(`main` 푸시). 로컬 테스트: `python3 server.py`.
- 앱 로직은 대부분 `index.html` 한 파일에 있다. 수정 전에 관련 함수를 `grep`으로 찾는다.
