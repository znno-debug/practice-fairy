#!/bin/bash
# 레슨요정 이용 통계 (PRD 7장 성공 기준) — 운영 DB를 '읽기만' 한다. 서비스에 영향 없음.
#
# 사용법 (맥 터미널):
#   bash docs/stats/stats.sh                 # 최근 28일
#   DAYS=7 bash docs/stats/stats.sh          # 최근 7일
#   STATS_EXCLUDE="me@a.com,test@b.com" bash docs/stats/stats.sh   # 운영자·테스트 계정 빼고 보기
#   (또는 docs/stats/exclude.local 파일에 한 줄에 하나씩 적어 두면 자동 적용)
#
# 출력에는 숫자만 나오고 이메일·이름은 나오지 않는다.
# 비밀번호: 백업 스크립트(docs/backup/backup_db.sh)가 키체인에 저장한 것을 같이 쓴다.
# 기록 방식: docs/sql/2026-12-03_usage_events.sql (표 fairy_events_v1, 공유 열람은 RPC log_public_view), 앱 index.html trackEvent(), share.html logLinkView()

set -euo pipefail
HOST="${LESSONFAIRY_DB_HOST:-aws-0-ap-northeast-2.pooler.supabase.com}"
USER_NAME="${LESSONFAIRY_DB_USER:-postgres.hpuodvlkkbfvewzlswpo}"
PORT="${LESSONFAIRY_DB_PORT:-5432}"
DAYS="${DAYS:-28}"
# 제외할 계정: ① 터미널에서 STATS_EXCLUDE="a@a.com,b@b.com" 로 직접 넣거나
#            ② 이 맥에만 두는 파일 docs/stats/exclude.local 에 한 줄에 하나씩 적어 둠(깃에 안 올라감, # 줄은 무시).
# 둘 다 있으면 합쳐서 적용한다.
EXCLUDE="${STATS_EXCLUDE:-}"
EXCLUDE_FILE="$(cd "$(dirname "$0")" && pwd)/exclude.local"
if [ -f "$EXCLUDE_FILE" ]; then
  FROM_FILE=$(grep -v '^[[:space:]]*#' "$EXCLUDE_FILE" | tr -d '\r' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | grep . | paste -sd, - || true)
  [ -n "$FROM_FILE" ] && EXCLUDE="${EXCLUDE:+$EXCLUDE,}$FROM_FILE"
fi

for d in /Applications/Postgres.app/Contents/Versions/latest/bin /Applications/Postgres.app/Contents/Versions/*/bin; do
  if [ -x "$d/psql" ]; then PGBIN="$d"; break; fi
done
[ -z "${PGBIN:-}" ] && { echo "❌ Postgres.app이 필요해요 (https://postgresapp.com)"; exit 1; }

PW=$(security find-generic-password -a "$USER_NAME" -s lessonfairy-db-backup -w 2>/dev/null || true)
if [ -z "$PW" ]; then read -r -s -p "레슨요정(서울) DB 비밀번호: " PW; echo; fi
export PGPASSWORD="$PW" PGSSLMODE="${LESSONFAIRY_DB_SSLMODE:-require}"

echo "📊 레슨요정 이용 통계 — 최근 ${DAYS}일 (한국 시간 기준)$( [ -n "$EXCLUDE" ] && echo ", 제외 계정 $(echo "$EXCLUDE" | tr ',' '\n' | grep -c .)개")"
"$PGBIN/psql" -h "$HOST" -p "$PORT" -U "$USER_NAME" -d postgres -X -q -v ON_ERROR_STOP=1 \
  -v days="$DAYS" -v exclude="$EXCLUDE" <<'SQL'
\pset footer off
SET TIME ZONE 'Asia/Seoul';
CREATE TEMP VIEW t_users AS
  SELECT id, created_at FROM auth.users
   WHERE NOT (lower(email) = ANY (string_to_array(lower(replace(:'exclude', ' ', '')), ',')));
CREATE TEMP VIEW t_events AS
  SELECT e.* FROM public.fairy_events_v1 e JOIN t_users u ON u.id = e.user_id;
-- 예시 수강생(로컬 id s1~s4)이 아닌 '내 수강생'
CREATE TEMP VIEW t_real_students AS
  SELECT s.* FROM public.fairy_students_v1 s JOIN t_users u ON u.id = s.user_id
   WHERE s.id !~ '(^|_)s[1-4]$';

\echo
\echo '① 가입한 선생님 (목표: 출시 후 4주 30명)'
SELECT count(*) AS "전체", count(*) FILTER (WHERE created_at > now() - make_interval(days => :days)) AS "기간 내 새 가입"
  FROM t_users;

\echo '② 내 수강생 1명 이상 등록한 비율 (목표 60%)'
SELECT count(DISTINCT u.id) AS "선생님", count(DISTINCT s.user_id) AS "등록함",
       coalesce(round(100.0 * count(DISTINCT s.user_id) / nullif(count(DISTINCT u.id), 0)), 0) || '%' AS "비율"
  FROM t_users u LEFT JOIN t_real_students s ON s.user_id = u.id;

\echo '③ 주별: 앱을 연 선생님 / 주 3일 이상 출결 기록한 선생님 (목표: 4주차 40%)'
WITH weeks AS (SELECT generate_series(date_trunc('week', now()) - interval '3 weeks', date_trunc('week', now()), interval '1 week') AS wk),
att AS (SELECT user_id, date_trunc('week', created_at) AS wk, count(DISTINCT created_at::date) AS days
          FROM t_events WHERE event = 'attendance_mark' AND coalesce((props->>'sample')::boolean, false) = false
         GROUP BY 1, 2),
opened AS (SELECT date_trunc('week', created_at) AS wk, count(DISTINCT user_id) AS n FROM t_events WHERE event = 'app_open' GROUP BY 1)
SELECT to_char(w.wk, 'MM/DD') || ' 주' AS "주 시작", coalesce(o.n, 0) AS "앱 연 선생님",
       (SELECT count(*) FROM att a WHERE a.wk = w.wk AND a.days >= 3) AS "주3일+ 출결",
       coalesce(round(100.0 * (SELECT count(*) FROM att a WHERE a.wk = w.wk AND a.days >= 3) / nullif(o.n, 0)), 0) || '%' AS "비율"
  FROM weeks w LEFT JOIN opened o ON o.wk = w.wk ORDER BY w.wk;

\echo '④ 수강료 안내 문구 보내기·복사 (목표: 활성 선생님 1명당 월 1회+)'
WITH act AS (SELECT count(DISTINCT user_id) AS n FROM t_events WHERE created_at > now() - make_interval(days => :days))
SELECT count(*) AS "횟수", count(DISTINCT user_id) AS "쓴 선생님", (SELECT n FROM act) AS "활성 선생님",
       round(count(*)::numeric / nullif((SELECT n FROM act), 0), 1) AS "1명당"
  FROM t_events WHERE event IN ('tuition_msg_share', 'tuition_msg_copy') AND created_at > now() - make_interval(days => :days);

\echo '⑤ 학부모·수강생 링크 열람 (목표: 선생님 1명당 월 2회)'
SELECT CASE WHEN event = 'parent_link_view' THEN '학부모 고정 링크' WHEN props->>'kind' = 'note' THEN '수업 노트' ELSE '레슨 리포트' END AS "링크 종류", count(*) AS "열람", count(DISTINCT user_id) AS "선생님 수",
       round(count(*)::numeric / nullif(count(DISTINCT user_id), 0), 1) AS "1명당"
  FROM t_events WHERE event IN ('report_view', 'parent_link_view') AND created_at > now() - make_interval(days => :days)
 GROUP BY 1 ORDER BY 2 DESC;

\echo '⑥ 기능별 사용 횟수'
SELECT event AS "기능", count(*) AS "횟수", count(DISTINCT user_id) AS "선생님 수"
  FROM t_events WHERE created_at > now() - make_interval(days => :days)
 GROUP BY 1 ORDER BY 2 DESC;
SQL
