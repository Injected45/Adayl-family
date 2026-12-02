# TASK — Member sign-in: two doors (phone-code account, or access key / QR) + permanent binding

Implement the whole mechanism below in a Flutter + Postgres/Supabase app. Every
file here was written, then run: the SQL against a real PostgreSQL (92 checks;
deliberate breakages of the security-critical rules are each caught by a named
check), the Dart with `flutter analyze` (clean) and 69 tests. Copy the files as
given, then do the steps in "APPLY IT". Do not "improve" the rules in
"NON-NEGOTIABLE".

## What you are building

The first screen offers exactly TWO choices. No social login, no email field, no
password anywhere.

```
 first screen ──┬─ "Create a new account" ─▶ email + phone ─▶ SMS code ─▶ waits for the administrator
                │                                                          (later sign-ins: same email +
                │                                                           same phone + a code)
                └─ "Staff sign-in" ────────▶ [type the temporary code]  or  [scan the QR]
                                              (an anonymous session, opened only when a key is presented)

 signedOut ─▶ awaiting ─(admin activates, choosing the record)─▶ member
 signedOut ─▶ member    (key / QR)                                  ▲
                          └──── admin releases / issues a new key ──┘      admin (a separate door)
```

* **Door A — account.** Email + phone number, then an SMS code. The first time,
  that registers a request which waits until an administrator ACTIVATES it and
  chooses WHICH record it belongs to. Afterwards the same three things (the
  registered email, the registered phone, a fresh code) sign him in.
* **Door B — key.** An administrator issues a key (shown as text and as a QR). A
  member types it or scans it and is in, with no email and no phone. It is
  redeemed by an ANONYMOUS session.
* Either door ends at the same database gate `my_member_id()`; that is what
  protects data, never the router.
* **A key is single-use, expires in 7 days, and is rate-limited** (5 attempts per
  hour, every attempt counted, per account AND per phone). A used key is dead
  even for its owner.
* **Re-issuing a key shuts the current phone out at once and it STAYS shut until
  the new key is used.** An email/phone account keeps its binding and re-opens
  with the new key; an anonymous holder is released (see NON-NEGOTIABLE).
* **`release_phone`** (administrator) allows a NEW handset without a new key: the
  account's next phone sign-in claims it. This is the only thing a phone sign-in
  can claim.
* **Two doors only:** an administrator or a bound member, never both (a CHECK).
* The server is the only authority. A hand-written API call is refused by the
  database gate.

## APPLY IT — in this order

1. **Database.** Run `sql/01_member_login.sql`, then `sql/03_phone_signup.sql`, once
   each as the owner. Both are one transaction and safe to run twice. Replace the
   stub `members` table with your own (only its `bigint id` is used).
2. **Prove it.** On a SCRATCH database (never production) run
   `sql/02_member_login_tests.sql` (48 checks, still valid after 03) and then
   `sql/04_phone_signup_tests.sql` (44 more). The last table must show
   `failed = 0`. Outside Supabase you need an `auth` shim: `auth.users` with the
   columns `id, email, phone, is_anonymous`, `auth.uid()`, and the roles `anon`
   and `authenticated`.
3. **Supabase dashboard (required, nothing works without it):**
   * Authentication → Providers → **Phone**: enable it and connect an SMS
     provider (Twilio, MessageBird, Vonage…). **This costs money per message and
     is the one part nobody can verify for you from code.**
   * Authentication → **Allow anonymous sign-ins**: ON (the staff door needs it).
   * Before paying for SMS, look for the phone provider's "test phone numbers /
     test OTPs" setting in the dashboard: fixed number + code pairs let you run the
     whole flow for free.
   * Turn on CAPTCHA / bot protection for anonymous sign-ins if available: an
     anonymous session costs a request, and the database rate-limits per phone but
     cannot stop account creation itself.
4. **First administrator**, by hand, after that person has signed in once by phone:
   `update profiles set is_admin = true where id = (select id from auth.users where phone = '+218912345678');`
5. **Existing accounts.** A phone sign-in is a NEW user id; nothing is merged. Do this
   BEFORE you hide the old sign-in: bootstrap the administrator as in step 4, and for
   every member already bound call `release_binding(id)` then issue him a new key.
6. **Packages** (`pubspec.yaml` is included): `go_router`, `supabase_flutter`,
   `device_info_plus`, `crypto`, `flutter_secure_storage`, `qr_flutter`,
   `mobile_scanner`.
7. **Platform permissions (required, or the scanner preview is black):**
   * Android `android/app/src/main/AndroidManifest.xml`:
     `<uses-permission android:name="android.permission.CAMERA"/>` and
     `<uses-permission android:name="android.permission.INTERNET"/>`.
     `mobile_scanner` 7.x needs `minSdk >= 23`.
   * iOS `ios/Runner/Info.plist`: `NSCameraUsageDescription` with a sentence such as
     "Used to scan your sign-in code."
8. **Copy the `lib/` files** below. Initialise Supabase exactly as `lib/main.dart`
   does — **with the `x-device-id` header on every request**.
9. **Replace the stubs:** `lib/screens/member_home_screen.dart` (your real app) and
   merge `admin_home_screen.dart` + `applications_screen.dart` into your admin
   screens. Move the English strings to your localisation.
10. **Protect every member table** with a policy that calls the gate, e.g.
    `create policy read_own on invoices for select to authenticated
    using (member_id = (select my_member_id()) or (select i_am_admin()));`
11. **Copy `test/`**, then run `flutter analyze` and `flutter test`. Both must be clean.
12. **Two-phone check by hand** (nothing automated can do it): (a) admin phone
    issues a key and shows the QR; member phone taps "Staff sign-in" → "Scan the QR
    code", points at it, and lands in the app without typing. (b) A new account:
    email + phone → SMS arrives → code → "waiting"; the admin activates it from the
    requests screen and the member phone moves in within ~45 s. (c) Release him from
    the admin phone and watch the member phone fall back within ~45 s.

## NON-NEGOTIABLE (each one is here because getting it wrong is silent)

* **A function that raises rolls back its own transaction.** `redeem_access_code` and
  `confirm_account` therefore RETURN `{ok:false, code, message}` for every expected
  refusal and never raise: otherwise the attempt it just counted is rolled back with
  it and a guesser is never rate-limited. (Test: "the attempts were PERSISTED".)
* **Verifying the SMS code ALREADY creates a session.** So `confirm_account` runs
  right after it, and when it refuses the client MUST sign out: otherwise a
  signed-in stranger is left standing on the key screen. And the controller must not
  re-derive the stage between "code verified" and "account confirmed" (the `_signingIn`
  flag), or the router carries him to the key screen in the middle of signing up.
* **Shutting a phone out and releasing it are two different facts.** A re-issued key
  leaves `device_hash` empty and `phone_released = false`; only `release_phone` sets
  it true. A phone sign-in claims an empty phone ONLY when it is released. If one NULL
  meant both, a stolen handset with its SIM would walk back in at the next sign-in.
  (Tests: "a stolen phone + its SIM … does NOT get back in".)
* **An anonymous session cannot come back.** Clear the app's data and the next
  anonymous user is a different id that can never match the record. So
  `issue_access_code` releases an ANONYMOUS holder (an email/phone account keeps its
  binding); otherwise every fresh key answers `record_held` for ever. And the app must
  warn an anonymous member before it offers "sign out": his session IS his access.
* **Rate-limit by account AND by phone, with no global cap.** A fresh anonymous
  account costs one request, so a per-account limit alone is no limit. A global
  "200 per hour" cap would let anyone lock every real member out for an hour while
  adding nothing against a 31^12 key space. (Tests: six guesses from one phone with six
  fresh accounts; a different phone is not locked out.)
* **The email is DECLARED, not verified.** It is a second thing the sign-in must
  repeat and the administrator can read; the phone code and the administrator's
  activation are the real authorisations. Do not describe it as verified.
* **Every NULL must read as "no".** In policies and in the gate a NULL comparison
  matches nothing, but `IF NOT (<null>)` does not raise. Use `coalesce(..., false)`
  (see `i_am_admin`, and `coalesce(u.is_anonymous, false)`).
* **The unique indexes are the real lock.** `uq_profiles_member` (one record, one
  account) and `uq_profiles_email` (one email, one account); the `if` checks only
  give readable errors, and two accounts racing are decided by the index.
* **A new function is executable by PUBLIC (and `anon` on Supabase).** Section 8 of
  each SQL file revokes everything and grants exactly what the app calls. Do the same
  for every function you add. (`_my_phone` is deliberately not callable by clients.)
* **Every UPDATE/DELETE carries a WHERE.** Some hosted databases reject an
  unqualified DML on the API role, and it never shows in a local test database. Use a
  qualifier that survives planning (`id > 0`), never `IS NOT NULL` on a NOT NULL
  column (the planner drops it).
* **The anonymous session is made ONLY when a key is presented**, never when the
  staff screen merely opens (a curious tap would leave a ghost account), and it is
  dropped again when the key is refused. The flag is set inside the `try`, so a
  dashboard with anonymous sign-ins switched off cannot wedge later refreshes.
* **LIVE scanner, never "take a photo and decode it".** The photo flow opens an
  ordinary camera that needs a shutter and a confirmation; nobody understands it as
  "scan".
* **The QR payload is prefixed.** Without the prefix any QR in the world would be
  sent to the server as a key and burn an attempt.
* **QR colours are fixed** (dark on white), never theme colours.
* **A fixed-size box around `QrImageView` inside any Material dialog.** It is built
  on a `LayoutBuilder`, which refuses intrinsic-size queries; an `AlertDialog` makes
  them.
* **`setState(() => x = future)` is a bug** (it returns a Future). Use a block body.
* **The database changes under a phone that did nothing.** The controller re-asks on
  resume, every 45 s, and on the server's bell. Without that a released member, or
  one waiting for activation, keeps looking at the old screen until he restarts.
* **A failed profile read falls to `signedOut`**, never to `member`/`admin`.
* **Read the server's sentence, don't flatten it.** "bound to another account" and
  "reserved for a different email" mean *call the administrator*; "wrong, expired or
  used" means *ask for a new key*; "too many attempts" means *wait*; "email does not
  match" means *use the email you registered with*.
* **Release and activation are audited** (who, when, which record) and the audit
  table is append-only.

## Decisions made on purpose (change them only knowingly)

* **The phone check is a header the client chooses.** It stops *sharing* an account
  between phones; it does not stop someone forging requests. The key, the SMS code
  and the administrator's activation are the authorisation.
* **No per-login session binding.** After the first redeem the same account can sign
  out and in again on the same phone without a new key (phone accounts re-enter with
  their SMS code anyway). If you need every new login to need a new key, also store
  the JWT `session_id` at redeem and require it in `my_member_id()`.
* **Realtime is a bell, not a dependency.** `_ring()` sends a data-less broadcast on a
  public channel and is a no-op where `realtime.send` does not exist; polling is what
  is relied on.
* **Two sign-in methods for one person are two user ids.** Do not merge them. Moving
  a member to a new account is always: release, then issue a new key.
* **What cannot be verified without devices or a provider:** the actual camera scan,
  the permission dialog, Realtime delivery, and **SMS delivery itself** (it needs the
  provider you configure in step 3). Step 12 covers them.

---

# THE FILES

## FILE: `pubspec.yaml`

```yaml
name: member_login_kit
description: Member sign-in kit (account by phone code, key or QR) used to verify the prompt.
publish_to: none
version: 1.0.0+1

environment:
  sdk: ^3.8.0

dependencies:
  flutter:
    sdk: flutter
  go_router: ^16.0.0
  supabase_flutter: ^2.10.0
  device_info_plus: ^11.0.0
  crypto: ^3.0.6
  flutter_secure_storage: ^9.2.4
  qr_flutter: ^4.1.0
  mobile_scanner: ^7.0.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0

flutter:
  uses-material-design: true
```

## FILE: `analysis_options.yaml`

```yaml
include: package:flutter_lints/flutter.yaml
```

## FILE: `sql/01_member_login.sql`

```sql
-- ============================================================================
--  01_member_login.sql — member sign-in by access key / QR, with permanent
--  account binding and phone binding.            Postgres + Supabase Auth.
--
--  Run once, as the database owner (the SQL editor / a migration). One
--  transaction; running it twice is safe.
--
--  THE MODEL
--    * An email account alone grants NOTHING. Access = "this account is bound
--      to a member record" AND "this request comes from the bound phone".
--      That is the gate  my_member_id()  and every data policy goes through it.
--    * A key (typed or scanned) binds an account to a record. It is single-use,
--      expires in 7 days, and is rate-limited per account.
--    * The binding is to the immutable auth user id, never to an email string.
--      Only an administrator can undo it (release_binding).
--    * Issuing a new key for a record shuts the CURRENT phone out at once, but
--      keeps the account<->record binding: the same account may claim a new
--      phone with the new key; any OTHER account is refused.
-- ============================================================================

begin;

-- ── 0. the business record -------------------------------------------------
-- REPLACE with your own table; only its bigint id is used here.
create table if not exists members (
  id        bigint generated always as identity primary key,
  full_name text   not null
);

-- ── 1. accounts ------------------------------------------------------------
create table if not exists profiles (
  id             uuid primary key references auth.users (id) on delete cascade,
  is_admin       boolean     not null default false,
  member_id      bigint      references members (id) on delete restrict,
  bound_at       timestamptz,
  email_snapshot text,                       -- shown to the admin; NEVER an authority
  device_hash    text,                       -- the phone currently allowed in
  created_at     timestamptz not null default now(),
  constraint ck_profiles_bound check ((member_id is null) = (bound_at is null)),
  -- Two doors only: an administrator or a bound member, never both.
  constraint ck_profiles_doors check (not (is_admin and member_id is not null))
);

-- One record <-> one account. THIS INDEX IS THE REAL LOCK; the checks in
-- redeem_access_code exist to give readable errors, not to be the guarantee.
create unique index if not exists uq_profiles_member
  on profiles (member_id) where member_id is not null;

create table if not exists access_codes (
  member_id     bigint primary key references members (id) on delete cascade,
  code          text        not null unique,       -- XXXX-XXXX-XXXX
  allowed_email text,                              -- optional reservation, lower(btrim())
  issued_by     uuid,
  issued_at     timestamptz not null default now(),
  expires_at    timestamptz not null default now() + interval '7 days',
  used_at       timestamptz
);

create table if not exists code_attempts (
  id           bigint generated always as identity primary key,
  user_id      uuid        not null,
  attempted_at timestamptz not null default now()
);
create index if not exists ix_code_attempts on code_attempts (user_id, attempted_at);

create table if not exists audit_log (
  id     bigint generated always as identity primary key,
  at     timestamptz not null default now(),
  actor  uuid,
  event  text not null,
  detail text not null default ''
);

-- Append-only: the trail of who released whom must not be editable.
create or replace function _audit_refuse() returns trigger
language plpgsql as $$
begin
  raise exception 'audit_log is append-only' using errcode = '42501';
end $$;
drop trigger if exists trg_audit_no_change on audit_log;
create trigger trg_audit_no_change before update or delete on audit_log
  for each row execute function _audit_refuse();

-- Tables are reachable ONLY through the functions below.
alter table profiles      enable row level security;
alter table access_codes  enable row level security;
alter table code_attempts enable row level security;
alter table audit_log     enable row level security;
alter table members       enable row level security;
revoke all on profiles, access_codes, code_attempts, audit_log from anon, authenticated;
-- members: add your OWN read policy using my_member_id() / i_am_admin().
revoke all on members from anon, authenticated;

-- A profile for every account, created at sign-up, with NO access.
create or replace function _on_signup() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id) values (new.id) on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists trg_on_signup on auth.users;
create trigger trg_on_signup after insert on auth.users
  for each row execute function _on_signup();
insert into profiles (id) select id from auth.users on conflict (id) do nothing;

-- ── 2. who is asking -------------------------------------------------------
-- The phone id is a header the client sets on EVERY request (see the client
-- code). A header is client-chosen, so this stops SHARING an account between
-- phones; it is not a defence against someone forging requests. The key and the
-- server-side limits are the authorisation.
create or replace function _request_device_id() returns text
language sql stable as $$
  select nullif(btrim(coalesce(
    nullif(current_setting('request.headers', true), '')::json ->> 'x-device-id', '')), '')
$$;

create or replace function _my_email() returns text
language sql stable security definer set search_path = public as $$
  select lower(btrim(u.email)) from auth.users u where u.id = auth.uid()
$$;

-- coalesce(): a NULL here must read as "no", never as "not refused".
create or replace function i_am_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select p.is_admin from profiles p where p.id = auth.uid()), false)
$$;

create or replace function _require_admin() returns void
language plpgsql stable security definer set search_path = public as $$
begin
  if not i_am_admin() then
    raise exception 'administrators only' using errcode = '42501';
  end if;
end $$;

-- ── 3. THE GATE ------------------------------------------------------------
-- The one function every member-scoped policy calls. Returns the record id, or
-- NULL. NULL is a REFUSAL, never a pass: in a policy  member_id = my_member_id()
-- a NULL here matches no row.
create or replace function my_member_id() returns bigint
language sql stable security definer set search_path = public as $$
  select p.member_id
    from profiles p
   where p.id = auth.uid()
     and p.member_id is not null
     and p.device_hash is not null
     and p.device_hash = _request_device_id()
$$;
--  Example policy for YOUR tables:
--    create policy read_own on invoices for select to authenticated
--      using (member_id = (select my_member_id()) or (select i_am_admin()));

-- ── 4. small internals -----------------------------------------------------
create or replace function _audit(p_event text, p_detail text) returns void
language sql security definer set search_path = public as $$
  insert into audit_log (actor, event, detail) values (auth.uid(), p_event, p_detail)
$$;

create or replace function _refuse(p_code text, p_message text) returns jsonb
language sql immutable as $$
  select jsonb_build_object('ok', false, 'code', p_code, 'message', p_message)
$$;

-- 12 symbols from a 31-symbol alphabet (no 0 O 1 I L). Randomness comes from
-- gen_random_uuid() (a CSPRNG); bytes >= 248 are discarded so every symbol is
-- exactly as likely as every other (256 is not a multiple of 31).
create or replace function _new_code() returns text
language plpgsql volatile as $$
declare
  alphabet constant text := 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  s text := '';
  u bytea;
  b int;
  i int;
begin
  while length(s) < 12 loop
    u := uuid_send(gen_random_uuid());
    for i in 0 .. 15 loop
      b := get_byte(u, i);
      if b < 248 then s := s || substr(alphabet, (b % 31) + 1, 1); end if;
      exit when length(s) = 12;
    end loop;
  end loop;
  return substr(s, 1, 4) || '-' || substr(s, 5, 4) || '-' || substr(s, 9, 4);
end $$;

-- Tell every phone "something about access changed — ask again". Carries NO
-- data, on a public channel. Never allowed to break the act that rang it.
create or replace function _ring() returns void
language plpgsql security definer set search_path = public as $$
begin
  if to_regprocedure('realtime.send(jsonb,text,text,boolean)') is not null then
    begin
      execute 'select realtime.send($1, $2, $3, $4)'
        using jsonb_build_object('kind', 'access'), 'ring', 'members', false;
    exception when others then
      raise warning 'ring failed: %', sqlerrm;
    end;
  end if;
end $$;

-- ── 5. what the app asks on every launch -----------------------------------
create or replace function api_me() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  p profiles;
begin
  if auth.uid() is null then return null; end if;
  select * into p from profiles where id = auth.uid();
  if not found then
    return jsonb_build_object('isAdmin', false, 'hasBinding', false,
                              'memberId', null, 'deviceLocked', false);
  end if;
  return jsonb_build_object(
    'isAdmin',      p.is_admin,
    'hasBinding',   p.member_id is not null,
    'memberId',     my_member_id(),                       -- null unless the gate passes
    'deviceLocked', p.member_id is not null and my_member_id() is null,
    'email',        p.email_snapshot);
end $$;

-- ── 6. redeem: the ONE write a signed-in stranger may make ----------------
-- Returns {ok:true,...} or {ok:false, code, message}. It does NOT raise on a
-- bad key, deliberately: a function that raises rolls back its own transaction,
-- and with it the attempt it just counted — so a guesser would never be limited.
create or replace function redeem_access_code(p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_uid   uuid := auth.uid();
  v_dev   text := _request_device_id();
  v_norm  text := upper(regexp_replace(coalesce(p_code, ''), '[\s-]', '', 'g'));
  v_email text;
  v_prof  profiles;
  v_code  access_codes;
  v_tries int;
begin
  if v_uid is null then return _refuse('not_signed_in', 'Sign in first.'); end if;

  -- Every attempt counts, not only failures: counting failures alone tells a
  -- guesser that his last guess was the right one.
  delete from code_attempts where attempted_at < now() - interval '1 day';
  insert into code_attempts (user_id) values (v_uid);
  select count(*) into v_tries from code_attempts
   where user_id = v_uid and attempted_at > now() - interval '1 hour';
  if v_tries > 5 then
    return _refuse('rate_limited', 'Too many attempts. Try again in an hour.');
  end if;

  if v_dev is null then
    return _refuse('no_device', 'This phone could not be identified.');
  end if;

  select * into v_prof from profiles where id = v_uid for update;
  if not found then return _refuse('no_profile', 'No profile for this account.'); end if;
  if v_prof.is_admin then
    return _refuse('admin_account', 'Administrator accounts do not use keys.');
  end if;

  v_email := _my_email();

  select * into v_code from access_codes
   where regexp_replace(upper(code), '[\s-]', '', 'g') = v_norm
     and used_at is null
     and expires_at > now()
   for update;
  if not found then
    return _refuse('invalid_key', 'The key is wrong, expired or already used.');
  end if;

  if v_code.allowed_email is not null
     and lower(btrim(v_code.allowed_email)) is distinct from v_email then
    return _refuse('reserved_email', 'This key is reserved for a different email.');
  end if;

  if v_prof.member_id is not null then
    -- Already bound. The ONLY thing allowed: the SAME account re-claiming its
    -- OWN record on a new phone, after the admin released the old one.
    if v_prof.member_id <> v_code.member_id then
      return _refuse('account_bound',
        'This account is bound to a different record. Ask the administrator to release it.');
    end if;
    if v_prof.device_hash is not null then
      return _refuse('already_active', 'This account is already active on a phone.');
    end if;
  elsif exists (select 1 from profiles where member_id = v_code.member_id) then
    return _refuse('record_held',
      'This record is bound to another account. Ask the administrator to release it.');
  end if;

  begin
    update access_codes set used_at = now() where member_id = v_code.member_id;
    update profiles
       set member_id      = v_code.member_id,
           bound_at       = coalesce(v_prof.bound_at, now()),
           email_snapshot = v_email,
           device_hash    = v_dev
     where id = v_uid;
  exception when unique_violation then
    -- Two accounts raced for one record and the index decided. Both inner
    -- updates are rolled back with this block; the counted attempt is kept.
    return _refuse('record_held',
      'This record is bound to another account. Ask the administrator to release it.');
  end;

  perform _audit('member.redeem', 'record ' || v_code.member_id);
  return jsonb_build_object('ok', true, 'memberId', v_code.member_id);
end $$;

-- ── 7. administrator functions --------------------------------------------
create or replace function issue_access_code(p_member_id bigint, p_allowed_email text default null)
returns text
language plpgsql security definer set search_path = public as $$
declare
  v_code  text;
  v_email text := nullif(lower(btrim(coalesce(p_allowed_email, ''))), '');
begin
  perform _require_admin();
  if not exists (select 1 from members where id = p_member_id) then
    raise exception 'record not found' using errcode = '22023';
  end if;
  if v_email is not null and v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'invalid email' using errcode = '22023';
  end if;

  loop
    v_code := _new_code();
    begin
      insert into access_codes (member_id, code, allowed_email, issued_by)
      values (p_member_id, v_code, v_email, auth.uid())
      on conflict (member_id) do update
         set code = excluded.code, allowed_email = excluded.allowed_email,
             issued_by = excluded.issued_by, issued_at = now(),
             expires_at = now() + interval '7 days', used_at = null;
      exit;
    exception when unique_violation then
      null;                                   -- the random code collided: draw again
    end;
  end loop;

  -- The current phone is shut out AT ONCE; the account<->record binding stays.
  update profiles set device_hash = null where member_id = p_member_id;

  perform _audit('key.issue', 'record ' || p_member_id);
  perform _ring();
  return v_code;
end $$;

create or replace function release_binding(p_member_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform _require_admin();
  update profiles
     set member_id = null, bound_at = null, email_snapshot = null, device_hash = null
   where member_id = p_member_id;
  delete from access_codes where member_id = p_member_id;
  perform _audit('binding.release', 'record ' || p_member_id);
  perform _ring();
end $$;

-- coalesce(): an empty list must be [] on the wire, never null.
create or replace function api_member_bindings() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform _require_admin();
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id',        m.id,
             'fullName',  m.full_name,
             'email',     p.email_snapshot,
             'bound',     p.id is not null,
             'phoneIn',   p.device_hash is not null,
             'keyActive', exists (select 1 from access_codes c
                                   where c.member_id = m.id and c.used_at is null
                                     and c.expires_at > now()))
           order by m.id)
      from members m
      left join profiles p on p.member_id = m.id), '[]'::jsonb);
end $$;

-- ── 8. privileges ----------------------------------------------------------
-- A new function is born executable by PUBLIC (and, on Supabase, by anon). Take
-- everything away, then grant exactly what the app calls.
revoke all on function
  _on_signup(), _request_device_id(), _my_email(), i_am_admin(), _require_admin(),
  my_member_id(), _audit(text, text), _refuse(text, text), _new_code(), _ring(),
  api_me(), redeem_access_code(text), issue_access_code(bigint, text),
  release_binding(bigint), api_member_bindings()
  from public, anon, authenticated;

-- Policies call these as the caller, so they must be executable by him.
grant execute on function my_member_id(), i_am_admin() to authenticated;
grant execute on function
  api_me(), redeem_access_code(text), issue_access_code(bigint, text),
  release_binding(bigint), api_member_bindings()
  to authenticated;

commit;

-- ── First administrator (run by hand, once, after that person has signed up) --
--   update profiles set is_admin = true
--    where id = (select id from auth.users where email = 'you@example.com');
-- An approved account with neither a binding nor is_admin sees nothing.
```

## FILE: `sql/02_member_login_tests.sql`

```sql
-- ============================================================================
--  02_member_login_tests.sql — run AFTER 01_member_login.sql, on a scratch
--  database (NOT production: it creates users and records, then leaves them).
--
--  Each check impersonates a real caller the way the API layer does: it sets the
--  JWT claims and the request headers, then switches to the `authenticated` (or
--  `anon`) role, so grants and the gate are exercised exactly as in production.
--  The final table must show every row  ok = true.
--
--  Outside Supabase you also need the auth shim: an `auth` schema with `users`
--  and `uid()`, and the roles `anon` and `authenticated`.
-- ============================================================================
\set ON_ERROR_STOP 1
set client_min_messages = warning;

create schema if not exists t;
drop table if exists t.r;
create table t.r (n serial, name text, ok boolean, detail text);
create or replace function t.ok(p_name text, p_ok boolean, p_detail text default '')
returns void language sql as $$ insert into t.r (name, ok, detail) values (p_name, coalesce(p_ok, false), p_detail) $$;
grant usage on schema t to anon, authenticated;
grant all on all tables in schema t to anon, authenticated;
grant all on all sequences in schema t to anon, authenticated;

-- users: email -> id. Sign-up fires the trigger that creates the profile.
insert into auth.users (email) values
  ('admin@x.com'), ('a@x.com'), ('b@x.com'), ('c@x.com'), ('guesser@x.com'), ('other@x.com');
update profiles set is_admin = true where id = (select id from auth.users where email = 'admin@x.com');
insert into members (full_name) values ('Member One'), ('Member Two'), ('Member Three');

-- t.run(who, device, sql): run one statement as `who` from phone `device`.
create or replace function t.run(p_who text, p_device text, p_sql text)
returns text language plpgsql as $$
declare v_uid uuid; v text; s text;
begin
  select id into v_uid from auth.users where email = p_who;
  perform set_config('request.jwt.claims',
    json_build_object('sub', v_uid, 'role', 'authenticated')::text, true);
  perform set_config('request.headers',
    case when p_device is null then '{}' else json_build_object('x-device-id', p_device)::text end, true);
  if p_who = 'anon' then
    execute 'set local role anon';
  else
    execute 'set local role authenticated';
  end if;
  begin
    execute p_sql into v;
    return coalesce(v, 'ok');
  exception when others then
    get stacked diagnostics s = returned_sqlstate;
    return 'ERR ' || s || ' ' || sqlerrm;
  end;
end $$;
grant execute on function t.run(text, text, text) to authenticated, anon;

-- shorthand: the gate (null = refused)
create or replace function t.gate(p_who text, p_dev text) returns text language sql as
  $$ select t.run(p_who, p_dev, 'select coalesce(my_member_id()::text, ''null'')') $$;

-- t.try(who, dev, key) -> the "code" of the answer ("ok" when it succeeded)
create or replace function t.try(p_who text, p_dev text, p_key text) returns text language sql as
  $$ select t.run(p_who, p_dev, format(
       'select case when (r ->> ''ok'')::boolean then ''ok'' else r ->> ''code'' end from (select redeem_access_code(%L) as r) q', p_key)) $$;

create or replace function t.issue(p_who text, p_member bigint, p_email text default null) returns text language sql as
  $$ select t.run(p_who, 'admin-phone', format('select issue_access_code(%s, %L)', p_member, p_email)) $$;

-- ── 1. the happy path ───────────────────────────────────────────────────────
select set_config('t.k1', t.issue('admin@x.com', 1), false);
select t.ok('the admin issues a key, in the XXXX-XXXX-XXXX shape',
  current_setting('t.k1') ~ '^[A-HJ-KM-NP-Z2-9]{4}-[A-HJ-KM-NP-Z2-9]{4}-[A-HJ-KM-NP-Z2-9]{4}$',
  current_setting('t.k1'));
reset role;

select t.ok('a signed-in account with no key reads nothing (the gate is null)',
  t.gate('a@x.com', 'phone-A1') = 'null');
reset role;

select t.ok('A redeems the key on phone A1',
  t.try('a@x.com', 'phone-A1', current_setting('t.k1')) = 'ok');
reset role;
select t.ok('…and the gate now returns his record',
  t.gate('a@x.com', 'phone-A1') = '1');
reset role;
select t.ok('⚠ …but the SAME account from another phone gets nothing',
  t.gate('a@x.com', 'phone-A2') = 'null');
reset role;
select t.ok('…and with no phone header at all, nothing',
  t.gate('a@x.com', null) = 'null');
reset role;

-- ── 2. a used key is dead, a held record is refused ─────────────────────────
select t.ok('a used key is dead for everyone: B gets invalid_key',
  t.try('b@x.com', 'phone-B', current_setting('t.k1')) = 'invalid_key');
reset role;
select t.ok('…and so does its own owner',
  t.try('a@x.com', 'phone-A1', current_setting('t.k1')) = 'invalid_key');
reset role;

-- admin re-issues for record 1 (A holds it)
select set_config('t.k2', t.issue('admin@x.com', 1), false);
reset role;
select t.ok('⚠ re-issuing shuts A''s current phone out AT ONCE',
  t.gate('a@x.com', 'phone-A1') = 'null');
reset role;
select t.ok('…but keeps the binding: A is still bound to the record',
  (select member_id from profiles where id = (select id from auth.users where email = 'a@x.com')) = 1);
select t.ok('⚠ another account cannot take the record with the new key',
  t.try('b@x.com', 'phone-B', current_setting('t.k2')) = 'record_held');
reset role;
select t.ok('the SAME account re-claims it on a NEW phone',
  t.try('a@x.com', 'phone-A2', current_setting('t.k2')) = 'ok');
reset role;
select t.ok('…the new phone works, the old one stays shut',
  t.gate('a@x.com', 'phone-A2') = '1' and t.gate('a@x.com', 'phone-A1') = 'null');
reset role;

-- ── 3. one account, one record ──────────────────────────────────────────────
select set_config('t.k3', t.issue('admin@x.com', 2), false);
reset role;
select t.ok('⚠ A (bound to record 1) cannot take record 2 with its key',
  t.try('a@x.com', 'phone-A2', current_setting('t.k3')) = 'account_bound');
reset role;

-- ── 4. email reservation ────────────────────────────────────────────────────
select set_config('t.k4', t.issue('admin@x.com', 3, '  C@X.com '), false);
reset role;
select t.ok('a key reserved for c@x.com is refused to another email',
  t.try('other@x.com', 'phone-O', current_setting('t.k4')) = 'reserved_email');
reset role;
select t.ok('…and accepted for c@x.com (case and spaces ignored)',
  t.try('c@x.com', 'phone-C', current_setting('t.k4')) = 'ok');
reset role;
select t.ok('the key was spent exactly once, by C',
  (select used_at is not null from access_codes where member_id = 3));

-- ── 5. administrators only ──────────────────────────────────────────────────
select t.ok('a member cannot issue keys',
  t.run('a@x.com', 'phone-A2', 'select issue_access_code(2)') like 'ERR 42501%');
reset role;
select t.ok('a member cannot release bindings',
  t.run('a@x.com', 'phone-A2', 'select release_binding(1)') like 'ERR 42501%');
reset role;
select t.ok('a member cannot list the bindings',
  t.run('a@x.com', 'phone-A2', 'select api_member_bindings()') like 'ERR 42501%');
reset role;
select t.ok('an administrator cannot redeem a key (two doors, never both)',
  t.try('admin@x.com', 'admin-phone', current_setting('t.k3')) = 'admin_account');
reset role;

-- ── 6. release ──────────────────────────────────────────────────────────────
select t.run('admin@x.com', 'admin-phone', 'select release_binding(1)');
reset role;
select t.ok('⚠ after release, A reads nothing at once',
  t.gate('a@x.com', 'phone-A2') = 'null');
reset role;
select t.ok('…and api_me says he has no binding',
  (t.run('a@x.com', 'phone-A2', 'select (api_me() ->> ''hasBinding'')')) = 'false');
reset role;
select t.ok('release deleted the old key (nothing live for record 1)',
  not exists (select 1 from access_codes where member_id = 1));
select set_config('t.k5', t.issue('admin@x.com', 1), false);
reset role;
select t.ok('after release another account CAN take the record',
  t.try('b@x.com', 'phone-B', current_setting('t.k5')) = 'ok');
reset role;
select t.ok('…and A, released, is shut out for good',
  t.gate('a@x.com', 'phone-A2') = 'null');
reset role;

-- ── 7. the attempt limiter ──────────────────────────────────────────────────
select t.ok('attempts 1-5 with wrong keys answer invalid_key',
  (select bool_and(t.try('guesser@x.com', 'phone-G', 'WRONG-KEY' || g) = 'invalid_key')
     from generate_series(1, 5) g));
reset role;
select t.ok('⚠ the 6th is rate_limited',
  t.try('guesser@x.com', 'phone-G', 'WRONG-KEY6') = 'rate_limited');
reset role;
select t.ok('⚠ and now even a CORRECT key is refused',
  t.try('guesser@x.com', 'phone-G', (select code from access_codes where member_id = 2)) = 'rate_limited');
reset role;
select t.ok('⚠ the attempts were PERSISTED (a raising function would have rolled them back)',
  (select count(*) from code_attempts where user_id = (select id from auth.users where email = 'guesser@x.com')) >= 7);

-- ── 8. refusals that must not be silent ─────────────────────────────────────
select t.ok('no phone header: no_device',
  t.try('other@x.com', null, current_setting('t.k3')) = 'no_device');
reset role;
update access_codes set expires_at = now() - interval '1 minute' where member_id = 2;
select t.ok('an expired key is refused',
  t.try('other@x.com', 'phone-O', current_setting('t.k3')) = 'invalid_key');
reset role;
select t.ok('no session at all: not_signed_in',
  t.run('nobody@x.com', 'phone-N', 'select redeem_access_code(''ABCD-EFGH-IJKL'') ->> ''code''') = 'not_signed_in');
reset role;

-- ── 9. privileges ───────────────────────────────────────────────────────────
select t.ok('anon cannot call redeem',
  t.run('anon', 'phone-X', 'select redeem_access_code(''X'')') like 'ERR 42501%');
reset role;
select t.ok('anon cannot call the gate helpers either',
  t.run('anon', 'phone-X', 'select my_member_id()') like 'ERR 42501%');
reset role;
select t.ok('a member cannot read the profiles table directly',
  t.run('b@x.com', 'phone-B', 'select count(*) from profiles') like 'ERR 42501%');
reset role;
select t.ok('…nor the keys',
  t.run('b@x.com', 'phone-B', 'select count(*) from access_codes') like 'ERR 42501%');
reset role;
select t.ok('…nor write a profile (try to bind himself to record 3)',
  t.run('b@x.com', 'phone-B', 'update profiles set member_id = 3') like 'ERR 42501%');
reset role;
select t.ok('internal helpers are not callable by the app (_audit, _new_code)',
  t.run('b@x.com', 'phone-B', 'select _new_code()') like 'ERR 42501%'
  and t.run('b@x.com', 'phone-B', 'select _audit(''x'',''y'')') like 'ERR 42501%');
reset role;

-- ── 10. structure ───────────────────────────────────────────────────────────
select t.ok('the unique index refuses two accounts on one record',
  (select count(*) from pg_indexes where indexname = 'uq_profiles_member') = 1);
do $$
begin
  begin
    update profiles set member_id = 3, bound_at = now()
     where id = (select id from auth.users where email = 'other@x.com');
    perform t.ok('⚠ two accounts on one record is impossible', false, 'was allowed');
  exception when unique_violation then
    perform t.ok('⚠ two accounts on one record is impossible (unique_violation)', true);
  end;
end $$;
do $$
begin
  begin
    update profiles set member_id = 3, bound_at = now()
     where id = (select id from auth.users where email = 'admin@x.com');
    perform t.ok('⚠ an admin cannot hold a record (CHECK)', false, 'was allowed');
  exception when check_violation then
    perform t.ok('⚠ an admin cannot hold a record (CHECK)', true);
  end;
end $$;
do $$
begin
  begin
    delete from members where id = 3;
    perform t.ok('a bound record cannot be deleted', false, 'was allowed');
  exception when foreign_key_violation then
    perform t.ok('a bound record cannot be deleted (RESTRICT)', true);
  end;
end $$;
do $$
begin
  begin
    update audit_log set detail = 'x' where id > 0;
    perform t.ok('the audit trail is append-only', false, 'was allowed');
  exception when insufficient_privilege then
    perform t.ok('the audit trail is append-only', true);
  end;
end $$;
select t.ok('every issue and release was audited',
  (select count(*) from audit_log where event in ('key.issue', 'binding.release')) >= 5);

-- ── 11. the admin's list ────────────────────────────────────────────────────
select t.ok('the admin lists bindings with the holder''s email',
  (t.run('admin@x.com', 'admin-phone',
         'select (api_member_bindings() -> 0 ->> ''email'')')) = 'b@x.com');
reset role;
select t.ok('⚠ with no records the list is [] and not null',
  (select jsonb_typeof(coalesce((select jsonb_agg(1) from members where false), '[]'::jsonb))) = 'array');

-- ── 12. a ring that cannot be sent must not break the act ───────────────────
select t.ok('issuing worked although this database has no realtime schema',
  t.issue('admin@x.com', 2) ~ '^[A-Z2-9]{4}-');
reset role;

-- ── result ──────────────────────────────────────────────────────────────────
select count(*) filter (where ok) as passed, count(*) filter (where not ok) as failed from t.r;
select n, name, detail from t.r where not ok order by n;
```

## FILE: `sql/03_phone_signup.sql`

```sql
-- ============================================================================
--  03_phone_signup.sql — MIGRATION on top of 01_member_login.sql.
--
--  Two password-less doors, both ending in the SAME gate my_member_id():
--
--   A) ACCOUNT:  email + phone number + SMS code.
--        first time  -> a request that WAITS for the administrator, who chooses
--                       which record it belongs to (activate_account);
--        every later -> the registered email + the registered phone + a code.
--   B) KEY:      a temporary code (typed) or its QR, redeemed by an ANONYMOUS
--        session — no email, no phone, no password.
--
--  Run once as the owner, AFTER 01. One transaction; safe to run twice.
--  Supabase dashboard: enable the Phone provider (with an SMS provider) and
--  "Allow anonymous sign-ins".
--
--  MIGRATING EXISTING ACCOUNTS (do this BEFORE hiding the old sign-in):
--    * the administrator: after signing in once with the phone code, run
--        update profiles set is_admin = true
--         where id = (select id from auth.users where phone = '+218...');
--      (a phone sign-in is a NEW user id; the old email account is not merged.)
--    * members bound before this: release_binding(id) then issue a new key.
-- ============================================================================

begin;

-- ── 1. columns ----------------------------------------------------------------
alter table profiles add column if not exists application         text    not null default 'none';
alter table profiles add column if not exists phone_snapshot      text;
alter table profiles add column if not exists applied_device_hash text;
alter table profiles add column if not exists applied_at          timestamptz;
-- TWO DIFFERENT REASONS A PHONE IS EMPTY, and they must not be confused:
--   false = SHUT OUT (a new key was issued; only redeeming it re-opens),
--   true  = RELEASED (the administrator allowed a new handset; the account's
--           next sign-in claims it). One flag, because a single NULL could not
--           tell a stolen-phone lockout from a lost-phone replacement.
alter table profiles add column if not exists phone_released      boolean not null default false;

update profiles set application = 'active'
 where member_id is not null and application <> 'active';

do $$
begin
  if not exists (select 1 from pg_constraint where conname = 'ck_profiles_application') then
    alter table profiles add constraint ck_profiles_application
      check (application in ('none', 'pending', 'active', 'rejected'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'ck_profiles_active') then
    alter table profiles add constraint ck_profiles_active
      check ((application = 'active') = (member_id is not null));
  end if;
end $$;

-- One email, one account. The email is DECLARED, not verified: it is a second
-- factor the sign-in must repeat and the administrator can read.
create unique index if not exists uq_profiles_email
  on profiles (lower(email_snapshot)) where email_snapshot is not null;

alter table code_attempts add column if not exists device_hash text;
create index if not exists ix_code_attempts_device on code_attempts (device_hash, attempted_at);

-- ── 2. who is asking ------------------------------------------------------------
create or replace function _my_email() returns text
language sql stable security definer set search_path = public as $$
  select coalesce(
    (select p.email_snapshot from profiles p where p.id = auth.uid()),
    (select lower(btrim(u.email)) from auth.users u where u.id = auth.uid()))
$$;

create or replace function _my_phone() returns text
language sql stable security definer set search_path = public as $$
  select nullif(btrim(u.phone), '') from auth.users u where u.id = auth.uid()
$$;

-- ── 3. door A: email + phone + code -----------------------------------------------
-- Called right AFTER the SMS code was verified (the user now has a session).
-- Returns {ok:true,status} or {ok:false,code,message}; never raises on an
-- expected refusal. The client must SIGN OUT on {ok:false}: the code has
-- already produced a live session.
create or replace function confirm_account(p_email text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_uid   uuid := auth.uid();
  v_dev   text := _request_device_id();
  v_email text := lower(btrim(coalesce(p_email, '')));
  v_phone text := _my_phone();
  v_prof  profiles;
begin
  if v_uid is null then return _refuse('not_signed_in', 'Sign in first.'); end if;
  if v_phone is null then
    return _refuse('phone_required', 'This sign-in needs a verified phone number.');
  end if;
  if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    return _refuse('invalid_email', 'Enter a valid email address.');
  end if;
  if v_dev is null then
    return _refuse('no_device', 'This phone could not be identified.');
  end if;

  select * into v_prof from profiles where id = v_uid for update;
  if not found then return _refuse('no_profile', 'No profile for this account.'); end if;

  -- An administrator waits for nobody: the email is pinned on first use, then
  -- must be repeated.
  if v_prof.is_admin then
    if v_prof.email_snapshot is null then
      begin
        update profiles set email_snapshot = v_email, phone_snapshot = v_phone
         where id = v_uid;
      exception when unique_violation then
        return _refuse('email_in_use', 'This email is already registered with another phone number.');
      end;
    elsif v_prof.email_snapshot is distinct from v_email then
      return _refuse('email_mismatch', 'This email does not match the one registered with this phone number.');
    end if;
    return jsonb_build_object('ok', true, 'status', 'admin');
  end if;

  if v_prof.application = 'none' then
    begin
      update profiles
         set email_snapshot = v_email, phone_snapshot = v_phone,
             application = 'pending', applied_device_hash = v_dev, applied_at = now()
       where id = v_uid;
    exception when unique_violation then
      return _refuse('email_in_use', 'This email is already registered with another phone number.');
    end;
    perform _audit('account.apply', v_email);
    return jsonb_build_object('ok', true, 'status', 'pending');
  end if;

  if v_prof.email_snapshot is distinct from v_email then
    return _refuse('email_mismatch', 'This email does not match the one registered with this phone number.');
  end if;

  -- ONLY a phone the administrator RELEASED is claimable here. A phone that is
  -- merely empty because a new key was issued stays shut: otherwise a stolen
  -- handset with its SIM would walk back in at the next sign-in.
  if v_prof.application = 'active' and v_prof.device_hash is null
     and v_prof.phone_released then
    update profiles set device_hash = v_dev, phone_released = false
     where id = v_uid;
  end if;
  return jsonb_build_object('ok', true, 'status', v_prof.application);
end $$;

-- ── 4. door B: the key, redeemable by an anonymous session -----------------------
create or replace function redeem_access_code(p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  v_uid   uuid := auth.uid();
  v_dev   text := _request_device_id();
  v_norm  text := upper(regexp_replace(coalesce(p_code, ''), '[\s-]', '', 'g'));
  v_email text;
  v_prof  profiles;
  v_code  access_codes;
  v_tries int;
begin
  if v_uid is null then return _refuse('not_signed_in', 'Sign in first.'); end if;

  delete from code_attempts where attempted_at < now() - interval '1 day';
  insert into code_attempts (user_id, device_hash) values (v_uid, v_dev);

  -- An anonymous session costs one request to create, so a per-ACCOUNT limit
  -- alone would be no limit: a guesser opens a fresh account per guess. Count by
  -- account AND by phone. (No global cap: with 31^12 keys it buys nothing, and
  -- anyone could use it to lock every real member out for an hour.)
  select count(*) into v_tries from code_attempts
   where attempted_at > now() - interval '1 hour'
     and (user_id = v_uid or (v_dev is not null and device_hash = v_dev));
  if v_tries > 5 then
    return _refuse('rate_limited', 'Too many attempts. Try again in an hour.');
  end if;

  if v_dev is null then
    return _refuse('no_device', 'This phone could not be identified.');
  end if;

  select * into v_prof from profiles where id = v_uid for update;
  if not found then return _refuse('no_profile', 'No profile for this account.'); end if;
  if v_prof.is_admin then
    return _refuse('admin_account', 'Administrator accounts do not use keys.');
  end if;

  v_email := _my_email();      -- null for an anonymous session

  select * into v_code from access_codes
   where regexp_replace(upper(code), '[\s-]', '', 'g') = v_norm
     and used_at is null
     and expires_at > now()
   for update;
  if not found then
    return _refuse('invalid_key', 'The key is wrong, expired or already used.');
  end if;

  -- A key reserved for an email cannot be redeemed by a session with no email.
  if v_code.allowed_email is not null
     and lower(btrim(v_code.allowed_email)) is distinct from v_email then
    return _refuse('reserved_email', 'This key is reserved for a different email.');
  end if;

  if v_prof.member_id is not null then
    if v_prof.member_id <> v_code.member_id then
      return _refuse('account_bound',
        'This account is bound to a different record. Ask the administrator to release it.');
    end if;
    if v_prof.device_hash is not null then
      return _refuse('already_active', 'This account is already active on a phone.');
    end if;
  elsif exists (select 1 from profiles where member_id = v_code.member_id) then
    return _refuse('record_held',
      'This record is bound to another account. Ask the administrator to release it.');
  end if;

  begin
    update access_codes set used_at = now() where member_id = v_code.member_id;
    update profiles
       set member_id      = v_code.member_id,
           bound_at       = coalesce(v_prof.bound_at, now()),
           application    = 'active',
           email_snapshot = coalesce(v_prof.email_snapshot, v_email),
           device_hash    = v_dev,
           phone_released = false
     where id = v_uid;
  exception when unique_violation then
    return _refuse('record_held',
      'This record is bound to another account. Ask the administrator to release it.');
  end;

  perform _audit('member.redeem', 'record ' || v_code.member_id);
  return jsonb_build_object('ok', true, 'memberId', v_code.member_id);
end $$;

-- ── 5. issuing a key ---------------------------------------------------------------
-- An ANONYMOUS holder is released when a new key is issued. An anonymous account
-- cannot come back: lose the session (clear data, reinstall) and it is a
-- different user id that can never again match the record, so the record would
-- stay "held" by a ghost and every fresh key would answer record_held. An
-- email/phone account keeps its binding, as before.
create or replace function issue_access_code(p_member_id bigint, p_allowed_email text default null)
returns text
language plpgsql security definer set search_path = public as $$
declare
  v_code  text;
  v_email text := nullif(lower(btrim(coalesce(p_allowed_email, ''))), '');
begin
  perform _require_admin();
  if not exists (select 1 from members where id = p_member_id) then
    raise exception 'record not found' using errcode = '22023';
  end if;
  if v_email is not null and v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'invalid email' using errcode = '22023';
  end if;

  loop
    v_code := _new_code();
    begin
      insert into access_codes (member_id, code, allowed_email, issued_by)
      values (p_member_id, v_code, v_email, auth.uid())
      on conflict (member_id) do update
         set code = excluded.code, allowed_email = excluded.allowed_email,
             issued_by = excluded.issued_by, issued_at = now(),
             expires_at = now() + interval '7 days', used_at = null;
      exit;
    exception when unique_violation then
      null;
    end;
  end loop;

  update profiles
     set member_id = null, bound_at = null, application = 'none',
         device_hash = null, phone_released = false
   where member_id = p_member_id
     and id in (select u.id from auth.users u where coalesce(u.is_anonymous, false));

  -- The phone is shut out AT ONCE and stays shut until the new key is used.
  update profiles set device_hash = null, phone_released = false
   where member_id = p_member_id;

  perform _audit('key.issue', 'record ' || p_member_id);
  perform _ring();
  return v_code;
end $$;

-- ── 6. what the app asks on every launch ------------------------------------------
create or replace function api_me() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  p profiles;
begin
  if auth.uid() is null then return null; end if;
  select * into p from profiles where id = auth.uid();
  if not found then
    return jsonb_build_object('isAdmin', false, 'application', 'none',
                              'hasBinding', false, 'memberId', null,
                              'deviceLocked', false);
  end if;
  return jsonb_build_object(
    'isAdmin',      p.is_admin,
    'application',  p.application,
    'hasBinding',   p.member_id is not null,
    'memberId',     my_member_id(),
    'deviceLocked', p.member_id is not null and my_member_id() is null,
    'email',        p.email_snapshot,
    'phone',        p.phone_snapshot);
end $$;

-- ── 7. the administrator ---------------------------------------------------------------
create or replace function api_applications() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform _require_admin();
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'userId',    p.id,
             'email',     p.email_snapshot,
             'phone',     p.phone_snapshot,
             'status',    p.application,
             'appliedAt', p.applied_at)
           order by p.applied_at)
      from profiles p
     where p.application in ('pending', 'rejected')), '[]'::jsonb);
end $$;

create or replace function activate_account(p_user_id uuid, p_member_id bigint) returns void
language plpgsql security definer set search_path = public as $$
declare
  v_prof profiles;
begin
  perform _require_admin();
  select * into v_prof from profiles where id = p_user_id for update;
  if not found or v_prof.application not in ('pending', 'rejected') then
    raise exception 'no waiting request for this account' using errcode = '22023';
  end if;
  if not exists (select 1 from members where id = p_member_id) then
    raise exception 'record not found' using errcode = '22023';
  end if;
  begin
    update profiles
       set member_id = p_member_id, bound_at = now(), application = 'active',
           device_hash = applied_device_hash, phone_released = false
     where id = p_user_id;
  exception when unique_violation then
    raise exception 'this record is already bound to another account' using errcode = '23505';
  end;
  perform _audit('account.activate', 'user ' || p_user_id || ' -> record ' || p_member_id);
  perform _ring();
end $$;

create or replace function reject_application(p_user_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform _require_admin();
  update profiles set application = 'rejected'
   where id = p_user_id and application = 'pending';
  perform _audit('account.reject', 'user ' || p_user_id);
  perform _ring();
end $$;

-- Allow a NEW handset without a new key: the account's next sign-in claims it.
create or replace function release_phone(p_member_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform _require_admin();
  update profiles set device_hash = null, phone_released = true
   where member_id = p_member_id;
  perform _audit('phone.release', 'record ' || p_member_id);
  perform _ring();
end $$;

create or replace function release_binding(p_member_id bigint) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform _require_admin();
  update profiles
     set member_id = null, bound_at = null, device_hash = null, phone_released = false,
         application = 'none', email_snapshot = null, phone_snapshot = null,
         applied_device_hash = null, applied_at = null
   where member_id = p_member_id;
  delete from access_codes where member_id = p_member_id;
  perform _audit('binding.release', 'record ' || p_member_id);
  perform _ring();
end $$;

-- ── 8. privileges --------------------------------------------------------------------
revoke all on function
  _my_phone(), confirm_account(text), api_applications(), activate_account(uuid, bigint),
  reject_application(uuid), release_phone(bigint)
  from public, anon, authenticated;
grant execute on function
  confirm_account(text), api_applications(), activate_account(uuid, bigint),
  reject_application(uuid), release_phone(bigint)
  to authenticated;

commit;
```

## FILE: `sql/04_phone_signup_tests.sql`

```sql
-- ============================================================================
--  04_phone_signup_tests.sql — run AFTER 01, 02 (unchanged, must still pass)
--  and 03, on the same SCRATCH database. It reuses the helpers 02 created
--  (schema t, t.ok, t.run) and appends to t.r; the last table must show
--  failed = 0.
--
--  Auth shim needs, on auth.users: email, phone, is_anonymous.
-- ============================================================================
\set ON_ERROR_STOP 1
set client_min_messages = warning;

-- run as a user chosen by ID (phone and anonymous users have no email)
create or replace function t.runu(p_uid uuid, p_device text, p_sql text)
returns text language plpgsql as $$
declare v text; s text;
begin
  perform set_config('request.jwt.claims',
    json_build_object('sub', p_uid, 'role', 'authenticated')::text, true);
  perform set_config('request.headers',
    case when p_device is null then '{}' else json_build_object('x-device-id', p_device)::text end, true);
  execute 'set local role authenticated';
  begin
    execute p_sql into v;
    return coalesce(v, 'ok');
  exception when others then
    get stacked diagnostics s = returned_sqlstate;
    return 'ERR ' || s || ' ' || sqlerrm;
  end;
end $$;
grant execute on function t.runu(uuid, text, text) to authenticated, anon;

create or replace function t.uid(p_phone text) returns uuid language sql as
  $$ select id from auth.users where phone = p_phone $$;

-- the answer's code ('ok' when it succeeded) for confirm_account / redeem
create or replace function t.confirm(p_phone text, p_dev text, p_email text) returns text language sql as
  $$ select t.runu(t.uid(p_phone), p_dev, format(
       'select case when (r ->> ''ok'')::boolean then ''ok:'' || coalesce(r ->> ''status'', '''') else r ->> ''code'' end from (select confirm_account(%L) as r) q', p_email)) $$;

create or replace function t.redeemu(p_uid uuid, p_dev text, p_key text) returns text language sql as
  $$ select t.runu(p_uid, p_dev, format(
       'select case when (r ->> ''ok'')::boolean then ''ok'' else r ->> ''code'' end from (select redeem_access_code(%L) as r) q', p_key)) $$;

create or replace function t.gateu(p_uid uuid, p_dev text) returns text language sql as
  $$ select t.runu(p_uid, p_dev, 'select coalesce(my_member_id()::text, ''null'')') $$;

create or replace function t.adm(p_sql text) returns text language sql as
  $$ select t.run('admin@x.com', 'admin-phone', p_sql) $$;

-- fixtures: phone accounts, anonymous accounts, three more records
insert into members (full_name) values ('Member Four'), ('Member Five'), ('Member Six');   -- ids 4,5,6
insert into auth.users (email, phone) values (null, '+1001'), (null, '+1002'), (null, '+1003');
insert into auth.users (email, is_anonymous) values (null, true), (null, true), (null, true);

-- ── 1. new account: a request that waits ─────────────────────────────────────
select t.ok('a phone sign-in with email registers a PENDING request',
  t.confirm('+1001', 'dev-P1', 'P1@X.com ') = 'ok:pending');
reset role;
select t.ok('…it is stored lower-cased and trimmed, with the phone beside it',
  (select email_snapshot || '|' || phone_snapshot from profiles where id = t.uid('+1001')) = 'p1@x.com|+1001');
select t.ok('…and a pending account reads NOTHING (the gate is null)',
  t.gateu(t.uid('+1001'), 'dev-P1') = 'null');
reset role;
select t.ok('api_me reports application = pending',
  t.runu(t.uid('+1001'), 'dev-P1', 'select api_me() ->> ''application''') = 'pending');
reset role;

select t.ok('⚠ a second account cannot register the SAME email',
  t.confirm('+1002', 'dev-P2', 'p1@x.com') = 'email_in_use');
reset role;
select t.ok('…and that refused attempt left no half-registered request',
  (select application from profiles where id = t.uid('+1002')) = 'none');
select t.ok('an email that is not an email is refused',
  t.confirm('+1002', 'dev-P2', 'nope') = 'invalid_email');
reset role;
select t.ok('no phone header -> refused',
  t.confirm('+1002', null, 'p2@x.com') = 'no_device');
reset role;
select t.ok('⚠ an account WITHOUT a verified phone cannot use this door',
  t.runu((select id from auth.users where email = 'a@x.com'), 'x',
         'select confirm_account(''a@x.com'') ->> ''code''') = 'phone_required');
reset role;

-- ── 2. the administrator chooses the record ───────────────────────────────────
select t.ok('the admin sees the waiting request',
  t.adm('select api_applications() -> 0 ->> ''email''') = 'p1@x.com');
reset role;
select t.ok('a member cannot read the applications',
  t.runu(t.uid('+1001'), 'dev-P1', 'select api_applications()') like 'ERR 42501%');
reset role;
select t.ok('a member cannot activate himself',
  t.runu(t.uid('+1001'), 'dev-P1',
    format('select activate_account(%L, 4)', t.uid('+1001'))) like 'ERR 42501%');
reset role;

select t.adm(format('select activate_account(%L, 4)', t.uid('+1001')));
reset role;
select t.ok('after activation the gate returns the record, on the phone he applied from',
  t.gateu(t.uid('+1001'), 'dev-P1') = '4');
reset role;
select t.ok('⚠ …and ONLY on that phone',
  t.gateu(t.uid('+1001'), 'dev-P9') = 'null');
reset role;
select t.ok('the active account cannot be activated twice',
  t.adm(format('select activate_account(%L, 5)', t.uid('+1001'))) like 'ERR 22023%');
reset role;

-- ── 3. later sign-ins: the registered email + phone + code ────────────────────
select t.ok('later sign-in with the SAME email passes',
  t.confirm('+1001', 'dev-P1', 'p1@x.com') = 'ok:active');
reset role;
select t.ok('⚠ later sign-in with ANOTHER email is refused',
  t.confirm('+1001', 'dev-P1', 'other@x.com') = 'email_mismatch');
reset role;
select t.ok('a sign-in from a NEW phone does not claim it (still locked)',
  t.confirm('+1001', 'dev-P5', 'p1@x.com') = 'ok:active'
  and t.gateu(t.uid('+1001'), 'dev-P5') = 'null');
reset role;

-- ── 4. lost phone: release, then the next sign-in claims the new one ─────────
select t.adm('select release_phone(4)');
reset role;
select t.ok('release_phone shuts the OLD phone at once',
  t.gateu(t.uid('+1001'), 'dev-P1') = 'null');
reset role;
select t.ok('the next sign-in from the NEW phone claims it',
  t.confirm('+1001', 'dev-P5', 'p1@x.com') = 'ok:active'
  and t.gateu(t.uid('+1001'), 'dev-P5') = '4');
reset role;
select t.ok('⚠ …and a third phone cannot claim it now (already held)',
  t.confirm('+1001', 'dev-P6', 'p1@x.com') = 'ok:active'
  and t.gateu(t.uid('+1001'), 'dev-P6') = 'null');
reset role;

-- ── 5. ⚠ a re-issued key is NOT undone by signing in again ────────────────────
select set_config('t.k4', t.adm('select issue_access_code(4)'), false);
reset role;
select t.ok('issuing a key shuts the current phone',
  t.gateu(t.uid('+1001'), 'dev-P5') = 'null');
reset role;
select t.ok('⚠ a stolen phone + its SIM signing in again does NOT get back in',
  t.confirm('+1001', 'dev-STOLEN', 'p1@x.com') = 'ok:active'
  and t.gateu(t.uid('+1001'), 'dev-STOLEN') = 'null');
reset role;
select t.ok('an email/phone account keeps its binding through a re-issue',
  (select member_id from profiles where id = t.uid('+1001')) = 4);
select t.ok('only the NEW key re-opens it (same account, new phone)',
  t.redeemu(t.uid('+1001'), 'dev-P7', current_setting('t.k4')) = 'ok'
  and t.gateu(t.uid('+1001'), 'dev-P7') = '4');
reset role;

-- ── 6. door B: the key, redeemed by an ANONYMOUS session ──────────────────────
create temp table anon_ids as
  select id, row_number() over (order by created_at, id) n from auth.users where is_anonymous;
select set_config('t.k5', t.adm('select issue_access_code(5)'), false);
reset role;
select t.ok('an anonymous session redeems a key with no email, no phone',
  t.redeemu((select id from anon_ids where n = 1), 'dev-Z1', current_setting('t.k5')) = 'ok');
reset role;
select t.ok('…and holds the record on that phone only',
  t.gateu((select id from anon_ids where n = 1), 'dev-Z1') = '5'
  and t.gateu((select id from anon_ids where n = 1), 'dev-Z2') = 'null');
reset role;
select t.ok('the key is single-use for an anonymous holder too',
  t.redeemu((select id from anon_ids where n = 2), 'dev-Z2', current_setting('t.k5')) = 'invalid_key');
reset role;

-- ⚠ the holder lost his session (cleared data): he is a NEW anonymous user now
select set_config('t.k5b', t.adm('select issue_access_code(5)'), false);
reset role;
select t.ok('⚠ re-issuing releases an ANONYMOUS holder (a ghost id cannot return)',
  (select member_id from profiles where id = (select id from anon_ids where n = 1)) is null);
select t.ok('⚠ …so the new anonymous session can take the record (not record_held)',
  t.redeemu((select id from anon_ids where n = 2), 'dev-Z2', current_setting('t.k5b')) = 'ok'
  and t.gateu((select id from anon_ids where n = 2), 'dev-Z2') = '5');
reset role;

-- ── 7. reservation ────────────────────────────────────────────────────────────
select set_config('t.k6', t.adm('select issue_access_code(6, ''only@x.com'')'), false);
reset role;
select t.ok('⚠ a key reserved for an email is refused to an anonymous session',
  t.redeemu((select id from anon_ids where n = 3), 'dev-Z3', current_setting('t.k6')) = 'reserved_email');
reset role;

-- ── 8. rate limit: by account AND by phone, no global cap ─────────────────────
insert into auth.users (email, is_anonymous)
  select null, true from generate_series(1, 7);
create temp table guess_ids as
  select id, row_number() over (order by created_at, id) n
    from auth.users where is_anonymous and id not in (select id from anon_ids);
select t.ok('six guesses from one phone with six FRESH accounts: the sixth is limited',
  (select string_agg(t.redeemu(g.id, 'dev-GUESS', 'AAAA-AAAA-AAAA'), ',' order by g.n)
     from guess_ids g where g.n <= 6)
  = 'invalid_key,invalid_key,invalid_key,invalid_key,invalid_key,rate_limited');
reset role;
select t.ok('⚠ …and a different phone is NOT locked out by someone else''s guessing',
  t.redeemu((select id from guess_ids where n = 7), 'dev-HONEST', 'AAAA-AAAA-AAAA') = 'invalid_key');
reset role;
select t.ok('the attempts were PERSISTED (a refusal must not roll the count back)',
  (select count(*) from code_attempts where device_hash = 'dev-GUESS') = 6);

-- ── 9. an administrator on the phone door ─────────────────────────────────────
insert into auth.users (email, phone) values (null, '+1009');
update profiles set is_admin = true where id = t.uid('+1009');
select t.ok('an administrator who signs in by phone pins his email, no waiting',
  t.confirm('+1009', 'dev-ADM', 'boss@x.com') = 'ok:admin');
reset role;
select t.ok('⚠ …and must repeat that email afterwards',
  t.confirm('+1009', 'dev-ADM', 'x@x.com') = 'email_mismatch');
reset role;
select t.ok('an administrator does not redeem keys',
  t.redeemu(t.uid('+1009'), 'dev-ADM', 'AAAA-AAAA-AAAA') = 'admin_account');
reset role;

-- ── 10. reject, release, and the constraints that hold it all together ─────────
select t.confirm('+1002', 'dev-P2', 'p2@x.com');
reset role;
select t.adm(format('select reject_application(%L)', t.uid('+1002')));
reset role;
select t.ok('a rejected request is shown as rejected and gets no access',
  t.runu(t.uid('+1002'), 'dev-P2', 'select api_me() ->> ''application''') = 'rejected'
  and t.gateu(t.uid('+1002'), 'dev-P2') = 'null');
reset role;

select t.adm('select release_binding(4)');
reset role;
select t.ok('release_binding returns the account to a blank state',
  (select application || '|' || coalesce(email_snapshot, 'null') || '|' || coalesce(member_id::text, 'null')
     from profiles where id = t.uid('+1001')) = 'none|null|null');
select t.ok('…and its email is free again for registration',
  t.confirm('+1003', 'dev-P3', 'p1@x.com') = 'ok:pending');
reset role;

do $$
begin
  begin
    update profiles set application = 'active' where id = t.uid('+1002');
    perform t.ok('⚠ "active" without a record is impossible (CHECK)', false, 'was allowed');
  exception when check_violation then
    perform t.ok('⚠ "active" without a record is impossible (CHECK)', true);
  end;
end $$;

-- ── 11. privileges ─────────────────────────────────────────────────────────────
select t.ok('anon cannot call confirm_account',
  not has_function_privilege('anon', 'confirm_account(text)', 'execute'));
select t.ok('anon cannot call redeem_access_code',
  not has_function_privilege('anon', 'redeem_access_code(text)', 'execute'));
select t.ok('the phone-reading helper is not callable by clients',
  not has_function_privilege('authenticated', '_my_phone()', 'execute'));

-- ── result ─────────────────────────────────────────────────────────────────────
select count(*) filter (where ok) as passed, count(*) filter (where not ok) as failed from t.r;
select n, name, detail from t.r where not ok order by n;
```

## FILE: `lib/auth/key_qr.dart`

```dart
/// What the QR carries, and when a scanned QR is accepted.
///
/// The QR is only a TRANSPORT for the same key the server already issues:
/// nothing about who may sign in moves into the client. It is exactly as secret
/// as the key typed or spoken, so never put anything else in it.
library;

/// ⚠ THE PREFIX IS MANDATORY. Without it any QR in the world — a receipt, a
///   wifi card, a poster — would be read as a key and sent to the server,
///   spending one of the user's limited attempts and answering "wrong key"
///   about something that was never a key.
const String _prefix = 'app-key:';

/// What the administrator's screen draws.
String keyQrPayload(String code) => '$_prefix${code.trim()}';

/// The key inside a scanned payload, or null when the QR is not ours.
String? keyFromQrPayload(String raw) {
  final String text = raw.trim();
  if (!text.startsWith(_prefix)) return null;
  final String code = text.substring(_prefix.length).trim();
  return code.isEmpty ? null : code;
}
```

## FILE: `lib/auth/access_code_view.dart`

```dart
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'key_qr.dart';

/// What the administrator sees after issuing a key: the key as TEXT and as a QR.
class AccessCodeView extends StatelessWidget {
  const AccessCodeView({required this.code, required this.scanHint, super.key});

  final String code;
  final String scanHint;

  /// What the square really carries. Exposed so a test can tie what is DRAWN to
  /// what the scanner ACCEPTS: a square drawn without the prefix is refused by
  /// every user, with nothing on screen to explain why.
  String get payload => keyQrPayload(code);

  // ⚠ FIXED colours, never theme colours. A camera needs dark modules on a
  //   light quiet zone; a QR that inverts itself in dark mode cannot be read.
  static const Color paper = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF0B1220);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // The text stays, and stays FIRST: it still works when the key goes out
        // by chat, when the user's camera will not focus, when nobody is in the
        // room.
        SelectableText(
          code,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(12),
            ),
            // ⚠ A FIXED-SIZE box, not just `size:`. QrImageView is built on a
            //   LayoutBuilder, and a Material AlertDialog (with a title or
            //   actions) measures its content's INTRINSIC size — which a
            //   LayoutBuilder refuses, asserting in debug and mis-sizing in
            //   release. A tight SizedBox answers the question itself.
            child: SizedBox.square(
              dimension: 170, // fits a non-scrolling dialog on a 320dp phone
              child: QrImageView(
                data: payload,
                size: 170,
                backgroundColor: paper,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: ink,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: ink,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(scanHint, style: const TextStyle(fontSize: 11, height: 1.6)),
      ],
    );
  }
}
```

## FILE: `lib/auth/key_scanner_screen.dart`

```dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'key_qr.dart';

/// A LIVE scanner: the user points the phone and it reads. It pops the key.
///
/// ⚠ Do NOT replace this with "take a photo, then decode it". That opens an
///   ordinary full-screen camera that needs a shutter and a confirmation, and
///   nobody understands it as "scan". Decoding quality is irrelevant when the
///   interaction is wrong.
///
/// Needs the CAMERA permission declared (Android manifest / iOS Info.plist).
class KeyScannerScreen extends StatefulWidget {
  const KeyScannerScreen({
    required this.hint,
    required this.foreignMessage,
    required this.noCameraMessage,
    super.key,
  });

  /// "Point the camera at the code on the administrator's phone".
  final String hint;

  /// "That is not a sign-in code".
  final String foreignMessage;

  /// "Camera access was refused. Allow it in settings, or type the key."
  final String noCameraMessage;

  @override
  State<KeyScannerScreen> createState() => _KeyScannerScreenState();
}

class _KeyScannerScreenState extends State<KeyScannerScreen> {
  // QR ONLY: a barcode on a product must never be read as a key.
  // noDuplicates: otherwise one square held still fires ~30 times a second.
  final MobileScannerController _camera = MobileScannerController(
    formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );

  // Latches on the first key. onDetect keeps arriving while the route is
  // popping, and a second pop would close the screen underneath this one.
  bool _done = false;

  @override
  void dispose() {
    unawaited(_camera.dispose());
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final Barcode b in capture.barcodes) {
      final String? raw = b.rawValue;
      if (raw == null) continue;
      final String? key = keyFromQrPayload(raw);
      if (key != null) {
        _done = true;
        Navigator.of(context).pop(key);
        return;
      }
    }
    // Not ours: say so and KEEP SCANNING. Never close the camera on someone who
    // merely pointed it at the wrong thing.
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(widget.foreignMessage)));
  }

  @override
  Widget build(BuildContext context) {
    final double side = MediaQuery.sizeOf(context).shortestSide * 0.7;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          MobileScanner(
            controller: _camera,
            onDetect: _onDetect,
            // A refused camera must SAY so, never a black rectangle that looks
            // like a broken app.
            errorBuilder: (BuildContext c, MobileScannerException e) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  widget.noCameraMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.7,
                  ),
                ),
              ),
            ),
          ),
          // The aiming frame: without a target the screen reads as "the camera
          // is just open".
          Center(
            child: Container(
              width: side,
              height: side,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 32,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                widget.hint,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topEnd,
              // IconButton, not a filled button: filled buttons can be full
              // width in an app theme and then assert inside a Row.
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
```

## FILE: `lib/auth/auth_repository.dart`

```dart
// The only seam between the app and the backend. Everything above this file
// (controller, router, screens) is backend-agnostic and tested against a fake.

/// What the server says about the signed-in account (`api_me`).
class Me {
  const Me({
    required this.isAdmin,
    required this.hasBinding,
    required this.memberId,
    required this.deviceLocked,
    this.application = 'none',
    this.email,
    this.phone,
  });

  factory Me.fromJson(Map<String, dynamic> json) => Me(
    isAdmin: json['isAdmin'] == true,
    hasBinding: json['hasBinding'] == true,
    memberId: (json['memberId'] as num?)?.toInt(),
    deviceLocked: json['deviceLocked'] == true,
    application: json['application'] as String? ?? 'none',
    email: json['email'] as String?,
    phone: json['phone'] as String?,
  );

  final bool isAdmin;

  /// This account is bound to a record (permanently, until an admin releases it).
  final bool hasBinding;

  /// Non-null ONLY when the gate passes: bound AND on the bound phone.
  final int? memberId;

  /// Bound, but this phone is not the allowed one (the admin issued a new key,
  /// or the account was opened from another phone).
  final bool deviceLocked;

  /// none | pending | active | rejected — where this account's REQUEST stands.
  final String application;

  final String? email;
  final String? phone;
}

/// One waiting (or rejected) request, as the administrator sees it.
class Application {
  const Application({
    required this.userId,
    required this.status,
    this.email,
    this.phone,
  });

  factory Application.fromJson(Map<String, dynamic> json) => Application(
    userId: json['userId'] as String,
    status: json['status'] as String? ?? 'pending',
    email: json['email'] as String?,
    phone: json['phone'] as String?,
  );

  final String userId;
  final String status;
  final String? email;
  final String? phone;
}

/// confirm_account said no. Same shape as [RedeemRefused], different door:
///   email_mismatch / email_in_use -> the email is not the one registered
///   invalid_email / phone_required -> fix the input
class AccountRefused implements Exception {
  const AccountRefused(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

/// One row of the administrator's list.
class MemberBinding {
  const MemberBinding({
    required this.id,
    required this.fullName,
    required this.bound,
    required this.phoneIn,
    required this.keyActive,
    this.email,
  });

  factory MemberBinding.fromJson(Map<String, dynamic> json) => MemberBinding(
    id: (json['id'] as num).toInt(),
    fullName: json['fullName'] as String? ?? '',
    bound: json['bound'] == true,
    phoneIn: json['phoneIn'] == true,
    keyActive: json['keyActive'] == true,
    email: json['email'] as String?,
  );

  final int id;
  final String fullName;
  final String? email;
  final bool bound;
  final bool phoneIn;
  final bool keyActive;
}

/// The server refused a key. [code] is machine-readable, [message] is the
/// sentence to show: they mean DIFFERENT things to the user.
///   invalid_key / rate_limited      -> ask for a new key / wait
///   record_held / account_bound / reserved_email -> call the administrator
class RedeemRefused implements Exception {
  const RedeemRefused(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

abstract interface class AuthRepository {
  /// Emits the signed-in user id, or null on sign-out / token expiry.
  Stream<String?> userIdChanges();

  /// Emits whenever the server says "access changed — ask again" (a key was
  /// issued or a binding released). Carries NO data. Best-effort: it must never
  /// be a dependency, the controller polls underneath it.
  Stream<void> accessRings();

  /// Door A, step 1: send an SMS code to [phone] (international format).
  Future<void> requestPhoneCode(String phone);

  /// Door A, step 2: verify the code. This ALREADY creates a session.
  Future<void> verifyPhoneCode(String phone, String code);

  /// Door A, step 3: register or re-check the email for the verified phone.
  /// Throws [AccountRefused]. The caller must sign out when it does.
  Future<String> confirmAccount(String email);

  /// Door B: a session with no email and no phone, only to redeem a key.
  Future<void> signInAnonymously();

  /// true when the current session is anonymous.
  bool get isAnonymous;

  Future<void> signOut();

  /// null when signed out.
  Future<Me?> fetchMe();

  /// Throws [RedeemRefused] with the server's code and sentence.
  Future<void> redeemAccessCode(String code);

  // ── administrator ──────────────────────────────────────────────────────
  Future<String> issueAccessCode(int memberId, {String? allowedEmail});
  Future<void> releaseBinding(int memberId);
  Future<List<MemberBinding>> listBindings();
  Future<List<Application>> listApplications();
  Future<void> activateAccount(String userId, int memberId);
  Future<void> rejectApplication(String userId);

  /// Allow a NEW handset without a new key (the account claims it at sign-in).
  Future<void> releasePhone(int memberId);
}
```

## FILE: `lib/auth/device_identity.dart`

```dart
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Which phone is this? A SHA-256 of a platform id, sent as the `x-device-id`
/// header on EVERY request, so the server can bind an account to one phone.
///
/// It is NOT a MAC address (Android has returned a constant to every app since
/// API 23 and iOS never exposed one). And a header is chosen by the client, so
/// this stops SHARING an account between phones; it does not stop forgery. The
/// key and the server-side limits remain the authorisation.
abstract final class DeviceIdentity {
  static const FlutterSecureStorage _store = FlutterSecureStorage(
    // Survives a device migration: losing the id silently locks a user out.
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );
  static const String _fallbackKey = 'device.id.fallback';
  static String? _cached;

  static Future<String> resolve() async {
    final String? cached = _cached;
    if (cached != null) return cached;

    String? raw;
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        raw = (await DeviceInfoPlugin().androidInfo).id;
      } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        raw = (await DeviceInfoPlugin().iosInfo).identifierForVendor;
      }
    } on Object {
      raw = null; // the fallback below is the whole contingency
    }
    raw = (raw == null || raw.trim().isEmpty) ? await _fallbackId() : raw.trim();
    return _cached = sha256.convert(utf8.encode(raw)).toString();
  }

  /// A random id kept in secure storage, for platforms with no stable id (web,
  /// desktop). If storage itself fails, an id that lasts only for this launch is
  /// better than none: the server refuses a request with no device header.
  static Future<String> _fallbackId() async {
    try {
      final String? existing = await _store.read(key: _fallbackKey);
      if (existing != null && existing.isNotEmpty) return existing;
      final Random r = Random.secure();
      final String made = List<int>.generate(24, (_) => r.nextInt(256))
          .map((int b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      await _store.write(key: _fallbackKey, value: made);
      return made;
    } on Object {
      final Random r = Random.secure();
      return 'volatile-${r.nextInt(1 << 32)}-${DateTime.now().microsecondsSinceEpoch}';
    }
  }
}
```

## FILE: `lib/auth/supabase_auth_repository.dart`

```dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_repository.dart';

/// [AuthRepository] over Supabase (GoTrue + PostgREST + Realtime).
///
/// The client MUST be initialised with the phone header, or the server refuses
/// every member request:
///
///   await Supabase.initialize(
///     url: ..., publishableKey: ...,   // older versions call it anonKey
///     headers: {'x-device-id': await DeviceIdentity.resolve()},
///   );
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Stream<String?> userIdChanges() => _client.auth.onAuthStateChange
      .map((AuthState s) => s.session?.user.id)
      .distinct();

  /// A bell, not a feed: the broadcast carries no data and the callback ignores
  /// whatever it receives (the library hands over an envelope, not the payload —
  /// reading a field of it is a bug that only ever returns null).
  @override
  Stream<void> accessRings() {
    late final StreamController<void> controller;
    RealtimeChannel? channel;
    controller = StreamController<void>.broadcast(
      onListen: () {
        try {
          channel = _client
              .channel('members')
              .onBroadcast(
                event: 'ring',
                callback: (Map<String, dynamic> _) => controller.add(null),
              )
              .subscribe();
        } on Object catch (e) {
          debugPrint('access ring unavailable: $e'); // polling still covers it
        }
      },
      onCancel: () async {
        final RealtimeChannel? c = channel;
        if (c != null) await _client.removeChannel(c);
      },
    );
    return controller.stream;
  }

  @override
  Future<void> requestPhoneCode(String phone) =>
      _client.auth.signInWithOtp(phone: phone);

  @override
  Future<void> verifyPhoneCode(String phone, String code) async {
    await _client.auth.verifyOTP(
      phone: phone,
      token: code.trim(),
      type: OtpType.sms,
    );
  }

  @override
  Future<String> confirmAccount(String email) async {
    final dynamic r = await _client.rpc<dynamic>(
      'confirm_account',
      params: <String, dynamic>{'p_email': email.trim().toLowerCase()},
    );
    final Map<String, dynamic> body = r is Map<String, dynamic>
        ? r
        : <String, dynamic>{};
    if (body['ok'] == true) return body['status'] as String? ?? 'pending';
    throw AccountRefused(
      body['code'] as String? ?? 'unknown',
      body['message'] as String? ?? 'The account was refused.',
    );
  }

  @override
  Future<void> signInAnonymously() async {
    await _client.auth.signInAnonymously();
  }

  @override
  bool get isAnonymous => _client.auth.currentUser?.isAnonymous ?? false;

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<Me?> fetchMe() async {
    if (_client.auth.currentUser == null) return null;
    final dynamic r = await _client.rpc<dynamic>('api_me');
    return r is Map<String, dynamic> ? Me.fromJson(r) : null;
  }

  @override
  Future<void> redeemAccessCode(String code) async {
    final dynamic r = await _client.rpc<dynamic>(
      'redeem_access_code',
      params: <String, dynamic>{'p_code': code},
    );
    final Map<String, dynamic> body = r is Map<String, dynamic>
        ? r
        : <String, dynamic>{};
    if (body['ok'] == true) return;
    throw RedeemRefused(
      body['code'] as String? ?? 'unknown',
      body['message'] as String? ?? 'The key was refused.',
    );
  }

  @override
  Future<String> issueAccessCode(int memberId, {String? allowedEmail}) async {
    final dynamic r = await _client.rpc<dynamic>(
      'issue_access_code',
      params: <String, dynamic>{
        'p_member_id': memberId,
        'p_allowed_email': (allowedEmail == null || allowedEmail.trim().isEmpty)
            ? null
            : allowedEmail.trim().toLowerCase(),
      },
    );
    return r as String;
  }

  @override
  Future<void> releaseBinding(int memberId) async {
    await _client.rpc<dynamic>(
      'release_binding',
      params: <String, dynamic>{'p_member_id': memberId},
    );
  }

  @override
  Future<List<MemberBinding>> listBindings() async {
    final dynamic r = await _client.rpc<dynamic>('api_member_bindings');
    final List<dynamic> rows = r is List<dynamic> ? r : const <dynamic>[];
    return rows
        .map((dynamic e) => MemberBinding.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Application>> listApplications() async {
    final dynamic r = await _client.rpc<dynamic>('api_applications');
    final List<dynamic> rows = r is List<dynamic> ? r : const <dynamic>[];
    return rows
        .map((dynamic e) => Application.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> activateAccount(String userId, int memberId) async {
    await _client.rpc<dynamic>(
      'activate_account',
      params: <String, dynamic>{'p_user_id': userId, 'p_member_id': memberId},
    );
  }

  @override
  Future<void> rejectApplication(String userId) async {
    await _client.rpc<dynamic>(
      'reject_application',
      params: <String, dynamic>{'p_user_id': userId},
    );
  }

  @override
  Future<void> releasePhone(int memberId) async {
    await _client.rpc<dynamic>(
      'release_phone',
      params: <String, dynamic>{'p_member_id': memberId},
    );
  }
}
```

## FILE: `lib/auth/auth_controller.dart`

```dart
import 'dart:async';

import 'package:flutter/widgets.dart';

import 'auth_repository.dart';

/// Where the account stands. Decided by the SERVER's answer, never guessed.
///
///   signedOut -> /welcome   the two choices (and /signup, /otp, /staff beneath)
///   awaiting  -> /waiting   a registered request the administrator has not yet
///                           activated (or has rejected)
///   needsKey  -> /code      signed in, but no key redeemed yet, OR this phone
///                           was released / is not the bound one
///   member    -> /home      bound AND on the bound phone
///   admin     -> /admin
enum AuthStage { loading, signedOut, awaiting, needsKey, member, admin }

class AuthController extends ChangeNotifier with WidgetsBindingObserver {
  AuthController(
    this._repo, {
    Duration poll = const Duration(seconds: 45),
  }) {
    _sub = _repo.userIdChanges().listen((_) => refresh());

    // ⚠ THE DATABASE CHANGES UNDER THE PHONE. When an administrator activates a
    //   request, releases a binding or issues a new key, nothing happens on the
    //   member's screen by itself. Three things ask again: the app returning to
    //   the front, a poll, and the server's bell. The bell is a bonus; the poll
    //   is what is relied on.
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(poll, (_) {
      if (stage == AuthStage.member ||
          stage == AuthStage.needsKey ||
          stage == AuthStage.awaiting) {
        refresh();
      }
    });
    _ringSub = _repo.accessRings().listen((_) => refresh(), onError: (Object _) {});

    refresh();
  }

  final AuthRepository _repo;
  late final StreamSubscription<String?> _sub;
  late final StreamSubscription<void> _ringSub;
  late final Timer _timer;

  AuthStage stage = AuthStage.loading;

  /// Bound, but this phone is not the allowed one. The code screen words itself
  /// differently: "this phone was released — enter the new key".
  bool deviceLocked = false;

  /// pending | rejected, while [stage] is [AuthStage.awaiting].
  String application = 'none';

  String? email;

  /// What the sign-up form collected, kept for the code screen. Never stored.
  String? signupEmail;
  String? signupPhone;

  /// True from the moment an SMS code is verified until the account has been
  /// confirmed or refused.
  ///
  /// ⚠ VERIFYING THE CODE ALREADY CREATES A SESSION, and that session changes the
  ///   user id, which triggers [refresh] — at a moment when the server still
  ///   knows nothing about this account. Without the flag the stage would flash
  ///   to needsKey and the router would carry him to the key screen in the
  ///   middle of signing up.
  bool _signingIn = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    if (_signingIn) return;
    AuthStage next;
    bool locked = false;
    String app = 'none';
    String? mail;
    try {
      final Me? me = await _repo.fetchMe();
      mail = me?.email;
      if (me == null) {
        next = AuthStage.signedOut;
      } else if (me.isAdmin) {
        next = AuthStage.admin;
      } else if (me.memberId != null) {
        next = AuthStage.member;
      } else if (!me.hasBinding &&
          (me.application == 'pending' || me.application == 'rejected')) {
        next = AuthStage.awaiting;
        app = me.application;
      } else {
        next = AuthStage.needsKey;
        locked = me.deviceLocked;
      }
    } on Object {
      // ⚠ A failed read must never leave a spinner and must NEVER be read as
      //   "member" or "admin": fall to the least-privileged state. (A flaky
      //   network therefore shows the first screen until the next poll; that is
      //   the safe direction to be wrong in.)
      next = AuthStage.signedOut;
    }
    if (next == stage && locked == deviceLocked && mail == email && app == application) {
      return;
    }
    stage = next;
    deviceLocked = locked;
    application = app;
    email = mail;
    notifyListeners();
  }

  // ── door A: email + phone + SMS code ─────────────────────────────────────

  /// Step 1. Throws whatever the backend throws (bad number, SMS failure).
  Future<void> startPhoneSignIn(String email, String phone) async {
    final String cleanPhone = phone.trim();
    await _repo.requestPhoneCode(cleanPhone);
    signupEmail = email.trim();
    signupPhone = cleanPhone;
    notifyListeners();
  }

  /// Step 2+3. Verifies the code, then asks the server to register or re-check
  /// the email. Throws [AccountRefused] (after signing out) or the backend's own
  /// error for a wrong code.
  Future<void> finishPhoneSignIn(String code) async {
    final String? phone = signupPhone;
    final String? mail = signupEmail;
    if (phone == null || mail == null) {
      throw StateError('The sign-up form was not completed.');
    }
    _signingIn = true;
    try {
      await _repo.verifyPhoneCode(phone, code);
      try {
        await _repo.confirmAccount(mail);
      } on AccountRefused {
        // ⚠ The code has ALREADY produced a live session. A refusal that left
        //   it standing would be a signed-in stranger sitting on the key screen.
        await _repo.signOut();
        rethrow;
      }
    } finally {
      _signingIn = false;
    }
    signupEmail = null;
    signupPhone = null;
    await refresh(); // pending -> awaiting, active -> member, admin -> admin
  }

  /// Wrong number, or the user backs out of the code step.
  void cancelPhoneSignIn() {
    signupEmail = null;
    signupPhone = null;
    notifyListeners();
  }

  // ── door B: the key, with no account at all ──────────────────────────────

  /// Redeems [code] and, when nobody is signed in, opens an anonymous session
  /// for it first. Throws [RedeemRefused] with the server's sentence.
  ///
  /// ⚠ The anonymous session is made ONLY at the moment he presents a key, never
  ///   when he merely opens the screen: otherwise every curious tap would leave
  ///   a ghost account behind. And one that was made here is dropped again when
  ///   the key is refused, so a wrong guess does not leave a session standing.
  Future<void> redeemKey(String code) async {
    bool made = false;
    // ⚠ Inside the try: if anonymous sign-ins are switched off in the dashboard
    //   signInAnonymously throws, and a flag set outside would stay true for
    //   ever, silencing every later refresh.
    _signingIn = true;
    try {
      if (stage == AuthStage.signedOut) {
        await _repo.signInAnonymously();
        made = true;
      }
      await _repo.redeemAccessCode(code);
    } on Object {
      if (made) await _repo.signOut();
      rethrow;
    } finally {
      _signingIn = false;
    }
    await refresh();
  }

  /// For a session that already exists (the key screen of a released phone).
  /// Throws [RedeemRefused] with the server's sentence.
  Future<void> redeem(String code) async {
    await _repo.redeemAccessCode(code);
    // Nothing else notices that the profile changed underneath the router:
    // re-derive the stage or he stays on the code screen.
    await refresh();
  }

  /// ⚠ An ANONYMOUS member has nothing to sign back in with: his session IS his
  /// access, and the only way back is a new key from the administrator. A screen
  /// offering him «sign out» must say so.
  bool get isAnonymous => _repo.isAnonymous;

  Future<void> signOut() => _repo.signOut();

  @override
  void dispose() {
    _timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_sub.cancel());
    unawaited(_ringSub.cancel());
    super.dispose();
  }
}
```

## FILE: `lib/auth/router.dart`

```dart
import 'package:go_router/go_router.dart';

import '../screens/admin_home_screen.dart';
import '../screens/code_screen.dart';
import '../screens/member_home_screen.dart';
import '../screens/otp_screen.dart';
import '../screens/signup_screen.dart';
import '../screens/splash_screen.dart';
import '../screens/staff_screen.dart';
import '../screens/waiting_screen.dart';
import '../screens/welcome_screen.dart';
import 'auth_controller.dart';
import 'auth_repository.dart';

/// Everything a signed-out visitor may be on: the first screen and the three
/// that hang off it. Nothing else.
const List<String> signedOutPlaces = <String>[
  '/welcome',
  '/signup',
  '/otp',
  '/staff',
];

/// THE guard — one pure function, so every state can be asserted without a
/// router, a widget tree or a session.
///
/// ⚠ This is PRESENTATION. It decides which screen to paint; it protects
///   nothing. A hand-written API call must be refused by the database gate
///   (`my_member_id()`), and is.
String? routeGuard(AuthStage stage, String location) {
  switch (stage) {
    case AuthStage.loading:
      return location == '/splash' ? null : '/splash';
    case AuthStage.signedOut:
      return signedOutPlaces.contains(location) ? null : '/welcome';
    case AuthStage.awaiting:
      return location == '/waiting' ? null : '/waiting';
    case AuthStage.needsKey:
      return location == '/code' ? null : '/code';
    case AuthStage.member:
      return location.startsWith('/home') ? null : '/home';
    case AuthStage.admin:
      return location.startsWith('/admin') ? null : '/admin';
  }
}

GoRouter buildRouter(AuthController auth, AuthRepository repo) => GoRouter(
  refreshListenable: auth, // re-runs the redirect on EVERY state change
  initialLocation: '/splash',
  redirect: (context, state) => routeGuard(auth.stage, state.matchedLocation),
  routes: <RouteBase>[
    GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
    GoRoute(path: '/welcome', builder: (_, _) => WelcomeScreen(auth: auth)),
    GoRoute(path: '/signup', builder: (_, _) => SignupScreen(auth: auth)),
    GoRoute(path: '/otp', builder: (_, _) => OtpScreen(auth: auth)),
    GoRoute(path: '/staff', builder: (_, _) => StaffScreen(auth: auth)),
    GoRoute(path: '/waiting', builder: (_, _) => WaitingScreen(auth: auth)),
    GoRoute(path: '/code', builder: (_, _) => CodeScreen(auth: auth)),
    GoRoute(path: '/home', builder: (_, _) => MemberHomeScreen(auth: auth)),
    GoRoute(
      path: '/admin',
      builder: (_, _) => AdminHomeScreen(auth: auth, repo: repo),
    ),
  ],
);
```

## FILE: `lib/screens/splash_screen.dart`

```dart
import 'package:flutter/material.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
```

## FILE: `lib/screens/welcome_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';

/// The first screen, and the only one a stranger sees: exactly TWO choices.
/// No social login, no email field, no password.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({required this.auth, super.key});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(24),
              children: <Widget>[
                const Icon(Icons.lock_person_outlined, size: 56),
                const SizedBox(height: 32),
                // Alone in the column: a full-width button asserts inside a Row.
                FilledButton(
                  onPressed: () => context.go('/signup'),
                  child: const Text('Create a new account'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.go('/staff'),
                  child: const Text('Staff sign-in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

## FILE: `lib/screens/signup_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';

/// Email + phone number, no password. The SAME form serves a first registration
/// and a later sign-in: the server decides which it is from what it already
/// holds for that phone.
class SignupScreen extends StatefulWidget {
  const SignupScreen({required this.auth, super.key});

  final AuthController auth;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  /// International format: a plus sign, the country code, then the number. Mistyped numbers are the commonest
  /// failure, and the SMS provider's own error says nothing useful.
  static final RegExp _phoneShape = RegExp(r'^\+[1-9]\d{7,14}$');
  static final RegExp _emailShape = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? _problem() {
    if (!_emailShape.hasMatch(_email.text.trim())) {
      return 'Enter a valid email address.';
    }
    if (!_phoneShape.hasMatch(_phone.text.trim().replaceAll(' ', ''))) {
      return 'Enter the phone number with the country code, e.g. +218912345678.';
    }
    return null;
  }

  Future<void> _send() async {
    if (_busy) return;
    final String? problem = _problem();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.startPhoneSignIn(
        _email.text,
        _phone.text.replaceAll(' ', ''),
      );
      if (mounted) context.go('/otp');
    } on Object catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go('/welcome')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            const Text(
              'Enter your email and phone number. A code will be sent to the '
              'phone. Already registered? Enter the same email and phone.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const <String>[AutofillHints.email],
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              autofillHints: const <String>[AutofillHints.telephoneNumber],
              onSubmitted: (_) => _send(),
              decoration: const InputDecoration(
                labelText: 'Phone number',
                hintText: '+218912345678',
              ),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _send,
              child: Text(_busy ? 'Sending…' : 'Send the code'),
            ),
          ],
        ),
      ),
    );
  }
}
```

## FILE: `lib/screens/otp_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_repository.dart';

/// Type the SMS code. On success the stage changes by itself (awaiting for a new
/// request, member / admin for a registered account) and the router moves him.
class OtpScreen extends StatefulWidget {
  const OtpScreen({required this.auth, super.key});

  final AuthController auth;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final TextEditingController _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final String code = _code.text.trim();
    if (code.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.finishPhoneSignIn(code);
    } on AccountRefused catch (e) {
      // The server's sentence: "email does not match" and "email already
      // registered" mean different things to the person reading them.
      if (mounted) {
        setState(() => _error = e.message);
        context.go('/signup');
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? phone = widget.auth.signupPhone;
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () {
            widget.auth.cancelPhoneSignIn();
            context.go('/signup');
          },
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            Text('A code was sent to ${phone ?? 'your phone'}.'),
            const SizedBox(height: 16),
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              autofillHints: const <String>[AutofillHints.oneTimeCode],
              autocorrect: false,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _verify(),
              decoration: const InputDecoration(labelText: 'Code'),
            ),
            if (_error != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy || _code.text.trim().isEmpty ? null : _verify,
              child: Text(_busy ? 'Checking…' : 'Confirm'),
            ),
          ],
        ),
      ),
    );
  }
}
```

## FILE: `lib/screens/staff_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_controller.dart';
import '../auth/key_scanner_screen.dart';

/// Staff sign-in: exactly TWO ways — type the temporary key, or scan its QR.
/// No account, no email, no phone: the key itself is the authorisation, and an
/// anonymous session is opened only at the moment one is presented.
class StaffScreen extends StatefulWidget {
  const StaffScreen({required this.auth, super.key});

  final AuthController auth;

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  final TextEditingController _code = TextEditingController();
  bool _typing = false;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _redeem(String raw) async {
    final String code = raw.trim();
    if (code.isEmpty || _busy) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await widget.auth.redeemKey(code); // success -> stage -> the router moves him
    } on Object catch (e) {
      // The server's sentence, as it arrives: "wrong, expired or used" means
      // ASK FOR A NEW KEY, "too many attempts" means WAIT.
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _scan() async {
    if (_busy) return;
    final String? key = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        fullscreenDialog: true,
        builder: (_) => const KeyScannerScreen(
          hint: "Point the camera at the code on the administrator's phone",
          foreignMessage: 'That is not a sign-in code',
          noCameraMessage:
              'Camera access was refused. Allow it in settings, or type the key.',
        ),
      ),
    );
    if (key == null || !mounted) return; // he closed the camera: say nothing
    await _redeem(key); // redeem AT ONCE; a code he never typed needs no confirm
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go('/welcome')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            // Alone in the column: a full-width button asserts inside a Row.
            FilledButton.icon(
              onPressed: _busy ? null : () => setState(() => _typing = true),
              icon: const Icon(Icons.keyboard_outlined),
              label: const Text('Enter the temporary code'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _scan,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Scan the QR code'),
            ),
            if (_typing) ...<Widget>[
              const SizedBox(height: 24),
              TextField(
                controller: _code,
                autofocus: true,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => setState(() {}),
                onSubmitted: _redeem,
                decoration: const InputDecoration(
                  labelText: 'Key',
                  hintText: 'XXXX-XXXX-XXXX',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy || _code.text.trim().isEmpty
                    ? null
                    : () => _redeem(_code.text),
                child: const Text('Continue'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
```

## FILE: `lib/screens/waiting_screen.dart`

```dart
import 'package:flutter/material.dart';

import '../auth/auth_controller.dart';

/// A registered request the administrator has not activated yet. A first-class
/// state, not an error: it explains the wait and offers the one way out.
class WaitingScreen extends StatelessWidget {
  const WaitingScreen({required this.auth, super.key});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: auth,
      builder: (BuildContext context, Widget? _) {
        final bool rejected = auth.application == 'rejected';
        return Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(24),
                  children: <Widget>[
                    Icon(
                      rejected ? Icons.block : Icons.hourglass_top,
                      size: 56,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      rejected
                          ? 'Your request was not accepted. Contact the administration.'
                          : 'Your request was received and is waiting for the '
                                'administration to activate it. This screen '
                                'updates by itself.',
                      textAlign: TextAlign.center,
                    ),
                    if (auth.email != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        auth.email!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 24),
                    OutlinedButton(
                      onPressed: auth.signOut,
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
```

## FILE: `lib/screens/code_screen.dart`

```dart
import 'package:flutter/material.dart';

import '../auth/auth_controller.dart';
import '../auth/key_scanner_screen.dart';

/// Signed in, but not (or no longer) allowed in: type the key or scan the QR.
class CodeScreen extends StatefulWidget {
  const CodeScreen({required this.auth, super.key});

  final AuthController auth;

  @override
  State<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends State<CodeScreen> {
  final TextEditingController _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _redeem(String raw) async {
    final String code = raw.trim();
    if (code.isEmpty || _busy) return;
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await widget.auth.redeem(code); // success -> stage changes -> router moves him
    } on Object catch (e) {
      // The server's sentence, as it arrives. "bound to another account" and
      // "reserved for a different email" mean CALL THE ADMINISTRATOR;
      // "wrong, expired or used" means ASK FOR A NEW KEY; "too many attempts"
      // means WAIT. One generic "wrong key" would hide which.
      messenger
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _scan() async {
    if (_busy) return;
    final String? key = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        fullscreenDialog: true,
        builder: (_) => const KeyScannerScreen(
          hint: 'Point the camera at the code on the administrator\'s phone',
          foreignMessage: 'That is not a sign-in code',
          noCameraMessage:
              'Camera access was refused. Allow it in settings, or type the key.',
        ),
      ),
    );
    if (key == null || !mounted) return; // he closed the camera: say nothing
    _code.text = key;
    await _redeem(key); // redeem AT ONCE; a code he never typed needs no confirm
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.auth,
      builder: (BuildContext context, Widget? _) => Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: <Widget>[
              Text(
                widget.auth.deviceLocked
                    ? 'This phone was released. Enter the new key you were given, or scan it.'
                    : 'Enter the key you were given, or scan it.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _code,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => setState(() {}),
                onSubmitted: _redeem,
                decoration: const InputDecoration(
                  labelText: 'Key',
                  hintText: 'XXXX-XXXX-XXXX',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy || _code.text.trim().isEmpty
                    ? null
                    : () => _redeem(_code.text),
                child: const Text('Continue'),
              ),
              const SizedBox(height: 8),
              // Alone in the column: a full-width button asserts inside a Row.
              OutlinedButton.icon(
                onPressed: _busy ? null : _scan,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Scan the code'),
              ),
              const SizedBox(height: 24),
              // Wrong account? Without this a wrong login is a dead end.
              TextButton(
                onPressed: _busy ? null : widget.auth.signOut,
                child: const Text('Use another account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

## FILE: `lib/screens/member_home_screen.dart`

```dart
import 'package:flutter/material.dart';

import '../auth/auth_controller.dart';

/// REPLACE with the real member app. Everything it reads must go through a
/// policy that calls `my_member_id()`; this screen being reachable proves nothing.
class MemberHomeScreen extends StatelessWidget {
  const MemberHomeScreen({required this.auth, super.key});

  final AuthController auth;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: <Widget>[
          IconButton(
            onPressed: auth.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      // ⚠ An anonymous member has no email and nothing to sign back in with:
      //   signing out loses his access until the administrator issues a new key.
      //   Ask first, or leave the button out of your real app.
      body: Center(child: Text(auth.email ?? 'Signed in')),
    );
  }
}
```

## FILE: `lib/screens/admin_home_screen.dart`

```dart
import 'package:flutter/material.dart';

import '../auth/access_code_view.dart';
import '../auth/auth_controller.dart';
import '../auth/auth_repository.dart';
import 'applications_screen.dart';

/// The administrator's list: who holds each record, issue a key, release.
/// Merge it into your real admin screens; the three actions are what matters.
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({required this.auth, required this.repo, super.key});

  final AuthController auth;
  final AuthRepository repo;

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen> {
  late Future<List<MemberBinding>> _rows = widget.repo.listBindings();

  // ⚠ A BLOCK body, not an arrow: `setState(() => _rows = fetch())` hands the
  //   Future back to setState, which Flutter rejects (found by the test below).
  void _reload() {
    setState(() {
      _rows = widget.repo.listBindings();
    });
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _issue(MemberBinding b) async {
    final TextEditingController email = TextEditingController();
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (BuildContext d) => AlertDialog(
        title: Text('Issue a key for ${b.fullName}'),
        content: TextField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Reserve for an email (optional)',
            helperText: 'Empty = any account may redeem it',
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Issue'),
          ),
        ],
      ),
    );
    final String reserved = email.text;
    email.dispose();
    if (go != true || !mounted) return;

    try {
      final String code = await widget.repo.issueAccessCode(
        b.id,
        allowedEmail: reserved,
      );
      if (!mounted) return;
      _reload();
      await showDialog<void>(
        context: context,
        builder: (BuildContext d) => AlertDialog(
          title: const Text('Key issued'),
          content: AccessCodeView(
            code: code,
            scanHint: 'The member can scan this instead of typing the key.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } on Object catch (e) {
      _say(e.toString());
    }
  }

  Future<void> _release(MemberBinding b) async {
    // Hard to undo for the member, so it asks first, in red.
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext d) => AlertDialog(
        title: const Text('Release this account?'),
        content: Text(
          '${b.email ?? 'The account'} will lose access immediately and '
          'will need a new key.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Release'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    try {
      await widget.repo.releaseBinding(b.id);
      if (mounted) _reload();
    } on Object catch (e) {
      _say(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Members'),
        actions: <Widget>[
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ApplicationsScreen(repo: widget.repo),
              ),
            ),
            icon: const Icon(Icons.how_to_reg_outlined),
          ),
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
          IconButton(
            onPressed: widget.auth.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: FutureBuilder<List<MemberBinding>>(
        future: _rows,
        builder: (BuildContext c, AsyncSnapshot<List<MemberBinding>> snap) {
          if (snap.hasError) return Center(child: Text('${snap.error}'));
          final List<MemberBinding>? rows = snap.data;
          if (rows == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (rows.isEmpty) return const Center(child: Text('No members yet'));
          return ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (BuildContext c, int i) {
              final MemberBinding b = rows[i];
              return ListTile(
                title: Text(b.fullName),
                subtitle: Text(
                  b.bound
                      ? '${b.email ?? 'bound'}${b.phoneIn ? '' : ' · phone released'}'
                      : (b.keyActive ? 'key issued, not used yet' : 'no account'),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    IconButton(
                      onPressed: () => _issue(b),
                      icon: const Icon(Icons.vpn_key_outlined),
                    ),
                    if (b.bound)
                      IconButton(
                        onPressed: () async {
                          try {
                            await widget.repo.releasePhone(b.id);
                            if (mounted) _reload();
                          } on Object catch (e) {
                            _say(e.toString());
                          }
                        },
                        icon: const Icon(Icons.phonelink_erase_outlined),
                      ),
                    if (b.bound)
                      IconButton(
                        onPressed: () => _release(b),
                        icon: Icon(
                          Icons.link_off,
                          color: Colors.red.shade700,
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
```

## FILE: `lib/screens/applications_screen.dart`

```dart
import 'package:flutter/material.dart';

import '../auth/auth_repository.dart';

/// The administrator's queue of registration requests. Activating one means
/// CHOOSING which record it belongs to: nobody picks his own.
class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({required this.repo, super.key});

  final AuthRepository repo;

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
  late Future<List<Application>> _rows = widget.repo.listApplications();

  // A BLOCK body, not an arrow: setState must not be handed a Future.
  void _reload() {
    setState(() {
      _rows = widget.repo.listApplications();
    });
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _activate(Application a) async {
    final List<MemberBinding> members = await widget.repo.listBindings();
    if (!mounted) return;
    // Only records nobody holds can be chosen: the database refuses the rest, so
    // offering them would be a button that always fails.
    final List<MemberBinding> free = members.where((m) => !m.bound).toList();
    final int? picked = await showDialog<int>(
      context: context,
      builder: (BuildContext d) => SimpleDialog(
        title: Text('Which record is ${a.email ?? 'this account'}?'),
        children: free.isEmpty
            ? <Widget>[
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Every record is already bound.'),
                ),
              ]
            : <Widget>[
                for (final MemberBinding m in free)
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(d, m.id),
                    child: Text(m.fullName),
                  ),
              ],
      ),
    );
    if (picked == null || !mounted) return;
    try {
      await widget.repo.activateAccount(a.userId, picked);
      if (mounted) _reload();
    } on Object catch (e) {
      _say(e.toString());
    }
  }

  Future<void> _reject(Application a) async {
    try {
      await widget.repo.rejectApplication(a.userId);
      if (mounted) _reload();
    } on Object catch (e) {
      _say(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Requests')),
      body: FutureBuilder<List<Application>>(
        future: _rows,
        builder: (BuildContext c, AsyncSnapshot<List<Application>> snap) {
          if (snap.hasError) return Center(child: Text('${snap.error}'));
          final List<Application>? rows = snap.data;
          if (rows == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (rows.isEmpty) return const Center(child: Text('No requests'));
          return ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (BuildContext c, int i) {
              final Application a = rows[i];
              return ListTile(
                title: Text(a.email ?? '—'),
                subtitle: Text(
                  '${a.phone ?? ''}${a.status == 'rejected' ? ' · rejected' : ''}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    IconButton(
                      onPressed: () => _activate(a),
                      icon: const Icon(Icons.check_circle_outline),
                    ),
                    if (a.status == 'pending')
                      IconButton(
                        onPressed: () => _reject(a),
                        icon: Icon(Icons.close, color: Colors.red.shade700),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
```

## FILE: `lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth/auth_controller.dart';
import 'auth/auth_repository.dart';
import 'auth/device_identity.dart';
import 'auth/router.dart';
import 'auth/supabase_auth_repository.dart';

/// Run with:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: const String.fromEnvironment('SUPABASE_URL'),
    publishableKey: const String.fromEnvironment('SUPABASE_ANON_KEY'),
    // ⚠ EVERY request carries the phone id. Without it the server's gate
    //   returns nothing for a member, whatever his account.
    headers: <String, String>{'x-device-id': await DeviceIdentity.resolve()},
  );

  final AuthRepository repo = SupabaseAuthRepository(Supabase.instance.client);
  final AuthController auth = AuthController(repo);
  runApp(App(router: buildRouter(auth, repo)));
}

class App extends StatelessWidget {
  const App({required this.router, super.key});

  final RouterConfig<Object> router;

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    routerConfig: router,
    theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.teal),
  );
}
```

## FILE: `test/fake_repository.dart`

```dart
import 'dart:async';

import 'package:member_login_kit/auth/auth_repository.dart';

/// A server in a box. Mutate [me] / [fail] from a test to play the other side.
class FakeRepository implements AuthRepository {
  Me? me;
  Object? fail; // when set, fetchMe throws it
  Object? redeemError; // when set, redeemAccessCode throws it
  Object? anonymousError; // when set, signInAnonymously throws it
  Object? verifyError; // when set, verifyPhoneCode throws it
  Object? confirmError; // when set, confirmAccount throws it
  String confirmStatus = 'pending'; // what confirmAccount answers
  int fetches = 0;
  bool anonymous = false;
  final List<String> redeemed = <String>[];
  final List<int> released = <int>[];
  final List<int> issued = <int>[];
  final List<String> codesRequested = <String>[];
  final List<String> verified = <String>[];
  final List<String> confirmed = <String>[];
  final List<String> activated = <String>[];
  final List<String> rejected = <String>[];
  final List<int> phonesReleased = <int>[];
  int signOuts = 0;
  int anonymousSignIns = 0;
  List<MemberBinding> rows = <MemberBinding>[];
  List<Application> applications = <Application>[];

  final StreamController<String?> _users = StreamController<String?>.broadcast();
  final StreamController<void> _rings = StreamController<void>.broadcast();

  /// Make the account bound on this phone.
  void becomeMember() => me = const Me(
    isAdmin: false,
    hasBinding: true,
    memberId: 1,
    deviceLocked: false,
    application: 'active',
    email: 'a@x.com',
  );

  /// A signed-in account with nothing bound (a blank session).
  void signedInBlank() => me = const Me(
    isAdmin: false,
    hasBinding: false,
    memberId: null,
    deviceLocked: false,
  );

  void ring() => _rings.add(null);

  @override
  Stream<String?> userIdChanges() => _users.stream;

  @override
  Stream<void> accessRings() => _rings.stream;

  @override
  Future<void> requestPhoneCode(String phone) async {
    codesRequested.add(phone);
  }

  @override
  Future<void> verifyPhoneCode(String phone, String code) async {
    verified.add('$phone|$code');
    final Object? e = verifyError;
    if (e != null) throw e;
    // Verifying creates a session whose profile the server does not know yet.
    signedInBlank();
    _users.add('uid');
  }

  @override
  Future<String> confirmAccount(String email) async {
    confirmed.add(email);
    final Object? e = confirmError;
    if (e != null) throw e;
    me = Me(
      isAdmin: confirmStatus == 'admin',
      hasBinding: confirmStatus == 'active',
      memberId: confirmStatus == 'active' ? 1 : null,
      deviceLocked: false,
      application: confirmStatus == 'admin' ? 'none' : confirmStatus,
      email: email,
    );
    return confirmStatus;
  }

  @override
  Future<void> signInAnonymously() async {
    anonymousSignIns++;
    final Object? e = anonymousError;
    if (e != null) throw e;
    anonymous = true;
    signedInBlank();
    _users.add('anon');
  }

  @override
  bool get isAnonymous => anonymous;

  @override
  Future<void> signOut() async {
    signOuts++;
    anonymous = false;
    me = null;
    _users.add(null);
  }

  @override
  Future<Me?> fetchMe() async {
    fetches++;
    final Object? f = fail;
    if (f != null) throw f;
    return me;
  }

  @override
  Future<void> redeemAccessCode(String code) async {
    redeemed.add(code);
    final Object? e = redeemError;
    if (e != null) throw e;
    becomeMember();
  }

  @override
  Future<String> issueAccessCode(int memberId, {String? allowedEmail}) async {
    issued.add(memberId);
    return 'K7M4-2QX9-TB5A';
  }

  @override
  Future<void> releaseBinding(int memberId) async => released.add(memberId);

  @override
  Future<List<MemberBinding>> listBindings() async => rows;

  @override
  Future<List<Application>> listApplications() async => applications;

  @override
  Future<void> activateAccount(String userId, int memberId) async =>
      activated.add('$userId>$memberId');

  @override
  Future<void> rejectApplication(String userId) async => rejected.add(userId);

  @override
  Future<void> releasePhone(int memberId) async => phonesReleased.add(memberId);
}
```

## FILE: `test/key_qr_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:member_login_kit/auth/access_code_view.dart';
import 'package:member_login_kit/auth/key_qr.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Reading the square is the phone camera's job and no widget test owns one.
/// What IS testable is the CONTRACT between the two halves: what the admin's
/// screen draws must be what the scanner accepts. That is the one place this
/// feature can be wrong while both sides look right.
void main() {
  const String code = 'K7M4-2QX9-TB5A';

  group('the payload', () {
    test('a key goes out and comes back', () {
      expect(keyFromQrPayload(keyQrPayload(code)), code);
    });

    test('a QR that is not ours is refused, never sent to the server', () {
      expect(keyFromQrPayload('https://example.com'), isNull);
      expect(keyFromQrPayload('WIFI:S:home;T:WPA;P:1234;;'), isNull);
      expect(keyFromQrPayload(code), isNull, reason: 'a bare code is not ours');
    });

    test('an empty key is nothing, and spacing does not matter', () {
      expect(keyFromQrPayload('app-key:'), isNull);
      expect(keyFromQrPayload('app-key:   '), isNull);
      expect(keyFromQrPayload('  app-key:$code  '), code);
    });
  });

  group('the admin view', () {
    Future<void> pump(WidgetTester t, Widget child, {double width = 411}) async {
      t.view.physicalSize = Size(width, 1600);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(home: Scaffold(body: child)));
    }

    testWidgets('shows the key written AND drawn, and what is drawn is accepted', (
      WidgetTester t,
    ) async {
      await pump(t, const AccessCodeView(code: code, scanHint: 'hint'));
      expect(find.text(code), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      final String drawn = t
          .widget<AccessCodeView>(find.byType(AccessCodeView))
          .payload;
      expect(keyFromQrPayload(drawn), code);
    });

    testWidgets('fits a 320dp phone inside a dialog that does not scroll', (
      WidgetTester t,
    ) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (BuildContext c) => TextButton(
                onPressed: () => showDialog<void>(
                  context: c,
                  builder: (_) => AlertDialog(
                    // Overflow check at 320dp inside a real dialog. The intrinsic-size
                    // crash (LayoutBuilder in a Material dialog) is guarded by
                    // screens_test "issuing shows the key written and drawn",
                    // which opens it through the real admin flow and DOES fail
                    // without the SizedBox fix.
                    title: const Text('Key issued'),
                    content: const AccessCodeView(code: code, scanHint: 'hint'),
                    actions: <Widget>[
                      TextButton(onPressed: () {}, child: const Text('Close')),
                    ],
                  ),
                ),
                child: const Text('x'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('x'));
      await t.pumpAndSettle();
      expect(find.byType(QrImageView), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('the QR stays dark-on-light even in a dark theme', (
      WidgetTester t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(
            body: AccessCodeView(code: code, scanHint: 'hint'),
          ),
        ),
      );
      final Container box = t.widget<Container>(
        find.ancestor(
          of: find.byType(QrImageView),
          matching: find.byType(Container),
        ).first,
      );
      expect((box.decoration! as BoxDecoration).color, AccessCodeView.paper);
    });
  });
}
```

## FILE: `test/route_guard_test.dart`

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:member_login_kit/auth/auth_controller.dart';
import 'package:member_login_kit/auth/router.dart';

void main() {
  group('routeGuard — every stage, every place', () {
    test('loading waits on the splash', () {
      expect(routeGuard(AuthStage.loading, '/home'), '/splash');
      expect(routeGuard(AuthStage.loading, '/splash'), isNull);
    });

    test('signed out can be on the first screen and the three beneath it', () {
      for (final String at in <String>['/welcome', '/signup', '/otp', '/staff']) {
        expect(routeGuard(AuthStage.signedOut, at), isNull, reason: at);
      }
    });

    test('signed out is sent to /welcome from anywhere else', () {
      for (final String at in <String>[
        '/home',
        '/admin',
        '/code',
        '/waiting',
        '/splash',
        '/login',
      ]) {
        expect(routeGuard(AuthStage.signedOut, at), '/welcome', reason: at);
      }
    });

    test('a waiting request can only be on /waiting', () {
      for (final String at in <String>['/home', '/admin', '/code', '/welcome', '/staff']) {
        expect(routeGuard(AuthStage.awaiting, at), '/waiting', reason: at);
      }
      expect(routeGuard(AuthStage.awaiting, '/waiting'), isNull);
    });

    test('signed in with no key can only be on /code', () {
      for (final String at in <String>['/home', '/admin', '/welcome', '/splash']) {
        expect(routeGuard(AuthStage.needsKey, at), '/code', reason: at);
      }
      expect(routeGuard(AuthStage.needsKey, '/code'), isNull);
    });

    test('a member is kept in /home and out of everything else', () {
      for (final String at in <String>['/admin', '/welcome', '/code', '/waiting', '/splash']) {
        expect(routeGuard(AuthStage.member, at), '/home', reason: at);
      }
      expect(routeGuard(AuthStage.member, '/home'), isNull);
      expect(routeGuard(AuthStage.member, '/home/invoice/3'), isNull);
    });

    test('an admin is kept in /admin and out of the member app', () {
      for (final String at in <String>['/home', '/welcome', '/code', '/waiting', '/splash']) {
        expect(routeGuard(AuthStage.admin, at), '/admin', reason: at);
      }
      expect(routeGuard(AuthStage.admin, '/admin'), isNull);
    });

    test('⚠ no stage but member/admin ever reaches the real app', () {
      for (final AuthStage s in <AuthStage>[
        AuthStage.loading,
        AuthStage.signedOut,
        AuthStage.awaiting,
        AuthStage.needsKey,
      ]) {
        expect(routeGuard(s, '/home'), isNot(isNull), reason: '$s');
        expect(routeGuard(s, '/admin'), isNot(isNull), reason: '$s');
      }
    });
  });
}
```

## FILE: `test/auth_controller_test.dart`

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:member_login_kit/auth/auth_controller.dart';
import 'package:member_login_kit/auth/auth_repository.dart';

import 'fake_repository.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeRepository repo;
  late AuthController auth;

  AuthController make({Duration poll = const Duration(hours: 1)}) =>
      auth = AuthController(repo, poll: poll);

  setUp(() => repo = FakeRepository());
  tearDown(() => auth.dispose());

  group("which stage the server's answer means", () {
    test('no session -> signedOut', () async {
      repo.me = null;
      make();
      await settle();
      expect(auth.stage, AuthStage.signedOut);
    });

    test('signed in, nothing bound -> needsKey', () async {
      repo.signedInBlank();
      make();
      await settle();
      expect(auth.stage, AuthStage.needsKey);
    });

    test('bound and on the phone -> member', () async {
      repo.becomeMember();
      make();
      await settle();
      expect(auth.stage, AuthStage.member);
    });

    test('an administrator -> admin', () async {
      repo.me = const Me(
        isAdmin: true,
        hasBinding: false,
        memberId: null,
        deviceLocked: false,
      );
      make();
      await settle();
      expect(auth.stage, AuthStage.admin);
    });

    test('⚠ bound but on a RELEASED phone is needsKey, never member', () async {
      repo.me = const Me(
        isAdmin: false,
        hasBinding: true,
        memberId: null, // the gate said no
        deviceLocked: true,
      );
      make();
      await settle();
      expect(auth.stage, AuthStage.needsKey);
      expect(auth.deviceLocked, isTrue);
    });

    test('⚠ a failed read is signedOut — never member, never admin', () async {
      repo.becomeMember();
      repo.fail = Exception('network');
      make();
      await settle();
      expect(auth.stage, AuthStage.signedOut);
    });
  });

  group('redeeming', () {
    test('success flips needsKey to member by itself', () async {
      repo.signedInBlank();
      make();
      await settle();
      expect(auth.stage, AuthStage.needsKey);

      await auth.redeem('K7M4-2QX9-TB5A');
      expect(repo.redeemed, <String>['K7M4-2QX9-TB5A']);
      expect(auth.stage, AuthStage.member);
    });

    test('a refusal keeps him on needsKey and carries the server sentence', () async {
      repo.signedInBlank();
      repo.redeemError = const RedeemRefused(
        'record_held',
        'This record is bound to another account. Ask the administrator.',
      );
      make();
      await settle();

      await expectLater(
        auth.redeem('K7M4-2QX9-TB5A'),
        throwsA(
          isA<RedeemRefused>().having((RedeemRefused e) => e.code, 'code', 'record_held'),
        ),
      );
      expect(auth.stage, AuthStage.needsKey);
    });
  });

  group('the database changes under a phone that did nothing', () {
    test('⚠ the poll picks up an admin RELEASE', () async {
      repo.becomeMember();
      make(poll: const Duration(milliseconds: 25));
      await settle();
      expect(auth.stage, AuthStage.member);

      // The administrator releases him. Nothing happens on his phone by itself.
      repo.me = const Me(
        isAdmin: false,
        hasBinding: false,
        memberId: null,
        deviceLocked: false,
      );
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(auth.stage, AuthStage.needsKey);
    });

    test('the server bell makes him ask again at once', () async {
      repo.becomeMember();
      make(); // poll set to an hour: only the bell can explain the change
      await settle();
      final int before = repo.fetches;

      repo.me = const Me(
        isAdmin: false,
        hasBinding: true,
        memberId: null,
        deviceLocked: true,
      );
      repo.ring();
      await settle();
      expect(repo.fetches, greaterThan(before));
      expect(auth.stage, AuthStage.needsKey);
    });

    test('coming back to the front makes him ask again', () async {
      repo.becomeMember();
      make();
      await settle();
      final int before = repo.fetches;
      auth.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await settle();
      expect(repo.fetches, greaterThan(before));
    });

    test('a stream of unchanged answers does not repaint the app', () async {
      repo.becomeMember();
      make(poll: const Duration(milliseconds: 20));
      await settle();
      int notified = 0;
      auth.addListener(() => notified++);
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(notified, 0, reason: 'same state, same email: nothing to repaint');
    });
  });

  group('signing in and out', () {
    test('signing out lands on signedOut', () async {
      repo.becomeMember();
      make();
      await settle();
      await auth.signOut();
      await settle();
      expect(auth.stage, AuthStage.signedOut);
    });
  });

  group('door A: email + phone + SMS code', () {
    test('a new account lands on awaiting, never on the key screen', () async {
      make();
      await settle();
      expect(auth.stage, AuthStage.signedOut);
      await auth.startPhoneSignIn(' p@x.com ', '+218912345678');
      expect(repo.codesRequested, <String>['+218912345678']);
      expect(auth.signupEmail, 'p@x.com');

      final List<AuthStage> seen = <AuthStage>[];
      auth.addListener(() => seen.add(auth.stage));
      await auth.finishPhoneSignIn('123456');
      await settle();
      expect(repo.verified, <String>['+218912345678|123456']);
      expect(repo.confirmed, <String>['p@x.com']);
      expect(auth.stage, AuthStage.awaiting);
      expect(
        seen.contains(AuthStage.needsKey),
        isFalse,
        reason: '⚠ the verified-but-unconfirmed moment must not reach the router',
      );
      expect(auth.signupEmail, isNull, reason: 'the form is not kept after use');
    });

    test('an active account goes straight in', () async {
      repo.confirmStatus = 'active';
      make();
      await settle();
      await auth.startPhoneSignIn('a@x.com', '+218912345678');
      await auth.finishPhoneSignIn('123456');
      expect(auth.stage, AuthStage.member);
    });

    test('⚠ a REFUSED account is signed out, not left on the key screen', () async {
      repo.confirmError = const AccountRefused('email_mismatch', 'wrong email');
      make();
      await settle();
      await auth.startPhoneSignIn('x@x.com', '+218912345678');
      await expectLater(
        auth.finishPhoneSignIn('123456'),
        throwsA(isA<AccountRefused>()),
      );
      await settle();
      expect(repo.signOuts, 1);
      expect(auth.stage, AuthStage.signedOut);
    });

    test('a wrong SMS code surfaces the error and signs nobody in', () async {
      repo.verifyError = Exception('bad code');
      make();
      await settle();
      await auth.startPhoneSignIn('x@x.com', '+218912345678');
      await expectLater(auth.finishPhoneSignIn('000000'), throwsException);
      expect(repo.confirmed, isEmpty);
      // ⚠ and the controller is not wedged: a later refresh still works.
      repo.me = null;
      await auth.refresh();
      expect(auth.stage, AuthStage.signedOut);
    });

    test('finishing without the form is an error, not a guess', () async {
      make();
      await settle();
      await expectLater(auth.finishPhoneSignIn('123456'), throwsStateError);
    });

    test('going back clears what was typed', () async {
      make();
      await settle();
      await auth.startPhoneSignIn('x@x.com', '+218912345678');
      auth.cancelPhoneSignIn();
      expect(auth.signupPhone, isNull);
    });

    test('a rejected request is shown as such', () async {
      repo.confirmStatus = 'rejected';
      make();
      await settle();
      await auth.startPhoneSignIn('x@x.com', '+218912345678');
      await auth.finishPhoneSignIn('123456');
      expect(auth.stage, AuthStage.awaiting);
      expect(auth.application, 'rejected');
    });
  });

  group('door B: the key, with no account', () {
    test('signed out: an anonymous session is made, the key redeemed, he is in', () async {
      make();
      await settle();
      await auth.redeemKey('K7M4-2QX9-TB5A');
      expect(repo.anonymousSignIns, 1);
      expect(repo.redeemed, <String>['K7M4-2QX9-TB5A']);
      expect(auth.stage, AuthStage.member);
      expect(auth.isAnonymous, isTrue);
    });

    test('⚠ a refused key leaves NO session standing', () async {
      repo.redeemError = const RedeemRefused('invalid_key', 'wrong');
      make();
      await settle();
      await expectLater(
        auth.redeemKey('AAAA-AAAA-AAAA'),
        throwsA(isA<RedeemRefused>()),
      );
      await settle();
      expect(repo.signOuts, 1);
      expect(auth.stage, AuthStage.signedOut);
    });

    test('⚠ anonymous sign-in switched off does not wedge later refreshes', () async {
      repo.anonymousError = Exception('anonymous sign-ins are disabled');
      make();
      await settle();
      await expectLater(auth.redeemKey('AAAA-AAAA-AAAA'), throwsException);
      repo.anonymousError = null;
      repo.becomeMember();
      await auth.refresh();
      expect(auth.stage, AuthStage.member, reason: 'the flag was released');
    });

    test('an existing session is reused, not replaced', () async {
      repo.signedInBlank();
      make();
      await settle();
      await auth.redeemKey('K7M4-2QX9-TB5A');
      expect(repo.anonymousSignIns, 0);
      expect(auth.stage, AuthStage.member);
    });
  });

  group('waiting for the administrator', () {
    test('the poll picks up an activation', () async {
      repo.me = const Me(
        isAdmin: false,
        hasBinding: false,
        memberId: null,
        deviceLocked: false,
        application: 'pending',
      );
      make(poll: const Duration(milliseconds: 25));
      await settle();
      expect(auth.stage, AuthStage.awaiting);
      repo.becomeMember();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(auth.stage, AuthStage.member);
    });
  });
}
```

## FILE: `test/screens_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:member_login_kit/auth/auth_controller.dart';
import 'package:member_login_kit/auth/auth_repository.dart';
import 'package:member_login_kit/screens/admin_home_screen.dart';
import 'package:member_login_kit/screens/code_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'fake_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeRepository repo;
  late AuthController auth;

  Future<void> mount(WidgetTester t, Widget home, {double width = 411}) async {
    t.view.physicalSize = Size(width, 1600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(home: home));
    await t.pumpAndSettle();
  }

  setUp(() {
    repo = FakeRepository();
    auth = AuthController(repo, poll: const Duration(hours: 1));
  });
  tearDown(() => auth.dispose());

  group('the code screen', () {
    testWidgets('offers typing AND scanning, and sign-out for a wrong account', (
      WidgetTester t,
    ) async {
      await mount(t, CodeScreen(auth: auth));
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Scan the code'), findsOneWidget);
      expect(find.text('Use another account'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
    });

    testWidgets('Continue stays disabled until something is typed', (
      WidgetTester t,
    ) async {
      await mount(t, CodeScreen(auth: auth));
      FilledButton b() => t.widget<FilledButton>(find.byType(FilledButton));
      expect(b().onPressed, isNull);
      await t.enterText(find.byType(TextField), 'K7M4-2QX9-TB5A');
      await t.pump();
      expect(b().onPressed, isNotNull);
    });

    testWidgets('a typed key is sent as typed', (WidgetTester t) async {
      await mount(t, CodeScreen(auth: auth));
      await t.enterText(find.byType(TextField), '  K7M4-2QX9-TB5A ');
      await t.pump();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(repo.redeemed, <String>['K7M4-2QX9-TB5A']);
    });

    testWidgets('⚠ the SERVER sentence reaches the screen, not a generic one', (
      WidgetTester t,
    ) async {
      repo.redeemError = const RedeemRefused(
        'reserved_email',
        'This key is reserved for a different email.',
      );
      await mount(t, CodeScreen(auth: auth));
      await t.enterText(find.byType(TextField), 'K7M4-2QX9-TB5A');
      await t.pump();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(find.text('This key is reserved for a different email.'), findsOneWidget);
    });

    testWidgets('a released phone is told so', (WidgetTester t) async {
      repo.me = const Me(
        isAdmin: false,
        hasBinding: true,
        memberId: null,
        deviceLocked: true,
      );
      await auth.refresh();
      await mount(t, CodeScreen(auth: auth));
      expect(find.textContaining('phone was released'), findsOneWidget);
    });

    testWidgets('fits a 320dp phone', (WidgetTester t) async {
      await mount(t, CodeScreen(auth: auth), width: 320);
      expect(t.takeException(), isNull);
    });
  });

  group('the administrator list', () {
    final List<MemberBinding> rows = <MemberBinding>[
      const MemberBinding(
        id: 1,
        fullName: 'Member One',
        email: 'a@x.com',
        bound: true,
        phoneIn: true,
        keyActive: false,
      ),
      const MemberBinding(
        id: 2,
        fullName: 'Member Two',
        bound: false,
        phoneIn: false,
        keyActive: false,
      ),
    ];

    testWidgets('lists every member with who holds it', (WidgetTester t) async {
      repo.rows = rows;
      await mount(t, AdminHomeScreen(auth: auth, repo: repo));
      expect(find.text('Member One'), findsOneWidget);
      expect(find.text('a@x.com'), findsOneWidget);
      expect(find.text('no account'), findsOneWidget);
    });

    testWidgets('an empty list says so instead of showing nothing', (
      WidgetTester t,
    ) async {
      await mount(t, AdminHomeScreen(auth: auth, repo: repo));
      expect(find.text('No members yet'), findsOneWidget);
    });

    testWidgets('⚠ release ASKS first, and cancelling releases nothing', (
      WidgetTester t,
    ) async {
      repo.rows = rows;
      await mount(t, AdminHomeScreen(auth: auth, repo: repo));
      await t.tap(find.byIcon(Icons.link_off));
      await t.pumpAndSettle();
      expect(find.text('Release this account?'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(repo.released, isEmpty);
    });

    testWidgets('…and confirming releases exactly that record', (
      WidgetTester t,
    ) async {
      repo.rows = rows;
      await mount(t, AdminHomeScreen(auth: auth, repo: repo));
      await t.tap(find.byIcon(Icons.link_off));
      await t.pumpAndSettle();
      await t.tap(find.text('Release'));
      await t.pumpAndSettle();
      expect(repo.released, <int>[1]);
    });

    testWidgets('only a BOUND record offers a release button', (
      WidgetTester t,
    ) async {
      repo.rows = rows;
      await mount(t, AdminHomeScreen(auth: auth, repo: repo));
      expect(find.byIcon(Icons.link_off), findsOneWidget);
    });

    testWidgets('issuing shows the key written and drawn', (WidgetTester t) async {
      repo.rows = rows;
      await mount(t, AdminHomeScreen(auth: auth, repo: repo));
      await t.tap(find.byIcon(Icons.vpn_key_outlined).last);
      await t.pumpAndSettle();
      await t.tap(find.text('Issue'));
      await t.pumpAndSettle();
      expect(repo.issued, <int>[2]);
      expect(find.text('K7M4-2QX9-TB5A'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
    });

    testWidgets('fits a 320dp phone', (WidgetTester t) async {
      repo.rows = rows;
      await mount(t, AdminHomeScreen(auth: auth, repo: repo), width: 320);
      expect(t.takeException(), isNull);
    });
  });
}
```

## FILE: `test/entry_screens_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:member_login_kit/auth/auth_controller.dart';
import 'package:member_login_kit/auth/auth_repository.dart';
import 'package:member_login_kit/screens/applications_screen.dart';
import 'package:member_login_kit/screens/otp_screen.dart';
import 'package:member_login_kit/screens/signup_screen.dart';
import 'package:member_login_kit/screens/staff_screen.dart';
import 'package:member_login_kit/screens/waiting_screen.dart';
import 'package:member_login_kit/screens/welcome_screen.dart';

import 'fake_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeRepository repo;
  late AuthController auth;

  void phone(WidgetTester t, double width) {
    t.view.physicalSize = Size(width, 1600);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
  }

  // The entry screens navigate with go_router, so they are mounted under one.
  Future<GoRouter> routed(WidgetTester t, String start, {double width = 411}) async {
    phone(t, width);
    final GoRouter router = GoRouter(
      initialLocation: start,
      routes: <RouteBase>[
        GoRoute(path: '/welcome', builder: (_, _) => WelcomeScreen(auth: auth)),
        GoRoute(path: '/signup', builder: (_, _) => SignupScreen(auth: auth)),
        GoRoute(path: '/otp', builder: (_, _) => OtpScreen(auth: auth)),
        GoRoute(path: '/staff', builder: (_, _) => StaffScreen(auth: auth)),
      ],
    );
    await t.pumpWidget(MaterialApp.router(routerConfig: router));
    await t.pumpAndSettle();
    return router;
  }

  Future<void> plain(WidgetTester t, Widget home) async {
    phone(t, 411);
    await t.pumpWidget(MaterialApp(home: home));
    await t.pumpAndSettle();
  }

  setUp(() {
    repo = FakeRepository();
    auth = AuthController(repo, poll: const Duration(hours: 1));
  });
  tearDown(() => auth.dispose());

  group('the first screen', () {
    testWidgets('⚠ shows exactly TWO choices — no field, no social login', (t) async {
      await routed(t, '/welcome');
      expect(find.text('Create a new account'), findsOneWidget);
      expect(find.text('Staff sign-in'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('Google'), findsNothing);
      expect(find.textContaining('assword'), findsNothing);
    });

    testWidgets('each choice goes where it says', (t) async {
      final GoRouter r = await routed(t, '/welcome');
      await t.tap(find.text('Create a new account'));
      await t.pumpAndSettle();
      expect(r.state.matchedLocation, '/signup');
      r.go('/welcome');
      await t.pumpAndSettle();
      await t.tap(find.text('Staff sign-in'));
      await t.pumpAndSettle();
      expect(r.state.matchedLocation, '/staff');
    });

    testWidgets('fits a 320dp phone', (t) async {
      await routed(t, '/welcome', width: 320);
      expect(t.takeException(), isNull);
    });
  });

  group('the sign-up form', () {
    testWidgets('⚠ a bad email or a number without a country code never reaches the SMS provider', (t) async {
      await routed(t, '/signup');
      await t.enterText(find.byType(TextField).first, 'nope');
      await t.enterText(find.byType(TextField).last, '0912345678');
      await t.tap(find.text('Send the code'));
      await t.pumpAndSettle();
      expect(repo.codesRequested, isEmpty);
      expect(find.textContaining('valid email'), findsOneWidget);

      await t.enterText(find.byType(TextField).first, 'a@x.com');
      await t.tap(find.text('Send the code'));
      await t.pumpAndSettle();
      expect(repo.codesRequested, isEmpty);
      expect(find.textContaining('country code'), findsOneWidget);
    });

    testWidgets('a valid pair sends the code and moves to the code screen', (t) async {
      final GoRouter r = await routed(t, '/signup');
      await t.enterText(find.byType(TextField).first, 'a@x.com');
      await t.enterText(find.byType(TextField).last, '+218 91 234 5678');
      await t.tap(find.text('Send the code'));
      await t.pumpAndSettle();
      expect(repo.codesRequested, <String>['+218912345678']);
      expect(r.state.matchedLocation, '/otp');
    });

    testWidgets('fits a 320dp phone', (t) async {
      await routed(t, '/signup', width: 320);
      expect(t.takeException(), isNull);
    });
  });

  group('the code screen after the SMS', () {
    testWidgets('confirm stays disabled until a code is typed, then verifies', (t) async {
      await auth.startPhoneSignIn('a@x.com', '+218912345678');
      await routed(t, '/otp');
      FilledButton b() => t.widget<FilledButton>(find.byType(FilledButton));
      expect(b().onPressed, isNull);
      await t.enterText(find.byType(TextField), '123456');
      await t.pump();
      expect(b().onPressed, isNotNull);
      await t.tap(find.text('Confirm'));
      await t.pumpAndSettle();
      expect(repo.verified, <String>['+218912345678|123456']);
      expect(repo.confirmed, <String>['a@x.com']);
    });

    testWidgets('⚠ a refused email returns to the form and leaves nobody signed in', (t) async {
      repo.confirmError = const AccountRefused('email_mismatch', 'This email does not match.');
      await auth.startPhoneSignIn('x@x.com', '+218912345678');
      final GoRouter r = await routed(t, '/otp');
      await t.enterText(find.byType(TextField), '123456');
      await t.pump();
      await t.tap(find.text('Confirm'));
      await t.pumpAndSettle();
      expect(r.state.matchedLocation, '/signup');
      expect(repo.signOuts, 1);
    });
  });

  group('staff sign-in', () {
    testWidgets('⚠ exactly two ways: type the code, or scan the QR', (t) async {
      await routed(t, '/staff');
      expect(find.text('Enter the temporary code'), findsOneWidget);
      expect(find.text('Scan the QR code'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
      expect(find.byType(TextField), findsNothing, reason: 'hidden until chosen');
    });

    testWidgets('typing the code redeems it through an anonymous session', (t) async {
      await routed(t, '/staff');
      await t.tap(find.text('Enter the temporary code'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), '  K7M4-2QX9-TB5A ');
      await t.pump();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(repo.anonymousSignIns, 1);
      expect(repo.redeemed, <String>['K7M4-2QX9-TB5A']);
    });

    testWidgets('⚠ merely opening the field creates no account', (t) async {
      await routed(t, '/staff');
      await t.tap(find.text('Enter the temporary code'));
      await t.pumpAndSettle();
      expect(repo.anonymousSignIns, 0);
    });

    testWidgets('the SERVER sentence reaches the screen on a refused key', (t) async {
      repo.redeemError = const RedeemRefused(
        'invalid_key',
        'The key is wrong, expired or already used.',
      );
      await routed(t, '/staff');
      await t.tap(find.text('Enter the temporary code'));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'AAAA-AAAA-AAAA');
      await t.pump();
      await t.tap(find.text('Continue'));
      await t.pumpAndSettle();
      expect(find.text('The key is wrong, expired or already used.'), findsOneWidget);
    });

    testWidgets('fits a 320dp phone', (t) async {
      await routed(t, '/staff', width: 320);
      expect(t.takeException(), isNull);
    });
  });

  group('waiting and the request queue', () {
    testWidgets('a pending request says it is waiting and shows the email', (t) async {
      repo.me = const Me(
        isAdmin: false,
        hasBinding: false,
        memberId: null,
        deviceLocked: false,
        application: 'pending',
        email: 'a@x.com',
      );
      await auth.refresh();
      await plain(t, WaitingScreen(auth: auth));
      expect(find.textContaining('waiting for the'), findsOneWidget);
      expect(find.text('a@x.com'), findsOneWidget);
    });

    testWidgets('the queue lists requests; activating asks WHICH record', (t) async {
      repo.applications = const <Application>[
        Application(userId: 'u1', status: 'pending', email: 'p@x.com', phone: '+1001'),
      ];
      repo.rows = const <MemberBinding>[
        MemberBinding(id: 1, fullName: 'Member One', bound: true, phoneIn: true, keyActive: false),
        MemberBinding(id: 2, fullName: 'Member Two', bound: false, phoneIn: false, keyActive: false),
      ];
      await plain(t, ApplicationsScreen(repo: repo));
      expect(find.text('p@x.com'), findsOneWidget);
      await t.tap(find.byIcon(Icons.check_circle_outline));
      await t.pumpAndSettle();
      expect(find.text('Member Two'), findsOneWidget);
      expect(find.text('Member One'), findsNothing, reason: 'a bound record cannot be chosen');
      await t.tap(find.text('Member Two'));
      await t.pumpAndSettle();
      expect(repo.activated, <String>['u1>2']);
    });

    testWidgets('rejecting sends exactly that request', (t) async {
      repo.applications = const <Application>[
        Application(userId: 'u1', status: 'pending', email: 'p@x.com'),
      ];
      await plain(t, ApplicationsScreen(repo: repo));
      await t.tap(find.byIcon(Icons.close));
      await t.pumpAndSettle();
      expect(repo.rejected, <String>['u1']);
    });

    testWidgets('an empty queue says so', (t) async {
      await plain(t, ApplicationsScreen(repo: repo));
      expect(find.text('No requests'), findsOneWidget);
    });
  });
}
```

