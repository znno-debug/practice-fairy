-- 2026-12-03 수강생별 기본 입금 계좌를 학부모 링크에도 반영
-- 바뀐 것: get_parent_student_status 에서 대표 계좌를 읽은 뒤, 선생님 계좌 목록(accounts)에
--          이 학생이 지정된 계좌(studentIds)가 있으면 그 계좌로 바꿔 보여 준다. 나머지 내용은 운영 DB 함수 그대로(12-03 pg_get_functiondef로 받음).
-- 실행 전: bash docs/backup/backup_db.sh 로 백업. 여러 번 실행해도 안전(CREATE OR REPLACE).
-- 되돌리기: docs/sql/2026-12-01_parent_next_lesson.sql 을 다시 실행.

CREATE OR REPLACE FUNCTION public.get_parent_student_status(p_token text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_link public.fairy_parent_links_v1%ROWTYPE;
  v_prefix TEXT;
  v_local_sid TEXT;
  v_cloud_sid TEXT;
  v_student RECORD;
  v_teacher_name TEXT := '';
  v_bank_name TEXT := '';
  v_account_number TEXT := '';
  v_account_holder TEXT := '';
  v_student_acc JSONB := NULL;
  v_next_lesson JSONB := NULL;
  v_recent_lessons JSONB := '[]'::jsonb;
  v_recent_notes JSONB := '[]'::jsonb;
  v_pending_makeup INTEGER := 0;
  v_total_pass INTEGER := 8;
  v_used_pass INTEGER := 0;
  v_remain_pass INTEGER := 0;
BEGIN
  IF p_token IS NULL OR length(trim(p_token)) < 16 THEN
    RETURN NULL;
  END IF;

  SELECT *
    INTO v_link
    FROM public.fairy_parent_links_v1
   WHERE token = trim(p_token)
     AND is_active = true
   LIMIT 1;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  v_prefix := left(v_link.user_id::text, 8) || '_';
  IF v_link.student_id LIKE (v_prefix || '%') THEN
    v_local_sid := substr(v_link.student_id, length(v_prefix) + 1);
    v_cloud_sid := v_link.student_id;
  ELSE
    v_local_sid := v_link.student_id;
    v_cloud_sid := v_prefix || v_link.student_id;
  END IF;

  SELECT
    name,
    subject,
    type,
    grade,
    "totalPass",
    "usedPass",
    fee,
    schedule,
    "currentPiece"
    INTO v_student
    FROM public.fairy_students_v1
   WHERE user_id = v_link.user_id
     AND id IN (v_local_sid, v_cloud_sid)
   LIMIT 1;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  v_total_pass := greatest(1, coalesce(v_student."totalPass", 8));
  v_used_pass := greatest(0, coalesce(v_student."usedPass", 0));
  v_remain_pass := greatest(0, v_total_pass - v_used_pass);

  SELECT
    coalesce(name, ''),
    CASE
      WHEN nullif(trim(coalesce("accountNumber", '')), '') IS NULL
        OR trim("accountNumber") = '3333-01-2345678' THEN ''
      ELSE coalesce("bankName", '')
    END,
    CASE
      WHEN nullif(trim(coalesce("accountNumber", '')), '') IS NULL
        OR trim("accountNumber") = '3333-01-2345678' THEN ''
      ELSE trim("accountNumber")
    END,
    CASE
      WHEN nullif(trim(coalesce("accountNumber", '')), '') IS NULL
        OR trim("accountNumber") = '3333-01-2345678' THEN ''
      ELSE coalesce(nullif(trim(coalesce("accountHolder", '')), ''), coalesce(name, ''))
    END
    INTO v_teacher_name, v_bank_name, v_account_number, v_account_holder
    FROM public.fairy_teacher_profile_v1
   WHERE user_id = v_link.user_id
   LIMIT 1;

  -- 2026-12-03 수강생별 기본 입금 계좌: 선생님 계좌 목록(accounts)에 이 학생이 지정된 계좌가 있으면 그 계좌를 보여 준다.
  -- 없으면 위의 대표 계좌 그대로. (앱이 studentIds에 로컬 id를 넣지만, 혹시 몰라 클라우드 id도 함께 찾는다)
  SELECT a
    INTO v_student_acc
    FROM public.fairy_teacher_profile_v1 t,
         jsonb_array_elements(CASE WHEN jsonb_typeof(t.accounts) = 'array' THEN t.accounts ELSE '[]'::jsonb END) a
   WHERE t.user_id = v_link.user_id
     AND nullif(trim(coalesce(a->>'accountNumber', '')), '') IS NOT NULL
     AND trim(a->>'accountNumber') <> '3333-01-2345678'
     AND jsonb_typeof(a->'studentIds') = 'array'
     AND (a->'studentIds') ?| ARRAY[v_local_sid, v_cloud_sid]
   LIMIT 1;

  IF v_student_acc IS NOT NULL THEN
    v_bank_name := coalesce(v_student_acc->>'bankName', '');
    v_account_number := trim(v_student_acc->>'accountNumber');
    v_account_holder := coalesce(nullif(trim(coalesce(v_student_acc->>'accountHolder', '')), ''), v_teacher_name);
  END IF;

  SELECT jsonb_build_object(
           'date', coalesce(date, ''),
           'time', coalesce(time, ''),
           'type', coalesce(type, '정규')
         )
    INTO v_next_lesson
    FROM public.fairy_lessons_v1
   WHERE user_id = v_link.user_id
     AND "studentId" IN (v_local_sid, v_cloud_sid)
     AND coalesce(status, '예정') = '예정'
     AND coalesce(date, '') >= to_char(now() AT TIME ZONE 'Asia/Seoul', 'YYYY-MM-DD')
   ORDER BY date ASC, time ASC
   LIMIT 1;

  SELECT count(*)::integer
    INTO v_pending_makeup
    FROM public.fairy_lessons_v1
   WHERE user_id = v_link.user_id
     AND "studentId" IN (v_local_sid, v_cloud_sid)
     AND status = '결석'
     AND coalesce("makeupResolved", false) = false;

  SELECT coalesce(jsonb_agg(item), '[]'::jsonb)
    INTO v_recent_lessons
    FROM (
      SELECT jsonb_build_object(
               'date', coalesce(date, ''),
               'time', coalesce(time, ''),
               'type', coalesce(type, '정규'),
               'status', coalesce(status, '출석'),
               'sessionNum', "sessionNum",
               'makeupResolved', coalesce("makeupResolved", false)
             ) AS item
        FROM public.fairy_lessons_v1
       WHERE user_id = v_link.user_id
         AND "studentId" IN (v_local_sid, v_cloud_sid)
         AND coalesce(status, '') NOT IN ('', '예정')
       ORDER BY date DESC, time DESC, updated_at DESC
       LIMIT 8
    ) sub;

  SELECT coalesce(jsonb_agg(item), '[]'::jsonb)
    INTO v_recent_notes
    FROM (
      SELECT jsonb_build_object(
               'date', coalesce(date, ''),
               'sessionNum', "sessionNum",
               'piece', coalesce(piece, ''),
               'technique', coalesce(technique, ''),
               'badge', coalesce(badge, ''),
               'feedback', coalesce(feedback, ''),
               'homework', coalesce(homework, ''),
               'parentMsg', coalesce("parentMsg", ''),
               'youtubeUrl', coalesce("youtubeUrl", '')
             ) AS item
        FROM public.fairy_notes_v1
       WHERE user_id = v_link.user_id
         AND "studentId" IN (v_local_sid, v_cloud_sid)
       ORDER BY date DESC, "createdAt" DESC, updated_at DESC
       LIMIT 5
    ) sub;

  RETURN jsonb_build_object(
    'updatedAt', now(),
    'student', jsonb_build_object(
      'name', coalesce(v_student.name, '수강생'),
      'subject', coalesce(v_student.subject, '음악'),
      'type', coalesce(v_student.type, 'child'),
      'grade', coalesce(v_student.grade, ''),
      'totalPass', v_total_pass,
      'usedPass', v_used_pass,
      'remainPass', v_remain_pass,
      'fee', coalesce(v_student.fee, 0),
      'schedule', coalesce(v_student.schedule, ''),
      'currentPiece', coalesce(v_student."currentPiece", '')
    ),
    'teacher', jsonb_build_object(
      'name', coalesce(v_teacher_name, ''),
      'bankName', coalesce(v_bank_name, ''),
      'accountNumber', coalesce(v_account_number, ''),
      'accountHolder', coalesce(v_account_holder, '')
    ),
    'nextLesson', v_next_lesson,
    'pendingMakeupCount', coalesce(v_pending_makeup, 0),
    'recentLessons', v_recent_lessons,
    'recentNotes', v_recent_notes
  );
END;
$function$;

NOTIFY pgrst, 'reload schema';
