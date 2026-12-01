#!/bin/bash
# 레슨요정 DB 정기 백업 (서울 Supabase `lessonfairy` → 이 맥의 폴더)
#
# 무엇을 하나: 운영 DB를 '읽기만' 해서 복사본 파일을 만든다. 서비스에는 아무 영향이 없다.
#   - db.dump    : 앱 데이터 전부(선생님 프로필·수강생·수업·노트·연습·질문·공유 리포트·학부모 링크)
#                  + 표 구조·보안 규칙(RLS)·RPC 함수. fairy_backup(예전 정리 때 남긴 백업)도 포함
#   - auth.sql   : 로그인 계정(계정 ID·이메일·비밀번호 암호값·카카오/구글 연결). 계정 ID가 그대로여야
#                  이미 보낸 학부모 링크·리포트 링크가 복원 후에도 열린다
#   - counts.txt : 백업 당시 표마다 몇 줄이었는지 (복원 후 비교용)
#
# 사용법 (맥 터미널에서 직접 실행):
#   bash docs/backup/backup_db.sh
#
# 저장 위치: ~/레슨요정-DB백업/<날짜_시각>/  (저장소 밖. 개인정보라 GitHub에 올라가면 안 됨)
#            최근 12개만 남기고 더 오래된 백업 폴더는 자동으로 지운다 (KEEP 값으로 조절)
# DB 비밀번호: Supabase 대시보드 > Project Settings > Database 의 비밀번호(비밀번호 관리자에 저장한 것).
#            처음 실행할 때 맥 '키체인'에 저장해 두면 다음부터는 묻지 않는다(선택).
# 필요: Postgres.app (https://postgresapp.com)
# 복원 방법: docs/backup/README.md

set -euo pipefail

# (LESSONFAIRY_DB_* 값은 시험용 DB로 점검할 때만 쓴다. 평소에는 비워 둔다)
HOST="${LESSONFAIRY_DB_HOST:-aws-0-ap-northeast-2.pooler.supabase.com}"
USER_NAME="${LESSONFAIRY_DB_USER:-postgres.hpuodvlkkbfvewzlswpo}"
PORT="${LESSONFAIRY_DB_PORT:-5432}"
DB=postgres
BACKUP_ROOT="${LESSONFAIRY_BACKUP_DIR:-$HOME/레슨요정-DB백업}"
KEEP=12
KEYCHAIN_SERVICE="lessonfairy-db-backup"

# Postgres.app 도구 찾기
for d in /Applications/Postgres.app/Contents/Versions/latest/bin /Applications/Postgres.app/Contents/Versions/*/bin; do
  if [ -x "$d/pg_dump" ]; then PGBIN="$d"; break; fi
done
if [ -z "${PGBIN:-}" ]; then
  echo "❌ Postgres.app을 찾지 못했어요. https://postgresapp.com 에서 설치한 뒤 다시 실행해 주세요."; exit 1
fi

# 비밀번호: 키체인에 있으면 사용, 없으면 묻기
PW=$(security find-generic-password -a "$USER_NAME" -s "$KEYCHAIN_SERVICE" -w 2>/dev/null || true)
if [ -z "$PW" ]; then
  read -r -s -p "레슨요정(서울) DB 비밀번호: " PW; echo
  [ -z "$PW" ] && { echo "❌ 비밀번호가 비어 있어요."; exit 1; }
  SAVE_PW=1
fi

export PGPASSWORD="$PW" PGSSLMODE="${LESSONFAIRY_DB_SSLMODE:-require}"
psql_() { "$PGBIN/psql" -h "$HOST" -p "$PORT" -U "$USER_NAME" -d $DB -X -q -v ON_ERROR_STOP=1 "$@"; }
dump_() { "$PGBIN/pg_dump" -h "$HOST" -p "$PORT" -U "$USER_NAME" -d $DB "$@"; }

echo "① 연결 확인"
if ! psql_ -t -A -c "select 'ok';" >/dev/null 2>"/tmp/lessonfairy_backup_err.$$"; then
  echo "❌ DB에 연결하지 못했어요:"; sed 's/^/   /' "/tmp/lessonfairy_backup_err.$$"; rm -f "/tmp/lessonfairy_backup_err.$$"
  echo "   비밀번호가 틀렸거나, 무료 플랜이라 프로젝트가 일시 정지됐을 수 있어요(대시보드에서 Restore)."
  [ -z "${SAVE_PW:-}" ] && echo "   키체인에 저장된 비밀번호가 바뀌었다면: security delete-generic-password -s $KEYCHAIN_SERVICE"
  exit 1
fi
rm -f "/tmp/lessonfairy_backup_err.$$"

if [ -n "${SAVE_PW:-}" ]; then
  read -r -p "다음부터 묻지 않도록 이 비밀번호를 맥 키체인에 저장할까요? (y/N) " ANS
  if [ "$ANS" = "y" ] || [ "$ANS" = "Y" ]; then
    security add-generic-password -U -a "$USER_NAME" -s "$KEYCHAIN_SERVICE" -w "$PW" && echo "   키체인에 저장했어요 (이름: $KEYCHAIN_SERVICE)."
  fi
fi

STAMP=$(date +%Y-%m-%d_%H%M)
OUT="$BACKUP_ROOT/$STAMP"
umask 077                      # 나만 읽을 수 있는 파일로 만든다
mkdir -p "$OUT"
trap '[ -f "$OUT/.done" ] || { echo "⚠️ 중간에 멈춰서 미완성 백업 폴더를 지웁니다: $OUT"; rm -rf "$OUT"; }' EXIT

echo "② 표마다 줄 수 기록"
psql_ -c "
select 'auth.users' as \"표\", count(*) as \"줄 수\" from auth.users
union all select 'auth.identities', count(*) from auth.identities
union all select 'auth.mfa_factors', count(*) from auth.mfa_factors
union all select n.nspname||'.'||c.relname, (xpath('/row/c/text()', query_to_xml(format('select count(*) as c from %I.%I', n.nspname, c.relname), false, true, '')))[1]::text::bigint
  from pg_class c join pg_namespace n on n.oid=c.relnamespace
  where c.relkind='r' and n.nspname in ('public','fairy_backup')
order by 1;" > "$OUT/counts.txt"

echo "③ 앱 데이터 + 구조 복사 (db.dump)"
dump_ -Fc --no-owner --schema=public --schema=fairy_backup -f "$OUT/db.dump"

echo "④ 로그인 계정 복사 (auth.sql)"
dump_ --data-only --table=auth.users --table=auth.identities --table=auth.mfa_factors -f "$OUT/auth.sql"

echo "⑤ 백업 파일 점검"
TABLES=$("$PGBIN/pg_restore" --list "$OUT/db.dump" | grep -c "TABLE DATA" || true)
USERS=$(grep -c "^COPY auth.users\|^INSERT INTO auth.users" "$OUT/auth.sql" || true)
if [ "$TABLES" -lt 9 ] || [ "$USERS" -lt 1 ]; then
  echo "❌ 백업 파일이 이상해요 (데이터 표 ${TABLES}개, 계정 블록 ${USERS}개). 이 화면을 에이전트에게 보여 주세요."; exit 1
fi
touch "$OUT/.done"

# 오래된 백업 정리: 날짜 이름 폴더 중 완성된 것만 세고, 최근 KEEP개를 넘는 것만 지운다
ls -1d "$BACKUP_ROOT"/20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]_[0-9][0-9][0-9][0-9] 2>/dev/null | sort -r | tail -n +$((KEEP + 1)) |
  while IFS= read -r d; do
    [ -f "$d/db.dump" ] || continue      # 백업 폴더가 맞는 것만
    rm -rf "$d"; echo "   오래된 백업 삭제: $(basename "$d")"
  done

echo
echo "✅ 백업 완료: $OUT"
echo "   데이터 표 ${TABLES}개, 크기 $(du -sh "$OUT" | cut -f1)"
cat "$OUT/counts.txt"
echo "   보관 중인 백업: $(ls -1d "$BACKUP_ROOT"/20* 2>/dev/null | wc -l | tr -d ' ')개 (최대 ${KEEP}개)"
