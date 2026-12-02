# DESIGN.md — 레슨요정 디자인 기준

> 화면을 새로 만들거나 고칠 때 지키는 **공통 약속**이다. 사람과 AI 에이전트 모두 이 문서를 먼저 본다.
> 만든 날: 2026-12-03 (부기 「앱 디자인 시스템 구축 가이드」 방식: 이미 만든 앱의 화면·코드를 살펴 기준을 뽑아냄)
>
> 표기: **[확인]** = 지금 코드에서 실제로 쓰고 있는 값 · **[시작값]** = 이번에 새로 정한 값(정답이 아니라 출발점, 써 보며 고친다)
>
> 단위: 웹(CSS) `px` = iOS `pt` = Android `dp`(글자는 `sp`). 앱으로 포장(Capacitor)해도 같은 숫자를 그대로 쓴다.

---

## 0. 원칙

1. **같은 역할 = 같은 모양.** 버튼·카드·배지·창은 아래 컴포넌트를 다시 쓴다. 역할이 다르면 억지로 똑같이 만들지 않는다.
2. **선생님은 바쁘다.** 한 손으로, 수업 사이 1분 안에 끝나야 한다 → 큰 터치 영역, 결론 먼저, 짧은 문장.
3. **돈 이야기는 조심스럽게.** 수강료·계좌는 rose(브랜드색)가 아니라 정보로 보여 주고, 경고색은 "지금 해야 할 일"에만 쓴다.
4. **새 Tailwind 클래스를 쓰면 `npm run build:css`** (CLAUDE.md 규칙 3-1).

---

## 1. 컬러 (역할별)

| 역할 | 값 | Tailwind | 쓰는 곳 | |
| :--- | :--- | :--- | :--- | :--- |
| 브랜드 메인 | `#e11d48` | `brand-500` | 주요 버튼, 선택된 탭, 강조 숫자 | [확인] |
| 브랜드 진하게(눌림·hover) | `#be123c` | `brand-600` | 주요 버튼 hover, 브랜드 글자 | [확인] |
| 브랜드 아주 옅게 | `#fdf4f5` / `#fbe8eb` | `brand-50` / `brand-100` | 선택 배경, 브랜드 배지 배경 | [확인] |
| 보조(학생·학부모·연결) | `#6366f1` / `#4f46e5` | `accent-500/600`, `indigo-*` | 학부모 링크, 로그인·클라우드 표시 | [확인] |
| 연습·성인반 | purple 계열 | `purple-50~700` | 마이 연습실, 성인반 배지 | [확인] |
| 화면 배경 | `#f8fafc` | `slate-50` | `<body>` | [확인] |
| 표면(카드·입력칸) | `#ffffff` | `white` | 카드, 모달, 입력칸 | [확인] |
| 글자 – 주요 | `#0f172a` | `slate-900` | 제목, 본문 | [확인] |
| 글자 – 보조 | `#64748b` | `slate-500` (`slate-400`도 CSS로 이 색으로 보정됨) | 설명, 날짜 | [확인] |
| 테두리·구분선 | `#e2e8f0` / `#f1f5f9` | `slate-200` / `slate-100` | 카드 테두리, 구분선 | [확인] |
| 완료(출석) | `#10b981` | `emerald-500` | 출석, 성공 | [확인] |
| 주의(당일취소·수강료 임박) | `#f59e0b` | `amber-500` | 당일취소, 예시 데이터, 수강료 안내 | [확인] |
| 오류·삭제(결석) | `#f43f5e` / `#e11d48` | `rose-500/600` | 결석, 삭제 버튼, 오류 | [확인] |
| 보강 | `#3b82f6` | `blue-500` | 보강 | [확인] |
| 상단 바·주소창 색 | `#ffffff` | — | `index.html` `theme-color`, `manifest.json` `theme_color` | [시작값] 12-03: 흰 헤더와 맞춤(전엔 indigo `#4f46e5`) |
| 앱 아이콘·시작 화면 배경 | `#7C3AED` | `violet-600` | 아이콘 배경, `manifest.json` `background_color` | [확인] 12-03 새 아이콘 |

**5대 출결 색은 고정**: 출석 emerald · 당일취소 amber · 결석 rose · 순연 slate · 보강 blue (`AN_STATUS_GROUPS`, 캘린더 범례와 같음). 새 화면에서도 같은 색을 쓴다.

**앱 아이콘 (12-03 새로 만듦, '날개 요정')**: 보라 `#7C3AED` 배경 + 흰 둥근 요정 + 연보라 날개 `#DDD6FE` + 머리 위 노란 별 `#FBBF24`, 눈·입 `#1F2937`, 볼 `#F9A8D4`. 원본은 `build_icons.py`(실행하면 `icons/` 전부 다시 만듦), 시안은 `docs/assets/icon_drafts/compare.html`. 화면 로고(로그인·헤더·share·privacy)도 `icons/icon.svg`를 씀. 아이콘은 보라, 화면 메인색은 rose로 **역할을 나눔**(아이콘 = 브랜드 얼굴, rose = 행동 버튼).

**다크 모드**: 아직 없음. 만들 때는 위 표에 다크 값 열을 추가한다(부기 가이드 예: 표면 `#1C1C1E`, 배경 `#000000`, 테두리 `#2C2C2E`). [시작값]

---

## 2. 타이포그래피

글꼴: **Pretendard** (CDN `pretendard@v1.3.9`), 대체 글꼴 `ui-sans-serif, system-ui`. [확인]

| 단계 | 크기 / 굵기 | Tailwind | 쓰는 곳 | |
| :--- | :--- | :--- | :--- | :--- |
| 큰 숫자 | 24–30 / Black·Bold | `text-2xl~3xl font-black` | 대시보드 숫자(오늘 레슨 0건) | [확인] |
| 제목 1 | 18–20 / Bold | `text-lg~xl font-bold` | 화면 제목 | [확인] |
| 제목 2 | 16 / Bold | `text-base font-bold` | 카드·모달 제목, 학생 이름 | [확인] |
| 본문 | 14 / Medium·Regular | `text-sm` | 창 안 설명, 버튼 글자 | [확인] |
| 작은 본문 | 12 / Medium·Semibold | `text-xs` | 카드 안 설명(가장 많이 씀, 280곳) | [확인] |
| 배지·보조 | **11** / Bold | `text-[11px]` | 배지, 범례, 하단 탭 이름 | [시작값] **최소 글자 크기 11px** |

- **11px보다 작은 글자는 쓰지 않는다.** (12-03: `text-[10px]` 74곳 → `text-[11px]`. 데스크톱 캘린더 칸의 `md:text-[10px]` 한 곳만 예외)
- 문장으로 읽는 설명은 가능하면 12px(`text-xs`) 이상. 11px는 배지·짧은 꼬리표만.
- 아이폰에서 입력칸을 누를 때 화면이 커지지 않도록 모바일 입력 글자는 16px (`index.html` `<style>`에 있음). [확인]

---

## 3. 레이아웃

| 항목 | 값 | |
| :--- | :--- | :--- |
| 화면 좌우 여백 | 16px (`main.px-4`) | [확인] 부기 가이드 예시는 20. 지금 16 유지(한 화면에 정보가 많은 관리 앱이라) |
| 최대 폭 | `max-w-6xl` (본문), 모달 `max-w-sm~lg` | [확인] |
| 카드 모서리 | 16px (`rounded-2xl`) — 큰 카드·모달 / 12px (`rounded-xl`) — 버튼·입력칸·카드 안 묶음 | [확인] |
| 카드 안쪽 여백 | 16–24px (`p-4`~`p-6`) | [확인] |
| 카드 사이 간격 | 12–16px (`gap-3`/`space-y-4`) | [확인] |
| 배지 | `rounded-full px-2 py-0.5` | [확인] |
| 터치 영역 | 주요 버튼 높이 **44px 이상** (`min-h-[44px]` 또는 `py-3`) | [시작값] Apple 권장 44pt / Android 48dp |
| 하단 탭 | 모바일에서 화면 아래 고정, 본문 아래쪽 여백 `pb-32` | [확인] |

**모달(창) 배치 규칙** (12-02 확정): 바깥은 `fixed inset-0 overflow-y-auto flex items-start justify-center p-4`, 안쪽 상자는 `my-auto min-w-0 w-full max-w-* rounded-2xl`. `items-center`를 쓰면 내용이 길 때 위가 잘린다. [확인]

---

## 4. 공통 컴포넌트

| 컴포넌트 | 쓰는 법 | 위치 | |
| :--- | :--- | :--- | :--- |
| **토스트** (짧은 완료 안내) | `showToast('저장했어요 ✓')` — 2.5초 뒤 사라짐, 화면낭독기에 읽힘(`role="status"`) | `index.html` `#toast`, `showToast()` | [확인] 12-03 연달아 띄워도 앞 타이머가 새 토스트를 일찍 숨기지 않게 수정 |
| **안내 창** | `appAlert('메시지', { title })` — 확인 버튼 하나. 오류·막힘 안내용 | `#app-dialog`, `appAlert()` | [시작값] 12-03 새로 만듦 |
| **확인 창** | `if (!(await appConfirm('메시지', { title, confirmText, cancelText, danger })))  return;` | `#app-dialog`, `appConfirm()` | [시작값] 12-03 새로 만듦 |
| 모달 | `openModal('modal-xxx')` / `closeModal('modal-xxx')`, id는 `modal-`로 시작(Esc로 닫힘) | `index.html` | [확인] |
| 주요 버튼 | `bg-brand-500 hover:bg-brand-600 text-white font-bold rounded-xl py-3` | | [확인] |
| 보조 버튼 | `bg-slate-100 hover:bg-slate-200 text-slate-700 font-bold rounded-xl` | | [확인] |
| 위험 버튼(삭제) | `bg-rose-600 hover:bg-rose-700 text-white` — 확인 창에서는 `danger: true` | | [시작값] |
| 카드 | `bg-white rounded-2xl border border-slate-200 shadow-sm p-4~6` | | [확인] |
| 배지 | `text-[11px] font-bold px-2 py-0.5 rounded-full bg-○-50 text-○-700 border border-○-200` + 줄바꿈 방지 `whitespace-nowrap` | | [확인] |
| 빈 화면 | 회색 아이콘 + "예정된 수업 일정이 없습니다." 한 줄 + (가능하면) 다음 행동 버튼 | 캘린더·노트 목록 | [확인] |
| **여러 개 고르기 칩** | `initChipPicker(id, '피아노, 보컬')` / `getChipPickerValue(id)` — 목록(`SUBJECT_OPTIONS`) + '+ 직접 입력'. 고른 칩은 brand 테두리 + ✓. 높이 36px 이상 | 지도 분야·수강 과목 | [시작값] 12-03 |
| 목록에서 고르기(드롭다운) | 분류에 쓰는 값(학년/구분)은 자유 입력 대신 `<select>` + 맨 끝 '직접 입력…' | 학년/구분 | [시작값] 12-03 |
| 반복 입력 묶음 | 줄마다 흰 카드 + 오른쪽 위 [대표로]·[삭제], 아래에 점선 '+ 추가' 버튼 | 입금 계좌 | [시작값] 12-03 |

**브라우저 기본 `alert()` / `confirm()` / `prompt()`는 쓰지 않는다.** 앱 안에서는 'lessonfairy.kr 내용:' 같은 제목이 붙고 디자인이 달라 웹사이트처럼 보인다(앱 심사 4.2 '웹사이트를 감싼 앱' 인상). 12-03에 `index.html`의 alert 12곳·confirm 5곳을 모두 바꿨다.

확인 창 쓰는 법:
- 되돌릴 수 없는 일(삭제, 링크 재발급)은 `danger: true` → 빨간 버튼 + 초점이 '취소'에 먼저 감(실수로 Enter 방지).
- 버튼 글자는 "확인" 대신 **할 일 그대로**("삭제", "새로 발급", "불러오기").
- 바깥 어두운 곳을 누르거나 Esc를 누르면 '취소'로 처리.

---

**좁은 자리 규칙 (12-03)**
- 이름·과목·배지가 한 줄에 같이 있으면 `flex-wrap` + `min-w-0`, 오른쪽 배지는 `shrink-0`.
- 버튼 글자는 두 줄로 꺾이지 않게 `whitespace-nowrap` (특히 제목 옆 주요 버튼).
- 정보 사이 구분점 `•`은 **뒤 항목에 붙여** 줄바꿈될 때 줄 끝에 점만 남지 않게.
- 과목이 여러 개면 좁은 자리(캘린더 칸)에는 `subjectShort()` → '피아노 외 2'.
- 떠 있는 안내 배너(앱 설치)는 `z-40` — 창(`z-50`)을 가리지 않게.

## 5. 화면 상태

| 상태 | 기준 |
| :--- | :--- |
| 기본 / 눌림 | 눌림은 한 단계 진한 색(`hover:bg-*-600`), 모바일은 `-webkit-tap-highlight-color: transparent` |
| 선택 | 브랜드 옅은 배경 + 브랜드 테두리(`border-2 border-brand-500 bg-brand-50`) |
| 포커스(키보드) | 3px rose 테두리 (`:focus-visible`, `index.html` `<style>`) [확인] |
| 사용할 수 없음 | 진행 중 버튼은 눌린 동안 `disabled` [확인]. 모양은 곳마다 다름(`opacity-50`/`opacity-60`/`bg-slate-200`) [확인] → 새로 만들 때는 `disabled:opacity-50 disabled:cursor-not-allowed`로 통일 [시작값] |
| 불러오는 중 | 동기화 배지에 `animate-pulse` [확인] |
| 내용 없음 | 4장 '빈 화면' |
| 오류 | 무엇이 안 됐는지 + 사용자가 할 일 한 문장("인터넷 연결을 확인한 뒤 다시 시도해 주세요.") → `appAlert` |

---

## 6. 적용 예시 — 수강생 삭제

```js
const ok = await appConfirm(
  `${student.name} 수강생을 삭제할까요?\n\n삭제하면 되돌릴 수 없어요.`,
  { title: '수강생 삭제', confirmText: '삭제', danger: true }
);
if (!ok) return;
```
→ 흰 카드(16px 모서리) · ⚠️ 원형 아이콘 · 제목 16px Bold · 본문 14px · [취소 | 삭제(빨강)] 높이 44px 이상.

---

## 7. 다음에 정할 것 (아직 기준 없음)

- [ ] 다크 모드 색 값
- [x] 아이콘 방향 → 보라 '날개 요정'으로 결정 (12-03)
- [ ] 화면 좌우 여백 16 → 20 여부 (앱 포장 후 실기기로 보고 결정)
- [ ] 바텀 시트(아래에서 올라오는 창)를 모바일 모달 기본으로 할지
