-- 2026-12-03 입금 계좌 여러 개 등록
-- 선생님 프로필에 계좌 목록(accounts, JSON 배열)을 저장하는 칸을 추가한다.
-- 첫 번째 계좌(대표)는 예전처럼 "bankName"·"accountNumber"·"accountHolder"에도 함께 저장되므로
-- 학부모 링크 RPC(get_parent_student_status)·공유 리포트·예전 버전 앱은 바꿀 필요가 없다.
-- 실행 전: bash docs/backup/backup_db.sh 로 백업. 여러 번 실행해도 안전(IF NOT EXISTS).

ALTER TABLE public.fairy_teacher_profile_v1
  ADD COLUMN IF NOT EXISTS accounts JSONB NOT NULL DEFAULT '[]'::jsonb;

-- 확인: 칸이 생겼는지
-- SELECT column_name, data_type FROM information_schema.columns
--  WHERE table_schema = 'public' AND table_name = 'fairy_teacher_profile_v1' AND column_name = 'accounts';

-- PostgREST(Supabase API)가 새 칸을 바로 알도록 스키마 다시 읽기
NOTIFY pgrst, 'reload schema';
