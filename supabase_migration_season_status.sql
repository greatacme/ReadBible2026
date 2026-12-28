-- ============================================================
-- 시즌 상태(ACTIVE / READONLY / CLOSED) 관리 마이그레이션
-- ============================================================
-- 적용 순서:
--   1. 본 SQL을 Supabase SQL Editor에서 먼저 실행
--      (DEFAULT 'ACTIVE'이므로 기존 화면 및 운영에 영향 없음)
--   2. 프론트엔드 코드 배포
--   3. 전환 시점에 admin.html(또는 UPDATE)에서 해당 시즌의 status만 변경:
--      - 1/1  : 'ACTIVE'   -> 'READONLY' (조회 전용 + 안내 팝업/배너)
--      - 1/16 : 'READONLY' -> 'CLOSED'   (접속 차단 + 새 시즌 이동 안내)
-- ============================================================

-- 1. COMM_CODE.status 컬럼 추가
ALTER TABLE public."COMM_CODE"
  ADD COLUMN IF NOT EXISTS status TEXT NOT NULL DEFAULT 'ACTIVE';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conrelid = 'public."COMM_CODE"'::regclass
      AND conname = 'comm_code_status_check'
  ) THEN
    ALTER TABLE public."COMM_CODE"
      ADD CONSTRAINT comm_code_status_check
      CHECK (status IN ('ACTIVE', 'READONLY', 'CLOSED'));
  END IF;
END $$;

-- 2. 비활성 시즌(READONLY / CLOSED)에 대한 DB 쓰기 차단 트리거
--    브라우저 캐시나 직접 API 호출로 인한 과거 시즌 데이터 훼손 방지
CREATE OR REPLACE FUNCTION public.check_ministry_is_active(p_ministry_cd TEXT)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_status TEXT;
BEGIN
  IF p_ministry_cd IS NULL OR btrim(p_ministry_cd) = '' THEN
    RETURN;
  END IF;

  SELECT status
    INTO v_status
    FROM public."COMM_CODE"
   WHERE code_group = 'ministry'
     AND code_cd = p_ministry_cd;

  IF v_status IS NOT NULL AND v_status <> 'ACTIVE' THEN
    RAISE EXCEPTION '이 시즌(%)은 % 상태이므로 데이터를 변경할 수 없습니다.', p_ministry_cd, v_status
      USING ERRCODE = '42501';
  END IF;
END;
$$;

-- 2-1. groups 테이블 쓰기 보호
CREATE OR REPLACE FUNCTION public.trg_guard_groups_active_season()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF TG_OP IN ('INSERT', 'UPDATE') THEN
    PERFORM public.check_ministry_is_active(NEW.ministry_cd);
  END IF;
  IF TG_OP IN ('UPDATE', 'DELETE') THEN
    PERFORM public.check_ministry_is_active(OLD.ministry_cd);
  END IF;
  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS guard_groups_active_season ON public.groups;
CREATE TRIGGER guard_groups_active_season
  BEFORE INSERT OR UPDATE OR DELETE ON public.groups
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_guard_groups_active_season();

-- 2-2. users 테이블 쓰기 보호
CREATE OR REPLACE FUNCTION public.trg_guard_users_active_season()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_ministry_cd TEXT;
BEGIN
  IF TG_OP IN ('INSERT', 'UPDATE') THEN
    SELECT ministry_cd INTO v_ministry_cd
      FROM public.groups
     WHERE group_code = NEW.group_code
     LIMIT 1;
    PERFORM public.check_ministry_is_active(v_ministry_cd);
  END IF;

  IF TG_OP IN ('UPDATE', 'DELETE') AND (TG_OP = 'DELETE' OR OLD.group_code IS DISTINCT FROM NEW.group_code) THEN
    SELECT ministry_cd INTO v_ministry_cd
      FROM public.groups
     WHERE group_code = OLD.group_code
     LIMIT 1;
    PERFORM public.check_ministry_is_active(v_ministry_cd);
  END IF;

  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS guard_users_active_season ON public.users;
CREATE TRIGGER guard_users_active_season
  BEFORE INSERT OR UPDATE OR DELETE ON public.users
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_guard_users_active_season();

-- 2-3. records 테이블 쓰기 보호
CREATE OR REPLACE FUNCTION public.trg_guard_records_active_season()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_id     INTEGER;
  v_ministry_cd TEXT;
BEGIN
  v_user_id := COALESCE(NEW.user_id, OLD.user_id);

  SELECT g.ministry_cd INTO v_ministry_cd
    FROM public.users u
    JOIN public.groups g ON g.group_code = u.group_code
   WHERE u.id = v_user_id
   LIMIT 1;

  PERFORM public.check_ministry_is_active(v_ministry_cd);

  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS guard_records_active_season ON public.records;
CREATE TRIGGER guard_records_active_season
  BEFORE INSERT OR UPDATE OR DELETE ON public.records
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_guard_records_active_season();

-- ============================================================
-- 검증 쿼리 (Supabase SQL Editor에서 실행)
-- ============================================================
-- SELECT code_cd, code_nm, status
--   FROM public."COMM_CODE"
--  WHERE code_group = 'ministry'
--  ORDER BY code_cd;
