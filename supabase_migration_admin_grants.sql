-- ============================================================
-- 관리자 설정 화면(admin.html)용 DB 쓰기 권한 부여 마이그레이션
-- Supabase > SQL Editor 에서 실행
-- ============================================================

-- 1. COMM_CODE: 시즌/플랜 추가·수정·삭제 권한
GRANT SELECT, INSERT, UPDATE, DELETE ON public."COMM_CODE" TO anon;

-- 2. plans: 플랜 CSV 업로드(삽입) 및 플랜 삭제 권한
GRANT SELECT, INSERT, UPDATE, DELETE ON public.plans TO anon;
GRANT USAGE, SELECT ON SEQUENCE public.plans_id_seq TO anon;

-- 3. RLS 정책 확인 (INSERT/UPDATE 시 WITH CHECK (true) 보장)
DROP POLICY IF EXISTS allow_all ON public."COMM_CODE";
CREATE POLICY allow_all ON public."COMM_CODE"
  FOR ALL USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS allow_all ON public.plans;
CREATE POLICY allow_all ON public.plans
  FOR ALL USING (true) WITH CHECK (true);
