-- ============================================================
-- 그룹/사용자 소프트 삭제(use_yn) 도입 마이그레이션
-- ============================================================
-- 적용 순서:
--   1. 본 SQL을 Supabase SQL Editor에서 먼저 실행 (DEFAULT 'Y'로 기존 화면 영향 없음)
--   2. 프론트엔드 코드 배포
-- ============================================================

-- 1. groups.use_yn 컬럼 추가
ALTER TABLE public.groups
  ADD COLUMN IF NOT EXISTS use_yn TEXT NOT NULL DEFAULT 'Y';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conrelid = 'public.groups'::regclass
      AND conname = 'groups_use_yn_check'
  ) THEN
    ALTER TABLE public.groups
      ADD CONSTRAINT groups_use_yn_check CHECK (use_yn IN ('Y', 'N'));
  END IF;
END $$;

-- 2. users.use_yn 컬럼 추가
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS use_yn TEXT NOT NULL DEFAULT 'Y';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conrelid = 'public.users'::regclass
      AND conname = 'users_use_yn_check'
  ) THEN
    ALTER TABLE public.users
      ADD CONSTRAINT users_use_yn_check CHECK (use_yn IN ('Y', 'N'));
  END IF;
END $$;

-- 3. users(nickname, group_code) UNIQUE 제약을 활성 사용자(use_yn = 'Y') 부분 유니크 인덱스로 교체
ALTER TABLE public.users
  DROP CONSTRAINT IF EXISTS users_nickname_group_unique;

CREATE UNIQUE INDEX IF NOT EXISTS users_nickname_group_active_unique
  ON public.users (nickname, group_code)
  WHERE use_yn = 'Y';

-- 4. get_stats_v3() 함수에 use_yn = 'Y' 조건 반영
CREATE OR REPLACE FUNCTION public.get_stats_v3(
  p_group_code TEXT,
  p_testament  TEXT DEFAULT 'ALL'
)
RETURNS TABLE(nickname TEXT, completed BIGINT, planned BIGINT, rate NUMERIC)
LANGUAGE sql
SECURITY DEFINER
SET search_path = public
AS $$
  WITH grp AS (
    -- 활성 그룹의 plan_set_cd 조회 (없으면 기본값 '1')
    SELECT COALESCE(
      (SELECT plan_set_cd
       FROM public.groups
       WHERE group_code = p_group_code
         AND use_yn = 'Y'),
      '1'
    ) AS plan_set_cd
  ),
  planned_cnt AS (
    -- 오늘까지 계획된 장 수 (testament 필터 적용)
    SELECT COUNT(*) AS cnt
    FROM public.plans pl
    JOIN grp g ON pl.plan_set_cd = g.plan_set_cd
    LEFT JOIN public.book b ON b.name_ko = pl.book
    WHERE pl.date <= (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Seoul')::DATE
      AND (p_testament = 'ALL' OR b.testament = p_testament)
  ),
  user_done AS (
    -- 활성 사용자별 완료 장 수 (testament 필터 적용)
    -- testament 필터는 FILTER(WHERE ...) 안에만 적용하여
    -- 기록이 없는 사용자도 0으로 정상 포함됨
    SELECT u.nickname,
           u.created_at,
           MAX(r.updated_at) FILTER (
             WHERE r.completed = true
               AND (p_testament = 'ALL' OR b.testament = p_testament)
           ) AS first_record_at,
           COUNT(r.id) FILTER (
             WHERE r.completed = true
               AND (p_testament = 'ALL' OR b.testament = p_testament)
           ) AS done
    FROM public.users u
    LEFT JOIN public.records r  ON r.user_id = u.id
    LEFT JOIN public.plans   pl ON pl.id = r.plan_id
    LEFT JOIN public.book    b  ON b.name_ko = pl.book
    WHERE u.group_code = p_group_code
      AND u.use_yn = 'Y'
    GROUP BY u.id, u.nickname, u.created_at
  )
  SELECT ud.nickname,
         ud.done,
         pc.cnt,
         CASE WHEN pc.cnt > 0
              THEN ROUND(ud.done::NUMERIC / pc.cnt * 100, 1)
              ELSE 0
         END AS rate
  FROM user_done ud, planned_cnt pc
  ORDER BY rate DESC, COALESCE(ud.first_record_at, ud.created_at) ASC;
$$;

GRANT EXECUTE ON FUNCTION public.get_stats_v3(TEXT, TEXT) TO anon;

-- ============================================================
-- 검증 쿼리 (Supabase SQL Editor에서 실행)
-- ============================================================
-- 1. 컬럼 및 기본값 확인
--    SELECT group_code, group_nm, use_yn FROM public.groups LIMIT 10;
--    SELECT id, nickname, group_code, use_yn FROM public.users LIMIT 10;
--
-- 2. 부분 유니크 인덱스 확인
--    SELECT indexname, indexdef
--    FROM pg_indexes
--    WHERE schemaname = 'public' AND tablename = 'users';
--
-- 3. 통계 RPC 확인
--    SELECT * FROM public.get_stats_v3('G0001', 'ALL');
