-- ============================================================
-- index.html 응답 속도 개선 - 인덱스 추가 및 get_stats_v4 통합 RPC
-- ============================================================
-- 변경 내용:
--   1. plans(plan_set_cd, date) INCLUDE (book) 복합 커버링 인덱스 추가
--      → planned_cnt 조회 시 Index-Only Scan으로 스캔 범위 대폭 축소
--   2. records(user_id, plan_id) INCLUDE (updated_at) WHERE completed = true
--      부분 커버링 인덱스 추가 → user_done 조회 시 Heap 랜덤 액세스 제거
--   3. get_stats_v3() 최적화 (STABLE 지정, r.completed = true 조인 조건 이동,
--      ALL 조회 시 불필요한 plans/book 조인 생략) - 기존 시그니처 호환 유지
--   4. get_stats_v4() 신설: ALL/OT/NT 3개 탭 통계를 1회 호출로 통합 반환
--      → index.html 초기 1회 호출 후 탭 전환 시 네트워크 왕복 0ms
-- ============================================================

-- 1. 인덱스 추가
CREATE INDEX IF NOT EXISTS idx_plans_plan_set_cd_date
  ON public.plans (plan_set_cd, date) INCLUDE (book);

CREATE INDEX IF NOT EXISTS idx_records_user_completed
  ON public.records (user_id, plan_id) INCLUDE (updated_at)
  WHERE completed = true;

-- 2. get_stats_v3 최적화 (기존 호환 유지)
CREATE OR REPLACE FUNCTION public.get_stats_v3(
  p_group_code TEXT,
  p_testament  TEXT DEFAULT 'ALL'
)
RETURNS TABLE(nickname TEXT, completed BIGINT, planned BIGINT, rate NUMERIC)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH grp AS (
    SELECT COALESCE(
      (SELECT plan_set_cd
       FROM public.groups
       WHERE group_code = p_group_code
         AND use_yn = 'Y'),
      '1'
    ) AS plan_set_cd
  ),
  planned_cnt AS (
    SELECT COUNT(*) AS cnt
    FROM public.plans pl
    JOIN grp g ON pl.plan_set_cd = g.plan_set_cd
    LEFT JOIN public.book b ON b.name_ko = pl.book
    WHERE pl.date <= (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Seoul')::DATE
      AND (p_testament = 'ALL' OR b.testament = p_testament)
  ),
  user_done AS (
    SELECT u.nickname,
           u.created_at,
           MAX(r.updated_at) FILTER (
             WHERE p_testament = 'ALL' OR b.testament = p_testament
           ) AS first_record_at,
           COUNT(r.plan_id) FILTER (
             WHERE p_testament = 'ALL' OR b.testament = p_testament
           ) AS done
    FROM public.users u
    LEFT JOIN public.records r
      ON r.user_id = u.id
     AND r.completed = true
    LEFT JOIN public.plans   pl ON p_testament <> 'ALL' AND pl.id = r.plan_id
    LEFT JOIN public.book    b  ON p_testament <> 'ALL' AND b.name_ko = pl.book
    WHERE u.group_code = p_group_code
      AND u.use_yn = 'Y'
    GROUP BY u.id, u.nickname, u.created_at
  )
  SELECT ud.nickname,
         ud.done,
         pc.cnt,
         CASE WHEN pc.cnt > 0
              THEN ROUND(ud.done::NUMERIC / pc.cnt * 100, 3)
              ELSE 0
         END AS rate
  FROM user_done ud, planned_cnt pc
  ORDER BY rate DESC, COALESCE(ud.first_record_at, ud.created_at) ASC;
$$;

GRANT EXECUTE ON FUNCTION public.get_stats_v3(TEXT, TEXT) TO anon;

-- 3. get_stats_v4 신설 (ALL / OT / NT 통합 1회 조회)
CREATE OR REPLACE FUNCTION public.get_stats_v4(
  p_group_code TEXT
)
RETURNS TABLE(testament TEXT, nickname TEXT, completed BIGINT, planned BIGINT, rate NUMERIC)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  WITH grp AS (
    SELECT COALESCE(
      (SELECT plan_set_cd
       FROM public.groups
       WHERE group_code = p_group_code
         AND use_yn = 'Y'),
      '1'
    ) AS plan_set_cd
  ),
  planned_cnt AS (
    SELECT
      COUNT(*) AS cnt_all,
      COUNT(*) FILTER (WHERE b.testament = 'OT') AS cnt_ot,
      COUNT(*) FILTER (WHERE b.testament = 'NT') AS cnt_nt
    FROM public.plans pl
    JOIN grp g ON pl.plan_set_cd = g.plan_set_cd
    LEFT JOIN public.book b ON b.name_ko = pl.book
    WHERE pl.date <= (CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Seoul')::DATE
  ),
  user_done AS (
    SELECT u.nickname,
           u.created_at,
           COUNT(r.plan_id) AS done_all,
           MAX(r.updated_at) AS last_all,
           COUNT(r.plan_id) FILTER (WHERE b.testament = 'OT') AS done_ot,
           MAX(r.updated_at) FILTER (WHERE b.testament = 'OT') AS last_ot,
           COUNT(r.plan_id) FILTER (WHERE b.testament = 'NT') AS done_nt,
           MAX(r.updated_at) FILTER (WHERE b.testament = 'NT') AS last_nt
    FROM public.users u
    LEFT JOIN public.records r
      ON r.user_id = u.id
     AND r.completed = true
    LEFT JOIN public.plans   pl ON pl.id = r.plan_id
    LEFT JOIN public.book    b  ON b.name_ko = pl.book
    WHERE u.group_code = p_group_code
      AND u.use_yn = 'Y'
    GROUP BY u.id, u.nickname, u.created_at
  ),
  unpivoted AS (
    SELECT t.testament,
           ud.nickname,
           t.done AS completed,
           t.cnt AS planned,
           CASE WHEN t.cnt > 0
                THEN ROUND(t.done::NUMERIC / t.cnt * 100, 3)
                ELSE 0
           END AS rate,
           COALESCE(t.last_at, ud.created_at) AS tie_breaker
    FROM user_done ud
    CROSS JOIN planned_cnt pc
    CROSS JOIN LATERAL (
      VALUES
        ('ALL', ud.done_all, pc.cnt_all, ud.last_all),
        ('OT',  ud.done_ot,  pc.cnt_ot,  ud.last_ot),
        ('NT',  ud.done_nt,  pc.cnt_nt,  ud.last_nt)
    ) AS t(testament, done, cnt, last_at)
  )
  SELECT u.testament, u.nickname, u.completed, u.planned, u.rate
  FROM unpivoted u
  ORDER BY u.testament, u.rate DESC, u.tie_breaker ASC;
$$;

GRANT EXECUTE ON FUNCTION public.get_stats_v4(TEXT) TO anon;
