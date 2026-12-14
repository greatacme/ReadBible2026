-- ============================================================
-- get_stats_v3() rate 정밀도 개선 - 소수 셋째 자리까지 계산
-- ============================================================
-- 변경 내용:
--   rate 계산을 ROUND(..., 1) → ROUND(..., 3)으로 변경하여
--   소수 첫째 자리 반올림 결과가 같더라도 실제 진도율이 높은 사용자가
--   상위에 랭크되도록 개선 (완전 동률 시 기존처럼 완료 시점 오름차순 유지).
--   화면(index.html)에서는 기존과 동일하게 소수 첫째 자리 반올림 값을 표시.
-- ============================================================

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
              THEN ROUND(ud.done::NUMERIC / pc.cnt * 100, 3)
              ELSE 0
         END AS rate
  FROM user_done ud, planned_cnt pc
  ORDER BY rate DESC, COALESCE(ud.first_record_at, ud.created_at) ASC;
$$;

GRANT EXECUTE ON FUNCTION public.get_stats_v3(TEXT, TEXT) TO anon;

-- ============================================================
-- 검증 쿼리 (Supabase SQL Editor에서 실행)
-- ============================================================
-- SELECT * FROM public.get_stats_v3('개인', 'ALL');
