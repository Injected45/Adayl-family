-- ============================================================================
--  PATCH_20261202_force_update.sql — التحديث الإجباري
--
--  ما يفعله:
--    ١) عمودان في association_settings: min_app_build (أدنى رقم بناء مسموح)
--       و update_message (نصٌّ تكتبه الإدارة يظهر على شاشة التحديث).
--    ٢) api_app_requirement(): يجيب التطبيقَ بهذين، ويراه كلُّ حسابٍ مسجَّل.
--
--  ⚠ الصفر معناه «لا إجبار»، وهو الافتراضي. فتشغيلُ هذا الملف وحده لا يمنع أحدًا.
--    المنعُ يبدأ فقط حين تضع أنتَ رقمًا (انظر SET_MIN_APP_BUILD.sql).
--
--  ⚠ لا يُقرأ قبل تسجيل الدخول: قاعدةُ هذا المشروع أنّ anon لا يملك أيَّ دالّة،
--    والحارس assert_function_grants() يُسقِط الملفَّ كلَّه إن مُنحت. شاشةُ الدخول
--    نفسُها لا تُمنع، والمنعُ يقع بعد الدخول مباشرة.
--
--  ⚠ لا يتغيّر أيُّ رقمٍ ماليّ ولا أيُّ دالّةٍ ماليّة.
--
--  للتشغيل: SQL Editor ← New query ← الصق هذا كلَّه ← Run. معاملةٌ واحدة، وتكرارُها آمن.
-- ============================================================================

BEGIN;

DO $prereq$
BEGIN
  IF to_regclass('public.association_settings') IS NULL
     OR to_regprocedure('public.client_callable_functions()') IS NULL THEN
    RAISE EXCEPTION 'أساسُ المشروع غير موجود — لم يتغيّر شيء.';
  END IF;

  PERFORM set_config('adayl.fund_before',
                     (SELECT row_to_json(s)::text FROM public.v_cash_summary s),
                     true);
END $prereq$;

-- == 1. العمودان ============================================================
ALTER TABLE public.association_settings
  ADD COLUMN IF NOT EXISTS min_app_build  integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS update_message text    NOT NULL DEFAULT '';

DO $ck$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint
                  WHERE conname = 'ck_settings_min_app_build') THEN
    ALTER TABLE public.association_settings
      ADD CONSTRAINT ck_settings_min_app_build
      CHECK (min_app_build >= 0 AND char_length(update_message) <= 300);
  END IF;
END $ck$;

-- == 2. الجواب ===============================================================
-- SECURITY DEFINER: عديلُ البوابة لا يرى من الإعدادات إلا ما تسمح به سياسته،
-- ولا يجوز أن يتوقّف المنعُ على ما تراه سياسةُ القراءة.
CREATE OR REPLACE FUNCTION public.api_app_requirement()
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $f$
  SELECT jsonb_build_object(
           'minBuild', s.min_app_build,
           'message',  s.update_message)
    FROM public.association_settings s
   WHERE s.id = 1
$f$;

-- == 3. قائمةُ السماح ========================================================
DO $allow$
DECLARE
  v_old text[] := public.client_callable_functions();
  v_new text[] := v_old;
  v_add text[] := ARRAY['api_app_requirement()'];
  v_one text;
BEGIN
  FOREACH v_one IN ARRAY v_add LOOP
    IF NOT (v_one = ANY (SELECT replace(a, ' ', '') FROM unnest(v_new) a)) THEN
      v_new := v_new || v_one;
    END IF;
  END LOOP;

  EXECUTE format(
    $f$  CREATE OR REPLACE FUNCTION public.client_callable_functions()
         RETURNS text[] LANGUAGE sql IMMUTABLE
         AS $body$ SELECT %L::text[] $body$ $f$, v_new);
END $allow$;

-- == 4. المسحة، بعد آخر CREATE في هذا الملف ================================
DO $lockdown$
DECLARE
  r        record;
  v_allow  text[] := public.client_callable_functions();
  v_sig    text;
BEGIN
  FOR r IN
    SELECT p.oid,
           p.oid::regprocedure::text AS full_sig
      FROM pg_proc p
      JOIN pg_namespace n ON n.oid = p.pronamespace
     WHERE n.nspname = 'public'
       AND NOT EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.objid = p.oid
                          AND d.classid = 'pg_proc'::regclass
                          AND d.deptype = 'e')
  LOOP
    EXECUTE format(
      'REVOKE EXECUTE ON FUNCTION %s FROM PUBLIC, anon, authenticated, service_role',
      r.full_sig);
    v_sig := replace(ltrim(replace(r.full_sig, 'public.', ''), ' '), ' ', '');
    IF v_sig = ANY (SELECT replace(a, ' ', '') FROM unnest(v_allow) a) THEN
      EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role',
                     r.full_sig);
    END IF;
  END LOOP;
END $lockdown$;

-- == 5. الحرّاس ============================================================
SELECT public.assert_signin_intact();
SELECT public.assert_function_grants();
SELECT public.assert_no_public_execute();
SELECT public.assert_views_security_invoker();
SELECT public.assert_two_doors_only();

-- == 6. النتيجة: آخرُ جدولٍ يظهر في المحرّر ==================================
SELECT 'أدنى رقم بناء الآن (0 = لا إجبار)' AS "الفحص",
       (SELECT min_app_build::text FROM public.association_settings WHERE id = 1) AS "النتيجة"
UNION ALL SELECT 'الدالّةُ متاحةٌ للتطبيق',
       has_function_privilege('authenticated',
         'public.api_app_requirement()', 'EXECUTE')::text
UNION ALL SELECT 'ولا يصل إليها غيرُ المسجَّل',
       (NOT has_function_privilege('anon',
         'public.api_app_requirement()', 'EXECUTE'))::text
UNION ALL SELECT 'ولم يتغيّر أيُّ رقمٍ ماليّ',
       ((SELECT row_to_json(s)::text FROM public.v_cash_summary s)
          = current_setting('adayl.fund_before', true))::text;

COMMIT;
