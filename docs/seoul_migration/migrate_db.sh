#!/bin/bash
# 레슨요정 DB 이사: 뭄바이(practice-fairy) → 서울(lessonfairy)
#
# 옮기는 것: public·fairy_backup 스키마(테이블·RLS 정책·RPC 함수·권한) + 데이터,
#           로그인 계정(auth.users·auth.identities·auth.mfa_factors, 계정 ID·비밀번호 해시 그대로)
# 옛 DB는 읽기만 한다. 새 DB에는 한 번의 트랜잭션으로 넣어서, 중간에 하나라도 실패하면 아무것도 남지 않는다.
#
# 사용법 (맥 터미널에서 사용자가 직접 실행, 비밀번호는 화면에 안 보이게 입력):
#   bash docs/seoul_migration/migrate_db.sh --dry-run   # 시험 실행: 끝까지 넣어 보고 마지막에 되돌림(ROLLBACK)
#   bash docs/seoul_migration/migrate_db.sh             # 실제 실행: COMMIT
#
# 필요: Postgres.app (https://postgresapp.com) 설치 — pg_dump/psql 17 이상

set -euo pipefail

MODE="commit"
[ "${1:-}" = "--dry-run" ] && MODE="rollback"

OLD_HOST="aws-0-ap-south-1.pooler.supabase.com"
OLD_USER="postgres.zpfcocrqvmrotuiwpkru"
NEW_HOST="aws-0-ap-northeast-2.pooler.supabase.com"
NEW_USER="postgres.hpuodvlkkbfvewzlswpo"
PORT=5432
DB=postgres

# Postgres.app 도구 찾기
for d in /Applications/Postgres.app/Contents/Versions/latest/bin /Applications/Postgres.app/Contents/Versions/*/bin; do
  if [ -x "$d/pg_dump" ]; then PGBIN="$d"; break; fi
done
if [ -z "${PGBIN:-}" ]; then
  echo "❌ Postgres.app을 찾지 못했어요. https://postgresapp.com 에서 설치한 뒤 다시 실행해 주세요."; exit 1
fi
PGVER=$("$PGBIN/pg_dump" --version | sed -E 's/[^0-9]*([0-9]+).*/\1/')
if [ "$PGVER" -lt 17 ]; then echo "❌ pg_dump 버전이 17 이상이어야 해요 (지금 $PGVER)."; exit 1; fi
echo "도구: $PGBIN (pg_dump $PGVER)"

WORK=$(mktemp -d)
chmod 700 "$WORK"
trap 'rm -rf "$WORK"' EXIT   # 덤프 파일(개인정보 포함)은 끝나면 지움. 원본은 옛 DB에 그대로 있음

echo
read -r -s -p "옛(뭄바이) DB 비밀번호: " OLDPW; echo
read -r -s -p "새(서울) DB 비밀번호: " NEWPW; echo
echo

old_psql() { PGPASSWORD="$OLDPW" "$PGBIN/psql" -h "$OLD_HOST" -p $PORT -U "$OLD_USER" -d $DB -X -q -v ON_ERROR_STOP=1 "$@"; }
new_psql() { PGPASSWORD="$NEWPW" "$PGBIN/psql" -h "$NEW_HOST" -p $PORT -U "$NEW_USER" -d $DB -X -q -v ON_ERROR_STOP=1 "$@"; }
old_dump() { PGPASSWORD="$OLDPW" "$PGBIN/pg_dump" -h "$OLD_HOST" -p $PORT -U "$OLD_USER" -d $DB "$@"; }

COUNT_SQL="
select 'auth.users' t, count(*) from auth.users
union all select 'auth.identities', count(*) from auth.identities
union all select 'auth.mfa_factors', count(*) from auth.mfa_factors
union all select n.nspname||'.'||c.relname, (xpath('/row/c/text()', query_to_xml(format('select count(*) as c from %I.%I', n.nspname, c.relname), false, true, '')))[1]::text::bigint
  from pg_class c join pg_namespace n on n.oid=c.relnamespace
  where c.relkind='r' and n.nspname in ('public','fairy_backup')
order by 1;"

echo "① 연결 확인"
old_psql -c "select 'old ok', current_setting('server_version');" -t
new_psql -c "select 'new ok', current_setting('server_version');" -t

echo "② 새 DB가 비어 있는지 확인"
NEW_TABLES=$(new_psql -t -A -c "select count(*) from pg_tables where schemaname in ('public','fairy_backup');")
NEW_USERS=$(new_psql -t -A -c "select count(*) from auth.users;")
if [ "$NEW_TABLES" != "0" ] || [ "$NEW_USERS" != "0" ]; then
  echo "❌ 새 DB에 이미 테이블($NEW_TABLES개) 또는 계정($NEW_USERS개)이 있어요. 중복을 막기 위해 멈춥니다."; exit 1
fi

echo "③ 옛 DB 개수 (이사 전)"
old_psql -c "$COUNT_SQL" | tee "$WORK/old_counts.txt"

echo "④ 옛 DB 복사본 만들기 (읽기만 함)"
old_dump --schema-only --no-owner --schema=public --schema=fairy_backup -f "$WORK/schema_raw.sql"
old_dump --data-only --table=auth.users --table=auth.identities --table=auth.mfa_factors -f "$WORK/auth_data.sql"
old_dump --data-only --schema=public --schema=fairy_backup -f "$WORK/public_data.sql"

# Supabase 기본 설정과 겹치거나 권한이 없는 줄은 뺀다 (새 프로젝트에 이미 있음)
grep -v -E '^(ALTER DEFAULT PRIVILEGES|COMMENT ON SCHEMA "?public"?|CREATE SCHEMA "?public"?;|ALTER SCHEMA "?public"? OWNER|SET transaction_timeout)' \
  "$WORK/schema_raw.sql" > "$WORK/schema.sql"

if [ "$MODE" = "commit" ]; then END="COMMIT;"; else END="ROLLBACK;"; fi

cat > "$WORK/restore.sql" <<EOF
\\set ON_ERROR_STOP 1
BEGIN;
\\i $WORK/schema.sql
SET LOCAL session_replication_role = replica;
\\i $WORK/auth_data.sql
\\i $WORK/public_data.sql
SET LOCAL session_replication_role = origin;
\\echo '--- 새 DB 개수 (넣은 직후, 트랜잭션 안) ---'
\\o $WORK/new_counts.txt
$COUNT_SQL
\\o
\\echo 'RPC 함수 확인:'
select proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname='public' and proname in ('get_shared_report','get_parent_student_status','delete_my_account') order by 1;
$END
EOF

echo "⑤ 새 DB에 넣기 (모드: $MODE)"
new_psql -f "$WORK/restore.sql"

echo "⑥ 개수 비교 (옛 DB vs 새 DB)"
if diff <(grep '|' "$WORK/old_counts.txt") <(grep '|' "$WORK/new_counts.txt") >/dev/null; then
  echo "✅ 모든 테이블 개수가 같아요."
  cat "$WORK/new_counts.txt"
else
  echo "⚠️ 개수가 달라요:"; diff <(grep '|' "$WORK/old_counts.txt") <(grep '|' "$WORK/new_counts.txt") || true
  [ "$MODE" = "commit" ] && echo "   (이미 COMMIT됨 — 에이전트에게 이 화면을 알려 주세요)"
fi

if [ "$MODE" = "commit" ]; then
  new_psql -c "NOTIFY pgrst, 'reload schema';"
  echo "✅ 이사 완료 (COMMIT). API가 새 함수를 바로 보도록 새로고침 신호도 보냈어요."
else
  echo "✅ 시험 실행 성공 — 되돌렸기 때문에 새 DB는 여전히 비어 있어요. 이제 --dry-run 없이 다시 실행하세요."
fi
