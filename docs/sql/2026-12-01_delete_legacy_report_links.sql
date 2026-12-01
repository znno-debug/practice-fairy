-- ============================================================================
-- 2026-12-01 테스트용 옛 형식 리포트 링크 3건 삭제 (CONTEXT.md 4장 6번)
-- 대상 id: 3752f7d5_n1, 3752f7d5_n2, 8dc4777d_n1 (모두 테스트 데이터)
--   옛 형식(계정 앞 8자리 + 노트 번호)이라 번호를 바꿔 다른 리포트를 볼 수 있음 → 출시 전 삭제.
-- 실행 전: bash docs/backup/backup_db.sh 로 백업.
-- 사용법: Supabase Dashboard -> SQL Editor 에서
--   ① [미리보기] 부분만 먼저 실행해 3줄이 나오는지 확인
--   ② [삭제] 부분 실행. 지워지는 줄이 정확히 3이 아니면 오류를 내고 아무것도 지우지 않음(자동 되돌림).
-- 여러 번 실행해도 안전함: 이미 지웠으면 ②는 "0건이라 되돌림" 오류만 내고 끝남.
-- ============================================================================

-- ① [미리보기] 지울 줄 확인 (3줄이 나와야 함)
SELECT id, user_id, updated_at, payload->>'studentName' AS student_name
FROM public.fairy_shared_reports_v1
WHERE id IN ('3752f7d5_n1', '3752f7d5_n2', '8dc4777d_n1')
ORDER BY id;

-- ② [삭제] 정확히 3줄일 때만 지움. 아니면 예외 → 전체 되돌림(ROLLBACK)
DO $$
DECLARE
  deleted_count INTEGER;
BEGIN
  DELETE FROM public.fairy_shared_reports_v1
  WHERE id IN ('3752f7d5_n1', '3752f7d5_n2', '8dc4777d_n1');
  GET DIAGNOSTICS deleted_count = ROW_COUNT;

  IF deleted_count <> 3 THEN
    RAISE EXCEPTION '지워질 줄이 3이 아니라 %줄이라 되돌립니다(ROLLBACK).', deleted_count;
  END IF;

  RAISE NOTICE '옛 형식 리포트 링크 %줄 삭제 완료', deleted_count;
END $$;

-- ③ [확인] 0줄이 나와야 함
SELECT count(*) AS remaining
FROM public.fairy_shared_reports_v1
WHERE id IN ('3752f7d5_n1', '3752f7d5_n2', '8dc4777d_n1');
