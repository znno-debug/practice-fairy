-- 2026-12-24 레슨 노트에 '나만 보는 메모' 칸 추가
-- 기존 노트·링크는 바뀌지 않는다(빈 칸 하나만 생김). 이미 있으면 아무 일도 하지 않으므로 여러 번 실행해도 안전.
-- 학부모 화면은 바꿀 것이 없다: get_parent_student_status는 정해진 칸만, get_shared_report는 저장된 payload만 돌려준다.
-- 실행 전: bash docs/backup/backup_db.sh 로 백업.
-- 순서: 이 SQL을 먼저 실행하고 앱 v79를 배포한다. 반대로 하면 노트 저장이 클라우드에 올라가지 않고 기기에서 대기한다.

ALTER TABLE public.fairy_notes_v1 ADD COLUMN IF NOT EXISTS "privateMemo" TEXT;

-- PostgREST(Supabase API)가 새 칸을 바로 알도록 스키마 다시 읽기
NOTIFY pgrst, 'reload schema';

-- 확인: 칸이 생겼는지(1줄), 학부모 조회 함수에 메모가 없는지(false)
SELECT
  (SELECT count(*) FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'fairy_notes_v1' AND column_name = 'privateMemo') AS memo_column,
  (SELECT bool_or(pg_get_functiondef(p.oid) ILIKE '%privateMemo%') FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public' AND p.proname IN ('get_parent_student_status', 'get_shared_report')) AS memo_in_parent_functions;
