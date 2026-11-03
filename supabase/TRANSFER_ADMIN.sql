-- TRANSFER_ADMIN.sql — نقل صلاحية المدير إلى حساب Google جديد (هاتف جديد).
-- شغّله في Supabase SQL Editor بعد تعديل السطرين أدناه. لا يمسّ أي مبلغ ولا عديل.
--
--  قبل التشغيل: سجّل الدخول في التطبيق على الهاتف الجديد بحساب Google الجديد
--  مرة واحدة (سيقول «بانتظار الموافقة» وهذا صحيح).

DO $transfer$
DECLARE
  -- ▼▼▼ عدّل هذين السطرين ▼▼▼
  v_old text := 'OLD_ADMIN@gmail.com';   -- حساب المدير الحالي
  v_new text := 'NEW_ADMIN@gmail.com';   -- حساب المدير الجديد
  -- ▲▲▲

  v_old_id uuid;
  v_new_id uuid;
BEGIN
  SELECT id INTO v_new_id FROM public.profiles WHERE lower(email) = lower(v_new);
  IF v_new_id IS NULL THEN
    RAISE EXCEPTION 'لا حساب بالبريد %. سجّل الدخول به في التطبيق أولاً.', v_new;
  END IF;

  SELECT id INTO v_old_id FROM public.profiles WHERE lower(email) = lower(v_old);
  IF v_old_id IS NULL THEN
    RAISE EXCEPTION 'لا حساب بالبريد %.', v_old;
  END IF;
  IF v_old_id = v_new_id THEN
    RAISE EXCEPTION 'الحسابان واحد.';
  END IF;

  -- الجديد أولاً: لا تمرّ لحظة بلا مدير.
  UPDATE public.profiles
     SET role = 'admin', status = 'approved', approved_at = now()
   WHERE id = v_new_id;

  -- القديم يُوقَف (لا يُحذف، فسجلّه في التدقيق يبقى).
  UPDATE public.profiles
     SET role = 'viewer', status = 'suspended'
   WHERE id = v_old_id;

  INSERT INTO public.audit_log (event_type, detail, ref, actor_name)
  VALUES ('user.transfer_admin',
          format('الإدارة نُقلت من %s إلى %s', v_old, v_new),
          v_new_id::text, 'sql-editor');
END $transfer$;

-- النتيجة: يجب أن ترى مديراً واحداً معتمداً هو الجديد.
SELECT email, role, status FROM public.profiles
 WHERE role = 'admin' OR status = 'suspended'
 ORDER BY role, email;
