-- 2026-12-03 이용 통계: 기능 사용 기록(개인정보 없음)
-- 목적: docs/PRD.md 7장 '성공 기준'을 재기 위해 "무슨 기능을 언제 몇 번 썼는지"만 남긴다.
-- 남기지 않는 것: 학생 이름·연락처·노트 내용·계좌·수강료·이메일·IP·기기 정보.
-- 남기는 것: 선생님 계정 ID, 기능 이름(event), 짧은 꼬리표(props: 출결 종류·공유 종류 등), 시각.
-- 읽기: 앱(API)에서는 아무도 읽을 수 없다(RLS: 쓰기만 허용). 운영자가 docs/metrics/metrics.sh 또는 SQL Editor로만 본다.
-- 지우기: 선생님 계정이 지워지면(회원 탈퇴) 그 계정의 기록도 함께 지워진다(ON DELETE CASCADE).
-- 실행 전: bash docs/backup/backup_db.sh 로 백업. 여러 번 실행해도 안전.

CREATE TABLE IF NOT EXISTS public.fairy_events_v1 (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  event TEXT NOT NULL CHECK (event IN (
    'app_open',             -- 앱 열기 (기기마다 하루 1번)
    'student_add',          -- 수강생 등록
    'attendance_mark',      -- 출결 체크 (props.status, props.sample)
    'note_save',            -- 레슨 노트 저장 (props.sample)
    'lesson_card_send',     -- 카톡 카드 보내기 (props.kind: report|note)
    'share_link_copy',      -- 리포트·노트 링크 복사
    'tuition_modal_open',   -- 수강료 골든타임 창 열림 (props.trigger: auto|manual)
    'tuition_msg_share',    -- 수강료 안내문 공유(카톡 등)
    'tuition_msg_copy',     -- 수강료 안내문 복사
    'tuition_account_copy', -- 계좌번호만 복사
    'pass_charge',          -- 수강권 충전 (props.count)
    'parent_link_create',   -- 학부모 고정 링크 만들기
    'parent_link_share',    -- 학부모 고정 링크 카톡 보내기
    'parent_link_copy',     -- 학부모 고정 링크 복사
    'csv_export',           -- 엑셀용 내보내기 (props.kind)
    'backup_export',        -- 전체 백업 받기
    'report_view',          -- 학부모·수강생이 리포트/노트 링크를 엶 (서버 RPC가 기록)
    'parent_link_view'      -- 학부모가 고정 링크를 엶 (서버 RPC가 기록)
  )),
  props JSONB NOT NULL DEFAULT '{}'::jsonb CHECK (pg_column_size(props) <= 400),
  source TEXT NOT NULL DEFAULT 'web' CHECK (source IN ('web', 'pwa', 'app', 'share')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_fairy_events_event_time ON public.fairy_events_v1 (event, created_at);
CREATE INDEX IF NOT EXISTS idx_fairy_events_user_time ON public.fairy_events_v1 (user_id, created_at);

ALTER TABLE public.fairy_events_v1 ENABLE ROW LEVEL SECURITY;

-- 로그인한 선생님은 '자기 계정' 기록만 추가할 수 있다. 읽기·고치기·지우기 정책은 만들지 않는다(= API로는 불가).
-- 공유 화면용 기록(report_view·parent_link_view, source='share')은 아래 RPC만 남길 수 있다.
DROP POLICY IF EXISTS "events_insert_own" ON public.fairy_events_v1;
CREATE POLICY "events_insert_own" ON public.fairy_events_v1
  FOR INSERT TO authenticated
  WITH CHECK (
    auth.uid() = user_id
    AND event NOT IN ('report_view', 'parent_link_view')
    AND source <> 'share'
  );

REVOKE ALL ON public.fairy_events_v1 FROM anon;
REVOKE ALL ON public.fairy_events_v1 FROM authenticated;
GRANT INSERT ON public.fairy_events_v1 TO authenticated;
GRANT USAGE ON SEQUENCE public.fairy_events_v1_id_seq TO authenticated;

-- 학부모·수강생이 공유 링크를 열었을 때 기록 (로그인 없이 부름).
-- 실제로 있는 링크일 때만 남기고, 같은 링크를 10분 안에 다시 열면(새로고침 등) 한 번으로 친다.
-- 학부모 링크의 비밀 토큰은 저장하지 않고, 대신 그 링크의 학생 ID(겉으로 뜻 없는 값)를 남긴다.
CREATE OR REPLACE FUNCTION public.log_public_view(p_kind TEXT, p_ref TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_owner UUID;
  v_ref TEXT;
  v_event TEXT;
  v_props JSONB;
BEGIN
  IF p_ref IS NULL OR length(p_ref) > 200 THEN
    RETURN;
  END IF;

  IF p_kind = 'report' THEN
    SELECT r.user_id, r.id INTO v_owner, v_ref
      FROM public.fairy_shared_reports_v1 r WHERE r.id = p_ref LIMIT 1;
    v_event := 'report_view';
    v_props := jsonb_build_object('ref', v_ref, 'kind', CASE WHEN left(v_ref, 2) = 'n_' THEN 'note' ELSE 'report' END);
  ELSIF p_kind = 'parent' THEN
    SELECT l.user_id, l.student_id INTO v_owner, v_ref
      FROM public.fairy_parent_links_v1 l WHERE l.token = p_ref AND l.is_active LIMIT 1;
    v_event := 'parent_link_view';
    v_props := jsonb_build_object('ref', v_ref);
  ELSE
    RETURN;
  END IF;

  IF v_owner IS NULL OR NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id = v_owner) THEN
    RETURN;
  END IF;

  IF EXISTS (
    SELECT 1 FROM public.fairy_events_v1 e
     WHERE e.user_id = v_owner AND e.event = v_event
       AND e.props->>'ref' = v_ref
       AND e.created_at > now() - interval '10 minutes'
  ) THEN
    RETURN;
  END IF;

  INSERT INTO public.fairy_events_v1 (user_id, event, props, source)
  VALUES (v_owner, v_event, v_props, 'share');
END;
$$;

REVOKE ALL ON FUNCTION public.log_public_view(TEXT, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.log_public_view(TEXT, TEXT) TO anon, authenticated;

NOTIFY pgrst, 'reload schema';

-- 확인
-- SELECT event, count(*) FROM public.fairy_events_v1 GROUP BY 1 ORDER BY 2 DESC;
