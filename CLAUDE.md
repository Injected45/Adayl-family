# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A Flutter app on Supabase for a Libyan family association (جمعية العدايل): a
register of عدايل, monthly subscription receivables, FIFO payment collection
with a prepaid wallet, a treasury ledger with money going OUT as well as in
(نظام الصرف), and an append-only audit trail. **Arabic, right-to-left, forced
locale.** The Flutter project lives in `app/`; the database lives in `supabase/`.

## The عديل is the unit, and the family is gone

Every عديل is billed in his own right, for the same monthly fee, and **age
decides nothing**. There is one `adeels` table where there were `families` +
`members`, one `member_fee` where there were `father_fee` + `son_fee`, and
membership status (نشط / موقوف / متوفى) is the ONLY thing that gates a charge.

What that removed, deliberately and completely:

- the `member_kind` enum, the one-father-per-family index, and the father/sons
  shape of `save_family` (now `save_adeel`, one row per call);
- **the national ID, everywhere** — and with it rule 10's uniqueness half.
  `adeels` now has **no natural key**: nothing refuses a second row for a person
  already on the register, and a duplicate is billed the monthly fee a second
  time. `adeel_code` is GENERATED from the identity, so it does not close that.
  `supabase/tests/30_rules.sql` asserts the duplicate is accepted rather than
  leaving it to be discovered; if a UNIQUE constraint is ever added back
  (`subscription_no` is the ready candidate), that check is the one that fails
  and tells you the guarantee returned;
- `receivable_lines` — a receivable bills one man for one month, so the rate IS
  the total and a line table would always hold exactly one row;
- `eligibility_age` and `warning_months`, and with them the whole
  مستحق / قريب من السن / غير مستحق concept: the eligibility badge, the
  "approaching age" dashboard panel, and the age alert.

`index.html` at the repo root is the original single-file React/localStorage
prototype, kept unmodified. It is **no longer the parity oracle for billing** —
it still encodes father/son fees and the age gate, which the association
abandoned. It remains useful for the rules that did not change (FIFO collection,
cancellation, the treasury, the audit trail); for anything about who is charged
and how much, this file and `supabase/tests/` are the source of truth.

## The one architectural fact everything follows from

**There is no server.** The app talks to Supabase directly. The anon/publishable
key ships inside the APK and the web bundle — it is public by design, not a secret,
and cannot be made one. Therefore **every business rule, role check, and money
invariant is enforced inside PostgreSQL** (RLS policies, CHECK constraints,
triggers, generated columns, `SECURITY DEFINER` functions). Validation in Dart is
UX convenience and counts for nothing.

This dictates the data-access shape — do not deviate from it:

- **Reads** → direct PostgREST against `v_*` views (or `api_*` functions), gated by
  RLS on the caller's role. Never read a base table.
- **Writes** → only through the sixteen `SECURITY DEFINER` RPC functions below. The
  `authenticated` role holds no INSERT/UPDATE/DELETE on any table and no table has a
  write policy, because a payment is not one row — registering it inserts a payment,
  N allocations, N receivable updates, and a cash movement, all-or-nothing. A
  function body is one transaction; a PostgREST call is not.

  The sixteen RPCs (in `supabase/migrations/…_rpc.sql`, and `…_chat.sql` for the
  last two): `register_payment`, `cancel_payment`, `generate_period`,
  `auto_close_periods`, `save_adeel`, `delete_adeel`, `update_settings`,
  `set_user_access`, `purge_financial_data`, `purge_all_data`,
  `issue_adeel_code`, `redeem_adeel_code`, `register_disbursement`,
  `cancel_disbursement`, `send_chat_message`, `delete_chat_message`.
  (`write_audit`, `settle_from_credit` and `members_held` exist but are called by
  triggers, by other RPCs, or from inside a view — never by the client;
  `in_association` IS granted, because an RLS policy calls it.)
  `20260811091200_function_lockdown.sql` holds the allow-list and asserts it is
  EXACT — a function added without being listed there is unreachable, and one
  listed but ungranted fails the migration.

  **Closing a month is a one-way, in-order act (rule 15).** `generate_period`
  raises one receivable per نشط عديل and then records the month in
  `closed_periods`. Three refusals guard it, all `RUL15`: **15c** the month must
  fall between `system_start` and **this** month (the future and the pre-history
  are both out); **15a** it must not already be closed; **15b** no earlier month
  may still be open.

  ⚠ **15c USED TO REQUIRE THE MONTH TO HAVE ENDED, and that was wrong for this
  association.** The اشتراك is not earned across a month, it is DUE at its
  start — the منظومة this replaced raised سبتمبر on 6 September and four men had
  paid it before the month was half over. So every September the treasurer
  opened الإقفال, found أغسطس as the newest month, and had no way to record a
  charge whose money was already in the safe: «موجود امامي الا اخر اقفال شهر
  اغسطس». `PATCH_20260911` turned `>=` into `>`: a month is closable **on its
  first day**, and only the NEXT month is refused (`PERIOD_IN_THE_FUTURE`).

  ⚠ **FOUR functions answer "which month?", and changing one is worse than
  changing none** — a button that refuses what the RPC accepts reads as a broken
  app. `generate_period` is the rule; `api_closable_periods` is what the screen
  paints; `auto_close_periods` is «أقفل كل ما فات»; and `api_dashboard` no
  longer computes the month from the calendar at all — it asks the same question
  the picker asks, the earliest month still open, so the two cannot disagree
  again.

  `closed_periods` is a table rather than an inference from the receivables
  because a month that bills nobody — every عديل موقوف, or the register still
  empty — raises zero rows. Read "closed" off the charges and that month looks
  permanently open, and 15b then blocks every month after it forever.

  `api_closable_periods()` returns each month with `closed` and `selectable`,
  where `selectable` is true for at most one row: the earliest open month. The
  Dart picker only paints those flags — recomputing 15b client-side would be a
  second implementation of a money rule, free to disagree with the one that
  actually decides.

  ⚠ **At most one, and often NONE** — `selectable` is `coalesce(…, false)` for
  that reason. Once the current month became closable, «every month closed»
  stopped being a rare end-state and became the ORDINARY condition for most of
  each month. The bare comparison yielded SQL NULL there; Dart's
  `json['selectable'] == true` survived it, which is exactly why it would have
  gone unnoticed until a second client read the field.

  `delete_adeel` is the escape hatch for a mistyped entry: it refuses the moment
  he has any receivable or payment, because a receipt must never point at
  nobody. Retiring someone with a ledger is a status change, not a deletion.

  The two purges are the other way to hard-delete anything. Both are admin-only,
  both TRUNCATE with `RESTART IDENTITY`, and each refuses without its own typed
  phrase from `PurgeWire` — `مسح نهائي` and `مسح كل البيانات`. Neither phrase
  satisfies the other function, which is the entire reason there are two rather
  than one with a flag, and `supabase/tests/70_purge.sql` asserts that in both
  directions.

  - `purge_financial_data` takes the seven financial tables (receivables,
    payments, payment_allocations, cash_movements, **disbursements**,
    `closed_periods` **and audit_log**) and leaves adeels, settings and
    profiles standing. `closed_periods` has to go with them: leave it and every
    month is still marked closed while no receivable exists for it, so rule 15a
    refuses to re-raise any of them and the wiped ledger can never be rebuilt.
    Money OUT has to go too — leave the vouchers and رصيد الجمعية becomes
    `0 − Σ disbursements`, so every later voucher is refused for a reason
    nobody was told.
  - `purge_all_data` is a strict SUPERSET: those seven, plus `chat_messages`
    and `adeels`. It cannot be narrower — every receivable and receipt
    references an عديل `ON DELETE RESTRICT`, so the register cannot go while a
    receipt survives. Settings and staff profiles still survive; wiping staff
    profiles would strand the association outside its own app.

    Order matters inside it: the TRUNCATE runs BEFORE the profile delete,
    because `receivables.created_by` references profiles `ON DELETE SET NULL`
    and that SET NULL is an UPDATE the rule-5 snapshot trigger rejects.

    ⚠ **AND IT BACKFILLS THE PROFILES IT JUST DELETED** — the last thing it
    does before dropping the register. It did not, and on 2026-08-20 that
    locked every عديل out of the portal permanently. A profile is created by
    `trg_auth_user_created`, which fires `AFTER INSERT ON auth.users` and on
    nothing else; signing in INSERTS NOTHING, because the account has existed
    since the first time. So the one event that creates a profile had already
    happened, once, and could never happen again — the member signed in
    successfully and was told «لا يوجد سجل لهذا الحساب … لن تنجح المحاولة مرة
    أخرى», which was true. `PATCH_20260820e_purge_keeps_signin.sql` re-inserts a
    blank `viewer`/`pending` row for every `auth.users` account that has none,
    which is exactly what `20260811090100_profiles.sql` does after a reset and
    for exactly the same reason.

    ⚠ `assert_signin_intact()` DOES check for accounts with no profile — and
    only `RAISE WARNING`s, which is why the purge passed its own guards while
    stranding everyone. A warning in a dashboard is read by nobody.

  TRUNCATE rather than DELETE because it fires no `BEFORE DELETE` trigger, so
  the rule-9 guards never have to be disarmed and no code path can leave them
  off. Both are deliberate holes in rules 9 and 12: after either runs, nothing
  in the database records that it ran. Settings → منطقة الخطر is the only
  caller. `70_purge.sql` runs last because it erases the fixture.

  **The wallet — a member may pay AHEAD.** Rule 7 used to refuse both paying an
  عديل who owed nothing and paying more than he owed. Both are now allowed and
  the surplus is CREDIT. There is no wallet column, deliberately: the credit is
  the part of a payment the FIFO loop could not allocate —
  `Σ payments − Σ allocations` — so it is a view over rows that already exist
  and cannot drift from the money. Spending it means WRITING the missing
  allocation, which is also what puts a prepaid month into the statement beside
  the receipt that settled it. `settle_from_credit` is that spend, and
  `generate_period` calls it per عديل the instant it raises his receivable, so a
  man who paid a year ahead never sees the new month appear as a debt he already
  covered. What this RELAXES: a treasurer who means 500 and types 5000 is no
  longer stopped by the database — the audit entry names the surplus
  («منها 4500 رصيد مقدم») so it is visible afterwards rather than only in the
  arithmetic. What survives is that the amount must be positive and that every
  unit is either allocated or counted as credit.

  **Money OUT — نظام الصرف.** `disbursements` is where money leaves the
  treasury: `voucher_no` generated as `EXP-01`, admin-only (a rung above
  even financeManager), recorded directly with no approval queue, and reversed
  rather than deleted. A voucher takes one of TWO shapes and `ck_disb_shape`
  enforces both halves at once: `لمشترك` names a man on the register and may not
  be `فطور رمضان`; `جماعي` names nobody at all and may not be `مولود`. Both
  carry a وجه from a fixed six-value enum, because "how much went on each" is
  the only question that column exists to answer and free text turns
  عزاء / العزاء / مصاريف عزاء into three answers to it.

  Two rules make it safe, and they are the same rule read from each side.
  `register_disbursement` locks the settings row and refuses to pay out more
  than `Σ cash_movements − Σ disbursements`; `cancel_payment` takes the SAME
  lock FIRST and refuses a cancellation that would leave the fund holding less
  than what has already been spent, naming the value of vouchers to reverse
  first. Without the second, collect 100 → spend 100 → cancel the receipt leaves
  رصيد الجمعية at −100 silently, and every later disbursement is then refused
  for a reason nobody was told.

  ⚠ **A disbursement to an عديل is NOT a credit against his subscription.** It
  never touches receivables, payments or his wallet and never appears in his
  statement. The link exists so "how much aid went to this man" can be answered;
  treating it as a payment would let the association's charity cancel its own
  dues. And it is a SEPARATE table rather than a signed row in `cash_movements`,
  because that table is the mirror of an approved payment — rule 8 gives it one
  row per payment, `uq_cash_payment` forbids a duplicate, its `adeel_id` is NOT
  NULL and the عديل portal reads it as "my receipts". Forcing an outflow in
  would mean a nullable `payment_id`, a widened unique constraint, a sign on
  every existing SUM and an RLS policy that must start distinguishing
  directions — on the one table the working collection path depends on.

  An عديل reads **his own vouchers and nobody else's**. Two policies, ORed by
  Postgres and each readable alone: `read_disbursements` (staff, every row) and
  `read_own_disbursements` (`payee_adeel_id = my_adeel_id()`). A COLLECTIVE
  voucher carries no payee, so `NULL = my_adeel_id()` is NULL and it belongs to
  nobody — فطور رمضان appears under no individual, only in the totals. He also
  sees the association's aggregates through `api_association_finance()`, which
  is `SECURITY DEFINER` on purpose: pointing the portal at `v_cash_summary`
  (SECURITY INVOKER) would have shown him HIS OWN figures under headings that
  say "the association's", which is not a leak but something worse — a wrong
  answer with nothing on screen to doubt.

  **`api_adeel_aid(bigint)` — what the association GAVE one man**, and the rule
  it exists to protect: **الجمعية خيرية, so aid is NOT deducted from what he
  owes.** A man given something for a bereavement still owes that month's fee.
  That is structural rather than a display choice — a voucher writes no
  receivable, no payment and no allocation, and `api_adeel_statement` merges
  exactly those two tables, so aid cannot reach a statement however any screen
  is written. What was missing was the ANSWER to "so where IS it recorded", and
  this is it: a lifetime total, a breakdown by occasion and by year, and the
  vouchers beneath them. SECURITY INVOKER, so staff read any man's and an عديل
  reads only his own; asking about someone else returns an empty answer rather
  than a refusal, so no id is confirmed to exist.

  Its breakdowns list only the occasions he actually received something under —
  unlike `v_expense_by_category`, which lists every heading including the empty
  ones. The difference is the question: "the association spent nothing on فرح
  this year" is an answer; "he was never given anything for a wedding" is not
  one he is missing.

  It returns the vouchers as a **LEDGER: oldest first, each line carrying the
  total so far.** «صُرف له 100 مولود، ثم بعد أشهر 500 فرح» reads 100 then 600.
  That column is a window function — `sum(amount) FILTER (WHERE status <> 'ملغي')
  OVER (ORDER BY spent_at, id)` — for the same reason the statement's running
  balance is one: money is text end to end precisely so nothing accumulates it
  in Dart. FILTER rather than WHERE is what keeps a reversed voucher LISTED
  (rule 9) while leaving its running total identical to the line above, which is
  what a ledger shows for an entry that was reversed.

  In Dart it is a SEPARATE SCREEN (`features/finance/presentation/adeel_aid_screen.dart`)
  reached at `/adeels/:id/aid` by staff and by an imperative `Navigator.push`
  from the portal — the route guard pins a portal account to `/my-dues`, and a
  push changes no location for it to redirect. One screen, `mine` switching only
  the voice. It is not a panel on the detail page and not part of the portal's
  balance hero, because the place this rule would actually be broken is a layout
  that puts «ما صُرف له» beside «ما عليه» and invites the eye to subtract; both
  entry points print the rule in words above the figures. The search box filters
  rows and never sums — the running-total column goes on belonging to the whole
  history, and the panel says how many rows are showing so a jumping balance
  reads as a filter rather than a fault.

  **`api_aid_others(bigint)` — «أسلاف للغير», and it is the COLLECTIVE spending,
  not other members' aid.** An earlier draft opened every voucher to every
  member, by name; the association looked at it and chose otherwise, so
  `read_all_disbursements_adeel` is DROPPED and `read_collective_disbursements`
  — `payee_adeel_id IS NULL AND my_adeel_id() IS NOT NULL` — replaces it.

  That is the better rule and not merely the narrower one. A row naming a man
  who was given something for a bereavement is the most private fact this
  system holds; a row saying 400 went on فطور رمضان names nobody and answers
  what a member actually asks — «أين يذهب مالي».

  ⚠ The clause is `payee_adeel_id IS NULL`, NOT `kind = 'جماعي'`, and the two
  are equivalent only because `ck_disb_shape` makes them so. The policy guards
  against a NAME being read, so it is written against the column that holds the
  name — which stays correct if a third kind is ever added.

  **`api_member_value(bigint)` — «الجدوى»:** what he paid, what he received,
  and where the fund stands. SECURITY DEFINER, because an عديل's RLS on
  `cash_movements` is `adeel_id = my_adeel_id()` — a SECURITY INVOKER version
  would hand him HIS OWN figures under headings that say «the association's»,
  which is not a leak but a wrong answer with nothing on screen to doubt. The
  scoping is therefore written in the first statement of the body: he may ask
  about himself, staff may ask about anyone, everyone else is refused. It
  returns no name, no receipt and no row.

  **اشتراكٌ يختلف باختلاف الشهر — «ماعدا».** `association_settings.fee_exceptions`
  is a jsonb map «`"01"`: `"200"`», and `generate_period` looks the month up
  before it raises anything: `coalesce(nullif(fee_exceptions ->> substr(period,
  6, 2), '')::numeric, member_fee)`.

  ⚠ CALENDAR MONTH, NOT PERIOD. «January is 200», not «January 2026 is 200» —
  so an entry holds every year until it is removed, and the December somebody
  forgot to set again cannot bill the wrong figure. `substr(period, 6, 2)` is
  why the key must be `01`..`12`: «1» would never match and the month would
  quietly bill the standard fee, which for a money rule is the worst failure
  available. `ck_settings_fee_exceptions` refuses anything else, through the
  IMMUTABLE helper `fee_exceptions_ok(jsonb)` — a CHECK cannot contain a
  subquery or walk a jsonb object, so the walk lives in a function.

  ⚠ And the zero-fee shortcut reads the MONTH's fee, not `member_fee`. A month
  whose exception is 200 is billed even if the standard fee is zero.

  **التاريخ من ساعة الخادم — no client may propose one.** `disb_stamp_time()`
  and `pay_stamp_time()` are BEFORE INSERT triggers that assign
  `NEW.spent_at := now()` / `NEW.paid_at := now()`, and refuse any later UPDATE
  of the column.

  ⚠ A STAMP, NOT A REFUSAL, and the difference is the whole rule. The first
  version REFUSED a future date, which left a PAST one accepted — a mistyped
  year, a phone a week behind, or a voucher pushed back into a closed month all
  still went through. A stamp removes the value from the client's hands
  entirely: `register_disbursement` still takes `p_spent_at`, and it is now
  INERT.

  ⚠ `now()` is the Supabase server's clock, which no handset can reach. That is
  the point: the picker in the voucher form defaulted to the DEVICE clock, and
  a device clock is a setting — which is how a voucher came to be dated
  tomorrow, sorted to the bottom of an oldest-first ledger, and was reported as
  money that had gone missing.

  ⚠ The cost is real and was accepted deliberately: **back-dating is gone, for
  everyone, including honestly.** A voucher that left the treasury on Tuesday
  and is entered on Thursday is dated Thursday. The same rule cannot refuse a
  wrong date and accept a right one it has no way to tell apart.

  ⚠ AND THE DISPLAY SIDE IS HALF OF IT. `formatDate`/`formatDateTime`/
  `formatTime` render in **Africa/Tripoli**, not `toLocal()` — the device
  timezone is a setting too, and an instant stamped at 23:30 Tripoli reads as
  the NEXT day on a phone set to UTC+9. A fixed +02:00 is exact rather than
  approximate: Libya has observed no daylight saving since 2013. The shift is
  applied only when the wire carried a zone (`DateTime.isUtc`), because a bare
  `2026-08-21` from a `date` column parses as LOCAL midnight and shifting it
  would move the day by one.

  **مجلس العدايل — the first table BOTH ways in reach.** `chat_messages` is one
  room and everyone in the association is in it, staff and عدايل alike. Every
  other table in this schema belongs to exactly one audience; this one
  deliberately does not, and that is its whole design problem. `read_chat` calls
  `in_association()` — staff by `my_role()`, an عديل by `my_adeel_id()` — which
  is the single place that question is answered. It still refuses a pending
  applicant, a suspended account, and an عديل on a handset that has not claimed
  his code, because BOTH functions already require `status = 'approved'` and
  `my_adeel_id()` additionally requires the device to match.

  The failure modes are silent in both directions and that is why
  `supabase/tests/46_chat.sql` checks each from both sides: too narrow and an
  عديل sees an empty room with nothing saying why — which a naive
  `has_role('viewer')` policy would have produced, and which would pass every
  test written by someone holding a staff account; too wide and an outsider is
  sitting in the association's private conversation.

  ⚠ **The author's name is SNAPSHOT onto the row.** The obvious shape —
  `author_user_id` plus a join to `profiles` at read time — fails in the
  dangerous way: `v_chat_messages` is SECURITY INVOKER, an عديل's RLS on
  `profiles` shows him his own row only, so the join would return his name
  beside his messages and NULL beside everyone else's. With the name on the row,
  reading the room needs no access to the register or the staff list at all.

  ⚠ **الجرس — a sound on arrival, and the three rules that keep it worth
  having.** `ChatChime` (`features/chat/data/chat_chime.dart`) plays
  `assets/sounds/message_pop.wav` when the unread count RISES. It rides the
  count rather than the messages, so the sound can never disagree with the
  red badge beside it — «يظهر الصوت مع الايقونه الحمره وعدد الارقام».

  - **The first count never rings.** The bell's opening question is «how many
    were waiting before the app opened», which is almost never zero; ringing
    on it greets every launch with yesterday's messages and teaches the user
    the sound means nothing. `_seen` starts null and the first call only arms.
  - **Nothing rings while `chatScreenOpenProvider` is true** — WhatsApp's
    rule and the association's: «اذا فاتح الرسائل فتصل الرسائل بدون جرس». It
    is an EXPLICIT flag written by `ChatScreen`, not «is the count zero»: a
    message arriving while the room is open DOES raise the count for the
    instant before the screen marks it read, and inferring silence from the
    number would ring in exactly that window.
  - **A jump of three is one ring.** The poll returns a count, not arrivals.

  ⚠ **The flag is cleared in `dispose()` through a CAPTURED notifier**, never
  through `ref` — `ConsumerStatefulElement.read` asserts not-disposed, and
  reaching for it there throws, which aborts the rest of `dispose` and leaks
  every timer below it. Same reason `_reads` is captured.

  ⚠ **The WAV is OURS, synthesised, not Meta's.** The association asked for
  «نغمة مسنجر الفيسبوك»; that file is Meta's property and this repository is
  public, so shipping it would be redistributing it. The asset is built to the
  same shape — fast attack, upward pitch glide, short exponential tail, 200 ms.

  ⚠ **AND IT IS STILL NOT A NOTIFICATION.** Nothing rings while the app is
  closed, and nothing in Dart changes that: a background alert needs a push
  service and a server, and this app has neither. What exists is «the app is
  open, a message arrived, and you were told without watching the right
  screen».

  `ChatChime.play()` is `@visibleForTesting` rather than private, because
  playing needs a platform channel no test binding provides — so
  `test/chat_chime_test.dart` pins the DECISION, every branch that reaches the
  sound and every branch that must not.
  ⚠ **ONE SPEAKER, ONE LABEL.** A staff message used to print the account name
  in the speaker's colour AND a pill reading «الإدارة» beside it — the same
  speaker named twice on one line. The account name now sits INSIDE the pill
  and «الإدارة» is gone: the pill is what says «the association is speaking
  rather than a neighbour», so it answers both questions at once. A member's
  name stays plain text in his own colour, which is what makes the pill mean
  anything. `chat_test.dart` asserts it by the pill's FILL (`brandSoft`) and
  asserts the member is NOT wearing one — badge everybody and you have marked
  nobody.

  The inbox stamp is `formatDayStamp`: the clock for today, «أمس», then the
  date — Tripoli's day on both ends, because a handset on UTC+9 would call
  23:30 last night «today» while the sender's screen says «أمس».

  ⚠ **THE POLL COULD DIE WHILE THE SCREEN STAYED OPEN, and that is what
  «تستوجب خروج ودخول» meant.** Riverpod re-runs `build()` on the SAME notifier
  after an invalidate, calling the previous build's `onDispose` first — which
  cancelled the Timer and left the FIELD holding the dead one, so `_restartAt`
  saw a timer of the right length and declined to make another. Everything
  else went on working (the bell counted, sending called `_reload()`
  directly), so only messages ARRIVING stopped, which reads as «slow» rather
  than as broken. `_stop()` cancels AND nulls; `build()` calls it first.

  ⚠ **And the adaptive cadence had never once run.** The commonest tick
  returns an empty tail and that path returned before counting the silence, so
  `_quietTicks` never advanced and every open room sat on the one-second tier
  all day. Now the demotion bites, and `idle` is **3s** rather than the 6s
  that was only ever theoretical. `test/chat_poll_test.dart` drives the REAL
  controller — every other chat test overrides `chatProvider` wholesale, which
  is why nothing had ever exercised its timer.

  ⚠ **`chatThreadsProvider` had no clock at all** — the room polled and the
  badges polled, but the INBOX LIST did not, so a member writing for the FIRST
  time created a conversation that was not on screen, and no badge can appear
  beside a row that does not exist. It now rides the bell, like
  `threadUnread` and `roomUnread`: **one clock, four answers**, which is also
  why they can never disagree about when they last looked. The bell went
  10s → 4s → **2s**, because it is no longer answering «is there a badge» but
  «هل وصلتني رسالة» — and the red badge was reported slow in its own right.
  Keep its query one capped column with no bodies: that is the only reason 2s
  is affordable, and the moment it fetches rows the number is wrong.

  ⚠ **AND THE ROOM'S CADENCE WAS RETUNED AGAINST WHAT THE TICK COSTS, not by
  turning a dial.** Four ticks in five ask only for ids above the newest — a few
  bytes — and the fifth re-reads forty rows WITH bodies to catch a deletion. So
  the fast tier was never the expense. `live` 1s → **600 ms**, `idle` 3s →
  **1.5 s**, `liveFor` 40s → **90 s**, and `sweepEvery` 5 → **8** so the sweep
  still fires about every five seconds rather than every three.

  ⚠ **`sweepEvery` COUNTS TICKS, so speeding the clock speeds the sweep with
  it** — the one cost the whole scheme exists to control, raised with nothing in
  the diff to show it. `chat_cadence_test.dart` now pins the PRODUCT
  (`sweepEvery × live` ≈ 5 s) rather than the count; the old test multiplied by
  `inSeconds`, which is **0** for a 600 ms duration, so it would have passed the
  regression while appearing to guard against it.

  ⚠ **And the demotion was penalising exactly the wrong message.** It fires
  after a silence, so the message it delayed was the FIRST ONE AFTER A PAUSE —
  precisely the one somebody is waiting for. A conversation is not slow because
  its fifth reply took a second; it is slow because the first took three. The
  battery saving was also unreal: this screen only exists while somebody is
  LOOKING at it, so the display is lit, and a lit display dwarfs one small
  request per second. The pocket is where battery is decided, and there the
  background heartbeat's ten seconds is what runs.
  ⚠ **It polls, and `postgres_changes` is still forbidden.** `my_adeel_id()`
  reads the `x-device-id` REQUEST HEADER and a websocket carries no headers, so
  a row-level subscription evaluated for a portal member matches no policy and
  delivers him nothing. Staff would see messages appear live while every عديل
  sat on a screen that never moved — invisible to anyone testing with a staff
  account. Every read stays `id > lastSeen` over PostgREST, which behaves
  identically for both kinds of account.

  ⚠ **BUT THERE IS NOW A DOORBELL, AND IT IS NOT THE SAME THING.**
  `core/realtime/doorbell.dart` broadcasts the word «something happened» —
  `Ring.chat` or `Ring.call`, and **nothing else**: no text, no sender, no id.
  Whoever hears it runs the same authenticated REST read he would have run
  anyway, just sooner, so **RLS decides everything exactly as before and not one
  table policy changed**. Polling stays underneath: worst case is the app is as
  fast as it was, which is why nothing retries, reports, or blocks on it.

  ⚠ **THE CHANNEL IS PRIVATE, AND THAT IS ONLY POSSIBLE BECAUSE OF WHAT IT DOES
  NOT CARRY.** The device lock answers «which handset?» — worth asking of a
  man's dues. A doorbell hands over nothing that deserves it, so its policy
  (`PATCH_20260822g`) asks only «is this account in the association?», which is
  answerable from `auth.uid()` alone: approved, and admin **or** bound to an
  عديل. Deliberately NOT `in_association()` — that calls `my_adeel_id()`, needs
  the header, and would shut out every عديل while staff heard the bell.

  ⚠ **AND IT MUST NEVER BE A DEPENDENCY, WHICH IS A CODE RULE NOT A SENTIMENT.**
  `Doorbell` takes a `SupabaseClient Function()`, not a client: taking the
  client made CONSTRUCTING it need a configured Supabase, so
  `ref.read(doorbellProvider)` inside `ChatController.build()` threw «Supabase
  is not configured» and took the whole room down. `doorbell_test.dart` pins
  every entry point against a client that throws.

  ⚠ **`eventsPerSecond` IS INERT — do not put it back.** It was 1, it was raised
  to 10 «so a burst is never dropped», and that reasoning was wrong: this client
  declares the field and reads it nowhere, and the analyzer deprecates it with
  «this option will be ignored». It is now absent, and a test keeps it absent —
  an inert setting with a confident comment beside it costs the next person an
  evening.

  Deletion EMPTIES the text rather than flagging it: no policy would ever return
  it, so keeping it protects nobody. The ROW survives as a tombstone, and the
  ACT — who removed whose message — goes to the audit trail. Sending writes no
  audit entry, because rule 12 exists so a FIGURE can be reconstructed and a
  room of conversation would bury the money it was built for. Author or admin
  only; `financeManager` is deliberately not enough, for the same reason الصرف
  sits a rung above finance.

  `chat_messages` is in `purge_all_data` and NOT in `purge_financial_data`.
  That is forced rather than chosen: it references `adeels`, and Postgres
  refuses to TRUNCATE a table a survivor points at — so omitting it would make
  the wider purge FAIL, not merely leave messages behind.

  In Dart it is `features/chat/`, and `/chat` is the ONE association route a
  portal account may occupy. `portalMayOpen()` in `core/router/destinations.dart`
  is that rule, extracted as a named function precisely so it can be asserted
  without a router, a widget tree and a live session — `app/test/chat_test.dart`
  pins the set at two.
- **Money is text end to end.** Postgres serialises `numeric` as a bare JSON number
  and `dart:convert` decodes that to `double`. Every view casts amounts to text, and
  every RPC amount is sent from Dart as a `String` (not a number). Putting a treasury
  on binary floating point is the bug this prevents.

## Four custom lints enforce the invariants the Dart analyzer can't

Run all four from `app/`; they exit non-zero on violation and are part of the
build gate.

- **`dart run tool/supabase_lint.dart`** — fails if Dart reads a base table (money
  would come back as `double`) or writes through PostgREST (`.insert/.update/.delete`
  instead of an RPC). The base-table list and the RPC-that-replaces-each-write map
  live at the top of the tool.
- **`dart run tool/rtl_lint.dart`** — fails on physical left/right layout
  (`EdgeInsets.only(left:)`, `Alignment.centerLeft`, `TextAlign.left`, etc. — use the
  `Directional`/`start`/`end` variants) and on Arabic string literals in widget code.
- **`dart run tool/patch_lint.dart`** — reads every `supabase/PATCH_*.sql` and
  refuses six things, each of which had been checked BY HAND once per patch and
  was therefore going to be skipped on the evening it mattered:
  **a date in the filename that has not happened**; a missing or duplicated
  `BEGIN;`/`COMMIT;`; an unbalanced `$`; a `public.` table that does not
  exist (`settings` for `association_settings` was written once and would have
  aborted on the first statement); a `DO $` sweep with a `CREATE`
  after it; and a patch that does not call all four `assert_*` guards.
  It then sweeps EVERY `supabase/*.sql` for a date that has not happened, in
  both forms this repo writes them — `PATCH_YYYYMMDD` and `PATCH DD/MM`.

  ⚠ **That last sweep is there because the first version had only the
  filename rule, and the very next file handed over — WHICH_STATE.sql — was
  still printing «PATCH 22/08 … 24/08» in its rows and its verdict.** The
  files had been renamed; the labels inside them had not. A rule that guards
  the name and not the text catches the tidy half of a mistake and then
  reports success, which is worse than not checking at all.

  ⚠ **The date rule is the reason it exists.** Four patches were numbered as a
  SEQUENCE and dressed as dates — 22, 23, 24 — while the calendar said the
  20th, on the very day spent making a voucher's date impossible to get wrong.
  They were RENAMED to their true dates rather than exempted: this lint keeps
  no allow-list, because the moment one exists the list is the real rule and
  the check is decoration.

- **`dart run tool/rpc_lint.dart`** — reads every `.rpc()` in `lib/` and the
  argument names of every `CREATE FUNCTION` in `supabase/`, and fails when a
  call cannot REACH its function.

  ⚠ **PostgREST resolves a function by its name AND the set of named parameters
  it was handed.** Send `p_adeel_ids` to a function whose argument is `p_ids`
  and it does not call it with an argument missing — it answers **PGRST202,
  «function not found»**, indistinguishable from a patch that was never run.
  Nothing else here could see that: `flutter analyze` sees a map of strings,
  every widget test fakes the repository so no test has ever sent a real
  parameter name, `supabase_lint` asks only WHERE a write goes, and the SQL
  suites call the functions from psql where argument names are optional. The
  one layer that would notice is a handset — which is how the `WHERE`-less
  DELETE reached the association on 16/09.

  ⚠ It reads DROP and CREATE **in source order**: a patch that changes a
  signature writes `DROP` then `CREATE` in one file, and applying every CREATE
  first reported `api_adeel_statement` — live and working — as missing. It also
  follows `params: someMap` to the map's declaration, and counts a key written
  `if (x != null) 'p_to':` as one the call MIGHT send but cannot be relied on
  for an argument that has no DEFAULT.

  It is a NAME check, not a type check: it proves a call can reach a function,
  not that Postgres will like the value.

**Arabic strings have exactly two homes.** User-facing text → `app/lib/l10n/app_ar.arb`
(the ARB template; `en` is the translation). Arabic *wire values* the DB stores
(statuses, payment methods, relations) → `app/lib/core/domain/wire_values.dart`, the
only file exempt from the Arabic-literal lint. Never inline an Arabic literal
elsewhere.

**And `test/design_system_test.dart` is a third lint wearing a test's clothes.**
It scans `lib/features` and fails the build on a gradient or a `boxShadow`, and
it asserts every colour pairing against WCAG AA rather than trusting the eye.
Two rules there are easy to trip and worth knowing before you add a screen:

- ⚠ **Every `DropdownButtonFormField` must pass `dropdownColor:`.** A dropdown
  paints its menu with `dropdownColor ?? Theme.of(context).canvasColor`, and
  this app sets `canvasColor` fully TRANSPARENT so `AppBackground` shows through
  every Material surface — right for the app, catastrophic for a menu, which
  then prints its options on top of the fields beneath it. `GlassColors.menu` is
  the only fully opaque surface in the theme, and it exists for this. No theme
  slot fixes it centrally: `DropdownMenuThemeData` governs the M3 `DropdownMenu`
  widget, not this one.
- **`AppColors.month` — a month is blue, on every screen.** «تعمم عرض اللون
  الازرق على الاشهر اينما كانت وفي اي شاشه». It is an ALIAS of `info`, not a
  seventh accent: `info` is already contrast-proved against every surface, and
  one more hue would compete with الدين and المدفوع on the same card.

  ⚠ **`test/month_colour_test.dart` enforces it by reading the source**, the
  way the RTL and base-table lints do — it scans `lib/features/**/presentation`
  for `formatPeriodMonth(`, `monthName(` and `periodLabel`, and fails naming
  the file and line unless `AppColors.month` sits within twenty lines. Painting
  the months that exist today is an afternoon that decays the moment a tenth
  screen prints one — and it decays SILENTLY, because a month in the wrong
  colour still looks like a month.

  ⚠ Two exceptions, both written into the rule rather than around it: the
  «الجدوى» chart axis (`formatMonthShort`) stays muted because `info` is
  ALREADY the «دفعتَ» series there and a blue axis would read as belonging to
  that series; and the closing picker is blue only on the row that is
  `selectable`, because grey is what says «not this one» and painting every
  row blue would make rule 15b invisible. `domain/` and `data/` are out of
  scope: a model declaring `final String periodLabel` carries a month, it does
  not print one.

  Alongside it, `LabelledValue` gained `centred` — OPT-IN, because
  `officials_screen` and the payment sheet print NAMES through the same widget
  and a column of centred Libyan names is a list nobody can scan. It is on in
  the الاشتراكات tile only, where three short figures sit under three short
  headings; that tile also dropped the «د.ل» suffix, which rode on one value in
  three. **The unit is named once under the summary — that is why no figure
  carries it.**
- ⚠ **A FILLED BUTTON IS FULL WIDTH IN THIS THEME, so one inside a `Row`
  ASSERTS.** `filledButtonTheme` and `outlinedButtonTheme` both set
  `minimumSize: Size.fromHeight(52)`, which is `Size(double.infinity, 52)` —
  right for the column of actions every form ends with, fatal in a row.

  ⚠ It reached the association-facing build once, in the incoming-call banner
  — and that banner lives in `AppScaffold`, so the assert would have taken
  down **whatever screen the user was on** the instant the first call rang.
  Nothing in the suite would have caught it: no screen renders a call until
  one arrives. `test/call_ui_smoke_test.dart` is what caught it, by building
  the banner at a real phone width (411), and it is the reason that test
  exists at all.

  In a row, use `IconButton` (finite `minimumSize`) or wrap in `Expanded` —
  `ice_check_sheet` does the second, the banner does the first.

- ⚠ **AND THE BANNER NOW LIVES ABOVE THE NAVIGATOR, so `Overlay` and `Scaffold`
  are NOT above it.** `IncomingCallBanner` moved out of `AppScaffold` into
  `MaterialApp.builder`, because the عديل portal is deliberately not an
  `AppScaffold` — so on the one screen a member sits on there was no banner and,
  the provider being auto-disposed with nothing watching it, **no call poll at
  all**. Ringing him did nothing until he wandered into المجلس.

  ⚠ **The move cost its buttons their `tooltip:`.** `Tooltip` requires an
  `Overlay` ancestor and the Overlay lives inside the Navigator — BELOW the
  builder. A tooltip there throws «No Overlay widget found» the instant a call
  rings, on whatever screen the man is on, and takes the app down with it. They
  carry `Semantics(label:)` instead, which reaches TalkBack and needs nothing
  above it. `test/call_banner_root_test.dart` mounts the REAL root shape —
  banner over Navigator, no Scaffold — and is what caught it; the older
  `call_ui_smoke_test` puts the banner inside a `Scaffold`, so it passed
  throughout.

  ⚠ **Anything added to that banner inherits the constraint**: no `Tooltip`, no
  `showDialog` from build, nothing that resolves an `Overlay` or a `Material`
  ancestor. And it must occupy zero height when silent — it sits above `/login`
  and `/pending` too, and a few reserved pixels would push every screen down
  for ever.

- **«فحص مسار الاتصال»** (`features/call/data/ice_probe.dart`) answers on ONE
  phone the question that otherwise needs two: will a call reach somebody on
  a different network. It gathers ICE candidates against
  `association_settings.ice_servers` and reports host / srflx / relay.

  ⚠ **`relay` is the one that decides it.** Libyan carriers run
  carrier-grade NAT, so two subscribers on mobile data usually cannot reach
  each other whatever STUN says — the audio must travel through a TURN relay.
  No relay candidate means calls work on wifi and fail on mobile, which is
  the exact symptom that is otherwise impossible to name from inside the app.

  ⚠ It needs a **data channel** before gathering: a peer connection with no
  track and no channel has nothing to negotiate and produces NO candidates,
  so the probe would report total failure on a perfectly good network. A
  channel also needs no microphone permission, so the check runs before
  anyone has granted one.

- ⚠ **A VACANT OFFICIAL POST MUST SEND AN EMPTY NAME, EXPLICITLY.** The two
  officials in settings are a picker, not a text field — the name is a
  SNAPSHOT of the chosen عديل. Clearing the post used to send `adeelId: null`
  with the old name still attached (from `widget.initial`), and
  `update_settings` did `coalesce(p_patch ->> 'financeName', …)`, so the name
  of a man who held no post was written back on every save and `v_officials`
  went on offering him on the collection sheet — **through a full purge**,
  because both purges deliberately leave `association_settings` standing.

  Fixed on both sides (`PATCH_20260821h`): the client sends `''` for a vacant
  post, and the server no longer inherits a name it was not sent. An ABSENT
  key still means «leave it alone», which is why empty must be sent rather
  than omitted. `test/officials_vacancy_test.dart` pins it.

- **`AppColors.identityTone(id)`** gives every عديل a colour of his own, from
  the golden angle on the hue wheel — a fixed palette would repeat by the
  seventh man, and stepping by `360/n` would make consecutive ids neighbours and
  therefore indistinguishable, which is the opposite of the point. ⚠ Lightness
  is fixed at **0.24 and was MEASURED, not chosen**: HSL lightness is not
  perceptual, so an olive at 0.30 fails AA while a teal at 0.30 passes. The
  suite proves the ratio for two hundred ids.

## Code layout (app/lib)

Feature-first. Each feature under `features/<name>/` has `data/` (repository),
`domain/` (models), `presentation/` (screens + Riverpod providers).

- `features/auth` — Google + dev email/password sign-in, role/approval state.
- `features/directory` — the register (`adeels_screen`), an عديل's detail and
  form, receivables, statements, officials, and the portal.
- `features/finance` — payments, cash/treasury, and الصرف (money out).
  `payments_screen.dart` carries both tabs — التحصيل and الصرف, the latter with
  the voucher list and «الإنفاق حسب الوجه» — and `disbursement_sheet.dart` is
  the voucher form, whose fields switch on the kind and which carries **no date
  field at all** (see ساعة الخادم above). `adeel_aid_screen.dart` is «أسلافي»,
  `aid_others_screen.dart` is «أسلاف للغير», `member_value_screen.dart` is
  «الجدوى». `finance_repository.dart` is the canonical example of the
  read-via-view / write-via-RPC pattern.
- `features/oversight` — dashboard, reports, audit, settings, users.
  Settings carries «ماعدا» under the monthly fee, and منطقة الخطر.
- `features/chat` — مجلس العدايل. **THREE rooms, and the third is not a variant
  of the second.** `thread_adeel_id` NULL is المجلس; an id is that man's thread
  with **الإدارة**; and `peer_a`/`peer_b` — the two ids **sorted**, enforced by
  `ck_chat_shape` — is a conversation between **two عدايل**.

  ⚠ **THE ADMIN READS EVERY BOARD THREAD AND NOT ONE DIRECT THREAD.** The
  association was asked before a line was written and chose «خاصّة تماماً»
  (`PATCH_20260823a`), knowing the cost: he cannot moderate one, and
  `delete_chat_message` deliberately drops its admin exception for these rows —
  a moderation power that works blind would contradict the promise the read
  policy makes. Opposite rules, so opposite enum values in `_Room` rather than a
  flag: a flag is one `if` standing between a private conversation and the wrong
  inbox.

  ⚠ **THE PAIR IS CANONICAL BY CHECK, NOT BY CONVENTION.** Without `peer_a <
  peer_b`, (3,7) and (7,3) are two threads for the same two men — each seeing
  half the conversation, both sure the other is not replying. Sorting in the
  client would be a rule anybody could forget.

  ⚠ **AND THE المجلس CLAUSE HAD TO BE TIGHTENED TO `peer_a IS NULL`.** The old
  policy admitted `thread_adeel_id IS NULL` as «the general room» — and a direct
  message also has it NULL. Left alone, every private conversation in the
  association would have appeared in المجلس for everyone, **and looked like the
  feature working**. Proven by reverting it: the admin saw both private
  messages; with the fix, zero.

  ⚠ **`api_direct_threads()` is SECURITY DEFINER, and the first attempt was a
  view that came back EMPTY.** It joined `adeels` for the other man's name, and
  a member sees exactly one row there — his own — so the join dropped every
  thread and a man holding a live conversation was shown nothing. DEFINER opens
  no new door: `api_call_directory` already hands him every member's name so he
  can call them.

  ⚠ **`send_chat_message` gained a third argument and the two-argument overload
  was DROPPED.** PostgREST dispatches on the named parameters it is given, so
  both would be reachable and a client sending only `p_body`/`p_thread_adeel_id`
  would land on the old one — filing a private message into المجلس. Same trap as
  `redeem_adeel_code`.

  ⚠ **AND THE PATCH RESTATES `GRANT SELECT ON v_chat_messages`.** `CREATE OR
  REPLACE VIEW` keeps an ACL only while the view survives the statement; drop it
  for any reason and the replacement has none, and every member gets «permission
  denied» with the chat simply blank. Found by applying the patch to a database
  that had never held it — and `assert_views_security_invoker` checks the
  option, not the privilege, so nothing else would have caught it.
  `chat_repository.dart` is the read-via-view / write-via-RPC pattern again;
  `providers.dart` holds the poll and the note on why it is a poll and not
  Realtime, and `unread_bell.dart` the per-room unread counts.
- `features/call` — **الاتصال الصوتي**, in both chat rooms. WebRTC audio
  peer-to-peer, no media server and no third-party account: the whole
  handshake goes through `calls` / `call_signals` / `call_participants` and
  the poll the chat already runs.

  ⚠ **A MESH, AND THE ARITHMETIC IS WHY IT IS ALLOWED TO BE ONE.** Opus voice
  is ≈32 kbps, so five on a call is 128 kbps up — a phone carries that.
  Video is ~20× and is where «a group call needs an SFU» comes from;
  `docs/VOICE_CALLS.md` made that claim without separating the two and is
  marked superseded at the top. The cap lives in
  `association_settings.call_max_participants` (6), so tuning it is one
  UPDATE rather than a release.

  ⚠ **Who offers whom is arithmetic, not negotiation.** The larger
  participant id — the man who joined later — offers to every earlier seat.
  `peersToOfferTo` and `signalIsForMe` are lifted out of `CallSession` for
  exactly one reason: they are the two places a group call fails SILENTLY,
  and both failures look like a bad network. `test/call_mesh_test.dart` pins
  the property that matters — for any pair, exactly one offers.

  ⚠ **The signal carries a recipient, and it is NULLABLE.** With two people
  every signal on a call belongs to the other one; with four, C reading the
  offer A sent to B sets it as ITS remote description and the call collapses.
  NULL is a broadcast, which is what every stage-1 row is.

  ⚠ **THE FIRST REAL TWO-HANDSET CALL FOUND TWO BUGS, AND NEITHER WAS IN THE
  AUDIO.** Both were in what the database calls «live», and both are the same
  mistake read from two ends:

  - **`join_call` flipped «ترن» → «جارية» on ANY join** — including the
    caller's own, which happens the instant he raises the call because that
    is how he gets his seat id. So the call stopped ringing about a second
    after it was made, before the other handset's three-second poll had ever
    seen it, and the banner (which asks for a RINGING call) never appeared.
    **Answering is joining, and the caller is not answering himself** —
    `AND caller_user_id <> auth.uid()`.
  - **Nothing ever ended a «جارية» call whose people vanished.**
    `leave_call` closes one when the last man leaves PROPERLY; a handset that
    crashed or lost signal never calls it. And `start_call` RETURNS an
    existing live call rather than raising a new one — so ONE failed attempt
    poisoned the thread permanently: every later call joined a corpse and
    rang nobody. That is why it presented as «it never works» rather than
    «it sometimes fails».

  Both fixed in `PATCH_20260821i` with the twenty-second rule
  `v_call_participants` already used, applied in THREE places that must agree
  — the view, `start_call`'s liveness test, and the participant list. ⚠ And
  `start_call` reads the TABLE, not the view, so the patch also has to close
  the corpses already there; a fix that only changes future behaviour leaves
  a thread that can never place a call again.

  ⚠ **The banner now offers «جارية» as well as «ترن»**, so a man can join a
  group call five minutes in — المجلس is otherwise a call you can only catch
  in its first sixty seconds. That is safe ONLY because the view now ends an
  abandoned call; before, it would have offered a dead one for ever.

  ⚠ **Two expiries live in the VIEWS, so nothing has to RUN for them to be
  true.** `v_calls` reports a «ترن» older than 60s as «فائتة»;
  `v_call_participants` drops a seat unheard from for 20s. A handset that
  died mid-call cannot leave another one ringing, and cannot linger in
  anyone's participant list.

  ⚠ **المكالمة تحتاج اثنين — من أغلق، أغلق للجميع.** `leave_call` used to end
  the call only when the LAST seat emptied, which in a call of two is never the
  man who hangs up first: he pressed red, one seat remained, the call stayed
  «جارية», and the other handset showed a live call with nobody in it until he
  hung up too. Reported from a three-handset test in exactly those words —
  «تضل المكالمه مستمرة … ولا تختفي إلا بعد اغلاق الطرف الاخر».

  `PATCH_20260822f` ends a «جارية» call the moment **fewer than two** live seats
  remain. ⚠ It is a COUNT, not «whoever leaves ends it»: a group of four must
  keep going when two leave — المجلس is a room, not a pair — and the same clause
  answers both. ⚠ And «ترن» is excluded, because a ringing call has exactly one
  seat by definition; applying the rule there would hang up on every call the
  instant it was placed. `end_stale_calls()` closes a «جارية» whose seats have
  all gone quiet for the same twenty seconds, called from `start_call` rather
  than scheduled — the one moment it matters whether an old call is really alive
  is when somebody tries to place a new one.

  ⚠ **AND THE OTHER HALF WAS IN DART: nothing ever asked whether the call had
  ended.** `CallSession._tick` heartbeats, reads the participants and drains
  signals — and `phase` was set to `ended` in exactly one place, `close()`,
  which is the man who hangs up. For the other side the peer connection simply
  died while the sheet went on saying «جارية» **with a live microphone under
  it**. It now closes when the live seats drop below two, using the same count
  the server uses so the two can never disagree — and only after company has
  actually arrived, since a ringing caller is alone by definition.

  ⚠ **STUN/TURN live in `association_settings.ice_servers`, never in the**
  **APK.** The day a public TURN host stops answering, calls fail on mobile
  data and work on wifi — and the fix is one UPDATE, not a new APK on every
  handset. `permission_handler` was added and removed: it does not build
  against this project's Gradle and bought nothing, since `getUserMedia`
  raises the same dialog and a denial arrives as `CallPhase.micDenied`.

  ⚠ **Nothing rings while the app is CLOSED**, here or in the chat. That
  needs a push service and a server, and this project has neither.

  ⚠ **AND A RINGING CALL MADE NO SOUND AT ALL, for a reason worth keeping.**
  The banner appeared, a notification was posted, and the notification WAS the
  silence: a posted notification plays its channel sound once, for a fraction
  of a second, and Android may drop even that when it carries a
  `fullScreenIntent` — it expects the screen it takes over to do the ringing,
  and nothing was. «تري رنين فقط لا تسمع اي صوت». **A call is not an alert; it
  repeats until somebody answers.**

  `features/call/data/call_ringtone.dart` is what rings — `ringtone.wav` on
  `ReleaseMode.loop`, started from the same edge in `IncomingCall._notify` that
  posts the notification, and synthesised here for the same reason
  `message_pop.wav` is: this repo is public and the tone must be ours.
  ⚠ It **begins and ends at digital silence**, because a non-zero edge puts a
  click at the start of every repeat — `call_ringtone_test.dart` asserts that
  against the BYTES, and measures the tone by RMS over a window, never by one
  sample (a sine crosses zero twice per cycle, and the naive check reported a
  perfectly good file as silent). ⚠ `start()` is **idempotent**: the poll sees
  the same ringing call every three seconds, and restarting the loop each tick
  is a stutter rather than a ring. ⚠ And it takes `notificationRingtone` +
  `AndroidAudioFocus.gain`, unlike the chime — the ring volume is the slider a
  man raises when he wants to hear his phone, and a ring under music at equal
  level is a ring nobody hears.

  ⚠ It is silenced by `IncomingCall.decided(callId)`, called by the answer and
  decline buttons BEFORE their round trip — never inferred from the poll. The
  call stays «جارية» and stays returned for as long as anybody is on it, so
  waiting for the row to change would ring through the conversation.

  ⚠ **AND SILENCING ALONE WAS NOT ENOUGH — THE POLL UNDID IT.** Pressing ردّ
  runs: silence the tone → `await join_call()` (a round trip, one or two
  seconds on a Libyan connection) → `_open()` sets `activeCallProvider`. A tick
  landing in that gap sees a call that is still live and an `activeCallProvider`
  that is still null — the two conditions the tone waits for — so it started
  ringing again, on a call he had already answered, and re-posted the
  notification with it. On wifi the gap is short enough to miss; on mobile data
  it is the ordinary case.

  So `decided` takes the **call id** and `_notify` refuses to ring for it.
  ⚠ An id rather than a flag, because a handset-wide «he answered» would
  silence the NEXT call too — a phone that rings once and never again, worse
  than the bug it fixed. `call_answer_gap_test.dart` reproduces the window, and
  separately covers the reset in the `!live` branch, which the obvious test
  passes with or without.

  ⚠ **AND THE BACKGROUND NOTIFICATIONS HAD NEVER RUN — «مره يصل اشعار مره بتاخر
  وغير منتظم».** The cause was one missing line of XML.
  `flutter_foreground_task` declares **no `<service>` element in its own
  manifest**, only permissions. The app had both `FOREGROUND_SERVICE`
  permissions, the start call, a `TaskHandler` and a channel — and no service
  declaration. `startService()` failed on every call into a catch that only
  `debugPrint`s, so the service never ran once, and everything fell back to
  Dart `Timer`s in a **backgrounded Flutter engine**, which Android batches and
  delays. That is exactly «sometimes on time, sometimes minutes late».

  ⚠ **A caught exception with nowhere to be seen is a bug that reports itself
  as «sometimes slow».** `BackgroundService.running` now records whether the
  service actually started — asked again after `startService`, because it can
  return without throwing and leave nothing running. And
  `call_ringtone_test.dart` reads the manifest and fails without the
  declaration: a missing service is invisible to the analyzer, to a widget test
  and to the screen, and shows up only on a handset, only in the background,
  and only as «sometimes».

  ⚠ **The service now BEATS rather than idling.** `eventAction` was `nothing()`
  on the reasoning that holding the process open was enough for the main
  isolate's timers. Holding the process is real; a paused engine dispatching
  timers on schedule is not. `ForegroundTaskEventAction.repeat` is a **Kotlin
  coroutine inside the service** — a thread Android does go on scheduling — and
  it does no Supabase work at all: it sends a bare word to the main isolate
  through `sendDataToMain`, and `AutoRefresh._beat` pokes the two polls with the
  client and session that already exist. A second Supabase client in that
  isolate would mean two writers to the same refresh token in the keystore, and
  the loser is signed out with nothing to explain it. Ten seconds: six chances
  at a sixty-second ring, against a battery that would pay for five.

- `core/state` — `refreshAll(ref)` invalidates every provider in the app, and
  `auto_refresh.dart` calls it on a timer and on resume. ⚠ A provider added
  without being listed in `refreshAll` will serve stale data after a write and
  look like a database fault; `test/refresh_coverage_test.dart` is what catches
  that.
- `core/supabase` — client init, secure session storage (refresh token → keystore),
  error mapping (`SupabaseFailures.guard`).
- `core/router` — `go_router` with a single `redirect` guard re-run on every
  navigation, so a demotion/sign-out is applied immediately. `destinations.dart`
  defines routes + per-route `minimumRole`.

**State/routing:** `flutter_riverpod` (screens branch on `AsyncValue.when`) +
`go_router`. **Roles** form a hierarchy `admin ⊇ financeManager ⊇ treasurer ⊇ viewer`
(`features/auth/domain/app_user.dart`); unknown roles fall back to `viewer`. Hiding a
button is presentation — the same check is always re-enforced server-side.

**⚠ BUT ONLY `admin` REACHES ANY OF IT — بابان لا ثالث لهما.** The ladder above is
the *shape* the enum still has; the *door* is one rung wide. `my_role()` ends
`AND p.role = 'admin'`, so an approved `viewer`/`treasurer`/`financeManager`
matches no staff policy anywhere. Two kinds of account exist and no third:
**أدمن**, and **عديل بمفتاح من الأدمن**.

⚠ **THE RULE EXISTS BECAUSE A MEMBER OPENED THE ASSOCIATION APP.** He signed in
with Google, was never asked for a code, and landed inside under his own name.
Six accounts sat at `role=viewer, status=approved, adeel_id=NULL`, and `my_role()`
handed the role to any approved profile with no عديل binding — and `viewer` was
never «a visitor who sees nothing», it was the LOWEST STAFF RANK, with the
register and the treasury behind it. The root cause is that **`approved` meant
two different things**: «this person is who he says he is» and «this person is
staff». Two facts in one column, and nothing anywhere asked which was meant.

The fix is one clause in `my_role()` rather than an edit to thirty policies,
because every staff policy already goes through `has_role()` → `my_role()` — so a
policy written tomorrow inherits it. `PATCH_20260822d_two_doors.sql` also narrows
`set_user_access` to refuse any role but admin (a permission that silently grants
nothing is worse than one that is refused), gives an access code a **seven-day
expiry**, **counts and records every redemption attempt** in `code_attempts`
(five an hour, then refused — and every attempt counts, not only failures, since
counting failures alone tells a caller his last guess was right), and makes
`redeem_adeel_code`'s `p_device_id` **inert**: the handset comes from the
`x-device-id` header only, the same treatment `p_spent_at` got.

⚠ **`assert_two_doors_only()` is the guard that did not exist.** Every other
`assert_*` asks whether the PLUMBING is intact — grants, policies, sign-in,
callable functions — and all four passed on the day this happened. None asked
*is anybody standing inside who was never let in?* `WHICH_STATE.sql` reports the
same count as a row («غرباء في الداخل»), because it is data rather than schema
and no schema check can see it.

⚠ **AND ONE HOLE IS NOT IN THE DATABASE AT ALL.** `run_emulator.bat` carries the
password of a real approved admin, and this repo is public; the anon key is
public by design, so anyone who reads it can sign in to the live project **as
that admin**, with no app involved. Deleting the line does not help — it is in
git history. It closes by rotating the password or deleting the account, and by
nothing in code. What code *can* do is stop shipping the door: `devLoginEnabled`
is now `!kReleaseMode && bool.fromEnvironment('DEV_LOGIN')`, because a
`--dart-define` is set by whoever runs the build and is therefore configuration,
not a guard. `test/two_doors_test.dart` pins that by reading the source — the
value cannot be observed from a test, since a test binary is a debug build.

**The عديل portal is a second, disjoint way in.** An عديل signs in with Google,
types the access code an admin issued him, and thereafter sees his own record,
dues, receipts and statement — read-only, nothing of the association's. The
discriminator is `profiles.adeel_id`, deliberately a column rather than a new
`app_role` value (`ALTER TYPE … ADD VALUE` cannot be used in the transaction that
adds it, and the schema applies as one transaction).

The whole separation rests on one clause: **`my_role()` returns NULL once
`adeel_id` is set.** Every staff policy goes through `has_role()`, so an عديل is
excluded from all of them without any being edited; and `my_adeel_id()` is NULL
for staff, so they never match the عديل-scoped policies. Both directions are
asserted in `supabase/tests/45_adeel_portal.sql` — they are silent failure modes,
not visible ones.

**One عديل, one handset.** `profiles.device_id` holds a SHA-256 of the device's
platform id, and `my_adeel_id()` returns NULL unless it equals the
`x-device-id` request header — so the rule sits in the one function every
عديل-scoped policy already goes through, and a client talking to PostgREST
directly is refused by the same clause the app is. NULL is a REFUSAL, not a
pass: "released, not yet claimed" is what an account looks like the instant an
admin reissues a code, and reading it as a pass would make one click an unlock
for every device at once. `api_touch_login` claims an unclaimed device and
never replaces a held one; `api_me` reports `deviceLocked` so the wrong handset
is told why instead of shown an empty portal.

It is **not a MAC address** — Android has returned `02:00:00:00:00:00` to every
app since API 23 and randomises it per network since 10, and iOS never exposed
one. And a header is client-set, so this stops SHARING, not forgery; the code
remains the authorisation.

⚠ **«المفتاح الجديد يبطل القديم ويغلق التطبيق فوراً» — the association asked
for this as a constitution, and it was ALREADY the rule; what was missing was
the app saying so.** Three things enforce it and none of them is a screen:
`adeel_access_codes` holds ONE row per عديل so a new code OVERWRITES the old;
`issue_adeel_code` clears `profiles.device_id` in the same act; and
`my_adeel_id()` returns NULL unless the device matches — a REFUSAL, so every
عديل-scoped policy hands the old handset nothing, with no app update and no
cooperation from the client.

The app now (a) routes a `deviceLocked` portal account to `/pending` — the
code box — **and the check sits ABOVE the portal pin**, because that pin
admits `/my-dues` and `/chat` and a revoked key must reach neither; and (b)
re-reads `api_me()` on the auto-refresh tick, since `refreshAll` deliberately
never touches the session and without it the old phone kept showing his dues
until the app was restarted. ⚠ It is NOT a sign-out: `redeem_adeel_code`
needs him signed in — it reads `auth.uid()` — so signing him out would send
him back through Google to reach a box he could already type into.
`test/revoked_key_test.dart` pins the ordering.

`revoke_all_adeel_access(text)` (`PATCH_20260821j`) is the same act for
everyone at once, behind its own phrase «مسح دخول المشتركين» — distinct from
both purge phrases, compared with `<>`, so a wrong phrase in the wrong box is
refused. ⚠ It deletes the codes rather than regenerating them (a new code
lets in whoever still holds the old slip; an ABSENT code cannot be redeemed)
and it leaves `adeel_id` alone, for the escalation reason below.

⚠ **THE SQL EDITOR RUNS AS `postgres`, NOT AS AN ADMIN, so `auth.uid()` is
NULL there and any `require_role()`-gated RPC fails with RUL00.** That is
correct — those functions are for the app — but it means a maintenance task
cannot be done by calling one from the dashboard. Do what
`supabase/RUN_PURGE_ALL.sql` does: run the equivalent statements directly,
which the editor is entitled to. This is also why the app's own purge button
and the editor behave differently.

`issue_adeel_code(bigint)` is admin-only and overwrites (one row each, so
regenerating revokes the old code without signing out anyone already bound). It
also clears `device_id`, which is the only release a lost phone has. It
deliberately leaves `adeel_id` alone: clearing that too would drop the man to a
plain approved viewer — who reads the WHOLE association, because `my_role()`
only returns NULL while an `adeel_id` is set — so the unlock would be a
privilege escalation with a time window.
`redeem_adeel_code(text)` is the one write a signed-in stranger may call: until
he redeems, he has no role and no binding, so the code IS the authorisation. It
refuses anyone already on the staff ladder — an admin who redeemed would set his
own `adeel_id`, lose `my_role()`, and lock himself out with no other guard
noticing. In Dart, `AppUser.isAdeelPortal` pins him to `/my-dues` in the router
guard; `AdeelPortalScreen` reuses `api_adeel_detail` / `api_adeel_statement`
rather than adding portal-only endpoints, because those are SECURITY INVOKER and
RLS already scopes them.

**Google sign-in must be enabled in the Supabase dashboard** for any of this to
work — the dev email/password login is a staff-only convenience.

⚠ **PHONE + WHATSAPP SIGN-IN WAS BUILT, APPLIED TO THE LIVE PROJECT, AND
REVERTED — ALL ON 2026-09-13.** WhatsApp codes through Supabase need Twilio,
and since March 2024 Twilio requires the association's OWN WhatsApp Business
sender approved by Meta; the association chose to stay on Google rather than
set that up. `PATCH_20260913b_revert_phone_login.sql` undoes the live changes
(the phone functions, the hook, the numbers attached to two members' accounts,
and the release exemption in `guard_profile_change`, restored from an unpatched
body). The app code, the three SQL files and 39 tests are shelved in
`git stash` («الدخول بالهاتف وواتساب — مؤجَّل») — `git stash pop` brings them
back if Twilio is ever configured.

One change was KEPT on purpose: `uq_profiles_email` is now a partial index
(`WHERE email <> ''`). The full UNIQUE made a second account with an empty email
collide, `handle_new_user` swallowed the error by design, and the account was
left with no profile — which `assert_signin_intact` then refuses on every later
patch. A Google account's email is never empty, so for Google nothing changed.

## Commands (run from `app/` unless noted)

```bash
# Run — scripts carry the public URL + anon key (repo root)
run_emulator.bat                 # Android emulator; --list | --release
cd app && bash run_supabase.sh   # web (chrome); pass a device id as arg 1

# Flutter checks
flutter test                     # widget/unit tests
flutter test test/rtl_test.dart  # a single test file
flutter analyze
dart run tool/rtl_lint.dart
dart run tool/supabase_lint.dart
dart run tool/patch_lint.dart   # every PATCH_*.sql, before it is handed over
dart run tool/rpc_lint.dart     # every .rpc() call against the SQL that defines it

# Database / SQL verification (from repo root)
bash supabase/tests/local_pg.sh start   # provision a local PostgreSQL
bash supabase/tests/probe.sh            # runs every business rule with a PASS and a FAIL case
python supabase/tests/verify_live.py <db-password>   # PostgREST/GoTrue/JSON layer over HTTPS
```

**`RESET_AND_APPLY.sql` IS NOT GENERATED ANY MORE, and must not be recreated
casually.** It was the same bundle behind a `DROP SCHEMA public CASCADE`
preamble, for converting a project that already holds a schema —
`APPLY_TO_SUPABASE.sql` cannot do that, because `CREATE TYPE` has no
`IF NOT EXISTS` and the first enum aborts with 42710.

On 2026-08-16 it was pasted into the LIVE project. Every عديل, receipt and audit
entry went, and so did `public.profiles` — which is not data but ACCESS:
`auth.users` survives, so signing in still succeeds and then finds no row, no
role and no approval. The association was locked out of its own app, and
`bootstrap_first_admin.sql` had to be run again. Its data guard did not fire,
because it counted RECORDS and the ledger had not started yet.

Two things changed. The guard now counts `profiles` FIRST, so an empty ledger is
no longer read as nothing to lose. And `bundle.sh` no longer writes the file at
all — it DELETES any copy it finds, so one generated earlier cannot survive as a
trap. The capability is kept behind `bash supabase/tests/bundle.sh --with-reset`,
which prints what it is about to produce.

Everything the association actually needs is additive: the `PATCH_*.sql` files
replace function bodies and add columns, touch no row, and each calls
`assert_signin_intact()` before `COMMIT` — so a change that would leave sign-in
broken rolls back instead of landing. Prefer a patch; never reach for a rebuild.

**A patch that creates a function must re-run the lockdown sweep.** On a full
apply, `20260811091200_function_lockdown.sql` runs LAST and normalises grants
across the whole schema, so nothing else has to think about privileges. A patch
gets no such pass. `CREATE OR REPLACE` keeps a function's existing ACL, but a
function created *fresh* — which is what `DROP FUNCTION` followed by `CREATE`
produces, the only way to change a signature — has no ACL to keep, so Postgres
materialises the built-in default (**EXECUTE to PUBLIC**) and Supabase's
`ALTER DEFAULT PRIVILEGES` layers `anon` on top. `assert_no_public_execute()`
catches it and rolls the patch back with a message naming the function rather
than the missing REVOKE, which reads like a defect in the file. Copy the
`DO $lockdown$` loop in after the last `CREATE`, as
`PATCH_20260816_payer_bank_details.sql` §11 does: it recomputes every grant from
the allow-list, so it fixes the next such function without anyone remembering.

⚠ **AFTER THE LAST `CREATE`, and that is the whole of it.**
`PATCH_20260820b` put the sweep in the middle and created a TRIGGER function
below it, so the sweep never saw that function; it took the default EXECUTE to
PUBLIC, and `assert_function_grants()` rolled the entire patch back naming
`disb_refuse_future()`. The guard was right and the ORDER was wrong. A trigger
function is never on the allow-list — Postgres calls it, not a client — so it
needs the sweep, or an explicit REVOKE, or both.

⚠ And a patch that only does `CREATE OR REPLACE` on functions that already
exist needs no sweep at all: the ACL is kept.

`supabase/VERIFY_INSTALL.sql` is the one to paste into a project's SQL Editor
after applying the bundle. Read-only, and it answers the question the apply
itself cannot: the bundle is one transaction so there is no half-applied state
to find, but a project still holding the OLD family/member schema, one where the
bundle was never run, and one where `bootstrap_first_admin.sql` was skipped all
look identical from the app — a login screen that goes nowhere. It names which.

`supabase/WHICH_STATE.sql` is its counterpart for PATCHES, and also read-only.
VERIFY_INSTALL holds a fixed list and asks "did the bundle land"; a project one
patch behind passes it completely — nothing on its list is missing — and is
still the wrong place to paste the next patch into. WHICH_STATE probes each
patch by an object it ADDS (a column, a table, a function), in dependency order,
and its last row says what to do: `READY`, `ALREADY applied`, or `STOP` naming
the prerequisite that is missing. **Run it before proposing any patch for the
live project, and reconstruct the state it reports locally before claiming the
patch is safe** — a bundle from the matching commit plus `local_pg.sh` does this
in minutes, and on 2026-08-18 it is what revealed the live project sitting on an
OLDER build of `PATCH_20260817` (device lock in, نظام الصرف missing) rather than
on nothing at all. Every count in it goes through `query_to_xml()` so that a
missing table cannot kill the script on one of the states it exists to name.

⚠ **A PROBE MUST NAME THE EXACT OBJECT ITS QUERY NAMES, and `query_to_xml` does
not excuse it.** Deferring resolution to run time buys the chance to ask first;
it does not make a missing column stop mattering. `FINAL_CHECK` guarded the
TABLE `association_settings` and then read the COLUMN `fee_exceptions` out of
it, and died with 42703 on precisely the one state — «one patch behind» — that
the row existed to report.

⚠ **And a probe is a VERSION CLAIM, so rewriting a patch leaves it stale.**
`WHICH_STATE` probed `read_all_disbursements_adeel` after that policy had been
replaced, and reported a patch that had just landed correctly as `NOT applied`,
forever. Probe by what the patch INSTALLS, never by what it removes.

`supabase/FINAL_CHECK.sql` asks the question WHICH_STATE cannot: not «did the
patch land» but «does it WORK». A schema can be complete while the thing it was
for is broken — a policy present but scoped wrongly, a function present but
carrying the old body, a trigger present on the wrong event — so it reads the
POLICY EXPRESSION and the FUNCTION BODY rather than the name. It also asks a
third question nothing else asks: **is the DATA clean?** A voucher dated in the
future and an عديل holding two portal profiles are invisible to every schema
check ever written, and both were found the hard way. `WHO_IS_DUP.sql` names
the second; `WHICH_DB.sql` answers «which project am I even looking at», which
is not a silly question — a patch was once run against an empty project and
reported as applied.

## Testing model — two layers, both required

- **`supabase/tests/probe.sh`** proves the SQL against a real PostgreSQL — 480
  checks. Each rule runs with a passing case *and a failing case* (the failing
  case is what proves the rule bites). It also races two psql sessions on one
  balance to prove FIFO allocation can't double-spend, races two more on the
  treasury to prove the fund cannot be overdrawn by simultaneous vouchers
  (`68_spend_concurrency.sh`), and injects a mid-transaction failure to prove
  rollback. `EXPECTED_CHECKS` at the top of the script must match, so a check
  whose SQL errors before recording anything cannot hide — and the comment above
  it derives the number from the files rather than from what a run reported,
  because fitting it to a run is exactly how the count once certified a
  duplicated suite.

  Rules 1 and 2 are GONE from it, not merely untested — they described the age
  gate. What replaced rule 1 is asserted under `rule03`: a seven-year-old عديل
  in the fixture is billed exactly like the fifty-one-year-old, which is the
  check that fails first if an age gate is ever reintroduced.
- **`supabase/tests/verify_live.py`** proves the layer the local suite can't reach:
  PostgREST status codes, GoTrue JWTs, actual JSON encoding. A privilege-escalation
  bug once passed every local check and was caught only here.
- **`app/test/supabase_contract_test.dart`** parses real wire JSON captured by
  `supabase/tests/extract_fixtures.sh` into `app/test/fixtures/`. Rename a view column
  and the models stop parsing here, before the app runs.

Local suite proves the SQL; only the live run proves the platform. Don't treat one as
covering the other.

## Database is applied as one transaction

`supabase/migrations/` holds the schema in order; `supabase/APPLY_TO_SUPABASE.sql`
bundles all of it into one self-verifying transaction for a fresh project. The first
admin needs a deliberate manual step (`supabase/bootstrap_first_admin.sql`) because
every profile is created `viewer`/`pending` and the first person has nobody to approve
them. See `docs/SUPABASE_SETUP.md`.

⚠ **BUT «BUNDLE THEN THE PATCHES» IS NOT A REBUILD PATH ANY MORE, and that was
proved rather than assumed (2026-09-19).** A virgin database took the bundle and
the bootstrap cleanly, and then **21 of the 51 patches refused**. The first
refusal is the whole story: `PATCH_20260816` does `CREATE OR REPLACE VIEW` with
fewer columns than the bundle's view already has — «cannot drop columns from
view» — because the migrations were updated for the VIEWS as those patches
landed and never for the functions and tables. So the bundle is simultaneously
NEWER than August's patches (its views) and OLDER (no `assert_two_doors_only`,
no `peer_a`, no notifications), and no ordering of the two can be consistent.

Everything after that first refusal is a cascade, and the guards behaved
correctly throughout — each patch refused a database it did not fit rather than
half-applying. **The patches are a historical ledger, not a replay list.**

What this costs: the documented disaster-recovery path does not work, so the
real one is a `pg_dump` of the live project plus `supabase/BACKUP_EXPORT.sql`
for the rows — both written down in `docs/OPERATIONS.md`, which was rewritten
the same day because it still described the Node-server architecture this app
has not had for months (`npm run restore-test` against a database nobody runs).

Folding the patch chain back into `migrations/` and regenerating the bundle is
the fix, and it is a POST-LAUNCH job: doing it badly produces a bundle that
looks authoritative and rebuilds the wrong schema, which is worse than a bundle
everyone knows is stale. ⚠ Also `MIGRATE_FULL_HISTORY.sql` cannot start an
empty project — it rebuilds the seven financial tables and refuses unless the
eight عدايل already exist («السجلّ يحمل 0 عديلاً لا ثمانية»).

## Security notes (deliberately committed)

- `run_emulator.bat` and `app/run_supabase.sh` contain the Supabase URL + anon key —
  public by design.
- `run_emulator.bat` also contains a dev-login password for an **approved admin** on
  the live project. The repo is public: treat that password as compromised, rotate it,
  and do not rely on removing the line (it's in git history).
- The `service_role` key and DB password are **not** in the repo and must never be —
  `service_role` bypasses RLS entirely.

## التاريخ كلّه — من أين جاءت الأرقام (2026-09-12)

The ledger in the live project is NOT the 2026 system alone. It is the whole
association, 2015→2026, reconstructed from **five** SQL Server databases and
loaded by `supabase/MIGRATE_FULL_HISTORY.sql` (one transaction, self-verifying,
TRUNCATEs the seven financial tables and rebuilds them).

The authority for "what counts as a member's movement" is the منظومة's own
stored procedure **`EXCHANGESYS2026.dbo.ASSMember_Statment`** — read it before
changing any figure. It UNIONs five sources, and three of them are the 2025
archive restored under names with **no year**: `ExAssociationAct`,
`ExSyAccounts`, `EXCHANGESYS`. A statement built from the 2026 databases alone
is missing eleven years.

| era | in | out |
|---|---|---|
| ≤2024 (one «رصيد افتتاحي» block dated 2025-01-01 in the منظومة) | 36,580 subscriptions | **52 aid vouchers** = 36,675 |
| 2025 | 92 receipts = 14,400 · 96 charges = 12,000 | 5 vouchers = 8,680 |
| 2026 | 46 receipts = 6,900 · 72 charges = 8,800 | 4 vouchers = 8,295 |
| | **57,880** | **53,650** → **رصيد الجمعية 4,230** |

`ASSMember_Statment @AccID=916` returns 4,230.000 for the fund and −300 for
هيثم; `api_association_finance()` and `api_adeel_statement` return the same.
That is the parity test — run both sides, never one.

⚠ **THE PRE-2025 BLOCK IS ONE LINE PER MAN, AND IT HAS TO BE.** His subscriptions
to the end of 2024 are a single lump in the منظومة with no monthly breakdown
anywhere, so the migration raises ONE receivable at period `2024-12` and one
receipt settling it. `system_start` is therefore `2024-12-01` and
`closed_periods` holds 22 months. Spreading that lump over invented months would
be fabricating a ledger; starting at 2015 would mean 141 closed months, 120 of
them empty, and a picker nobody can use.

⚠ **THE 2,400 «لمّة» IS BILLED, NOT CREDITED — and this is a money decision the
association made, not a convenience.** In May 2025 each man paid 300 toward
تعزية أم رابحة; it is a contribution, not a subscription, and the app has no
"other income" — every inflow is a payment by a member against a receivable.
Left unallocated it becomes CREDIT, and then each man shows «عليه 300» and «له
300» at once, and `settle_from_credit` would eat it into 2026 and move figures
the منظومة does not move. So the 2025-05 receivable is **400** (100 + 300), which
reproduces exactly what the منظومة did when it moved the surplus to رأس المال on
2025-09-08 and closed every man at zero. ⚠ `receivables` has no note column, so
the only record of WHY May is 400 is this paragraph and the eight receipts whose
`notes` still read «لم في تعزية امي رابحة».

⚠ **`fee_exceptions` CANNOT EXPRESS BOTH YEARS.** It is keyed by calendar month,
and 2025 charged 200 in 01/02/03 while 2026 charges 200 in 01/06. The settings
hold the 2026 rule because that is the one a FUTURE month will be billed by;
every 2025 month is written with its own explicit total and is closed, so rule
15a means `generate_period` can never re-bill one through the wrong rule.

⚠ **FIFTEEN of the 52 historical vouchers carry only a YEAR in their text**, so
they are dated 31 December of that year. The original wording is copied verbatim
into `disbursements.note`, which is where the truth lives; the date exists to
order the ledger and to put the voucher in the right year for
`api_adeel_aid`'s by-year breakdown, and it does both.

## الإشعارات (2026-09-13)

`PATCH_20260913c_notifications.sql` + `features/notifications/`. A notice is a
ROW in `public.notifications`, written by the DATABASE — never composed in Dart:

| what | trigger | who reads it |
|---|---|---|
| a receivable raised (closing a month) | `trg_notify_receivable` AFTER INSERT | that عديل |
| a receipt / its cancellation | `trg_notify_payment` AFTER INSERT OR UPDATE OF status | that عديل |
| a collective voucher / its cancellation | `trg_notify_disbursement` | everyone |
| a voucher TO a member / its cancellation | same trigger | **that عديل only** |
| the admin's message | `send_broadcast(text,text)` — admin, RUL18 on empty/over 1000 | everyone |

⚠ **NOT ONE FINANCIAL FUNCTION, TABLE OR NUMBER CHANGED**, and the design is what
guarantees it rather than care. The triggers are AFTER, write to a separate
table, and wrap their WHOLE body — including reading `auth.uid()`, which throws
on a malformed header — in `EXCEPTION WHEN OTHERS → RAISE WARNING`. With a
`CHECK (false)` forced onto the table, a receipt and a voucher still landed and
simply produced no notice; that is one of the 26 checks run against a copy of
the live ledger before hand-over. A notice is a service on top of the ledger,
never a condition of it.

⚠ **AN INDIVIDUAL VOUCHER IS NOT ANNOUNCED TO EVERYONE.** The association had
already dropped `read_all_disbursements_adeel` because «what a man was given
for a bereavement» is the most private fact here; announcing it to eight phones
would publish exactly what the screen hides. The clause is
`payee_adeel_id IS NULL`, like `read_collective_disbursements`, for its reason.

⚠ **THE SQL EDITOR AND MIGRATIONS NOTIFY NOBODY.** Every trigger returns early
when `auth.uid()` is NULL. Re-running `MIGRATE_FULL_HISTORY.sql` inserts
hundreds of receipts; without this every phone would receive hundreds of
notices about 2015.

⚠ **NO FOREIGN KEY, ON PURPOSE** — `purge_all_data` TRUNCATEs `adeels`, and a
table pointing at it would make that purge FAIL (the chat_messages lesson). The
cost: after a full purge, identities restart and a new A-01 would inherit the
old A-01's notices — so `read_notifications_member` only admits rows created
AFTER the reader's own `adeels.created_at`. Neither purge clears the table;
that was left alone deliberately rather than editing a purge function.

⚠ **INSTANT FROM THE SERVER.** `notify_insert()` calls
`realtime.send({kind: notify}, 'ring', 'association', true)` behind
`to_regprocedure` and inside its own exception block — the doorbell's private
channel and policies, carrying one word. `Ring.notify` is the fourth kind.

⚠ **AND THE DOORBELL HAD NEVER RUNG, FOR ANY KIND, UNTIL THIS.**
`realtime_client`'s `onBroadcast` hands the callback the ENVELOPE
(`{type, event, payload: {kind}}`) — `trigger()` matches the binding by
`payload['event']` and passes the same map on — and `doorbell.dart` read
`payload['kind']` at the top, which is null for every message. The polls hid it
completely. `Doorbell.parseRing` reads one level down, and `doorbell_test.dart`
drives a real `RealtimeChannel.trigger` so the shape is the library's. Fixing it
also switched on the instant chat, call and key-revocation rings that were
designed three weeks earlier.

In Dart: a member reaches الإشعارات by a PUSH from his bar (fourth item, with
its own red badge); the admin reaches `/notifications` behind «المزيد», with
the compose box (confirmation dialog, the database's limits) above the log of
everything sent and to whom. `NoticesUnread` is NOT auto-disposed — the portal
leaves the tree when he opens المحادثات, and a badge that died with it would
announce a receipt only when he came back — and it watches only WHO he is
(`select`), because `refreshProfile()` emits a new AuthState every 45 s and a
rebuild re-arms silently. The admin gets no badge: he is where every notice
comes from. Read marks are per ACCOUNT on the device (`notice_last_seen_<uid>`),
since notice ids are shared by everyone.

⚠ **`NavPillBar` labels now shrink rather than ellipsise** (`FittedBox`
scaleDown): four items at 320px is 72px a slot, and «المحادثات» printed as
«المحادث…» in the test font. That font draws every letter as a full square,
so real Arabic is far narrower and should stay at full size on a handset — not
verified on one yet; the shrink is the floor, not the expected case.

## «الجدوى» و«أسلافي» (2026-09-14)

- **النسبة بمعادلة الجمعية.** «ما استلمه ÷ ما دفعه × 100», to two decimals —
  `returnPercentOf()` in `finance/domain/models.dart`, in integer HUNDREDTHS
  (BigInt), never a double. أيمن: 1,950 ÷ 8,015 × 100 = **24.33**. The card
  prints the formula under the figure with his own two numbers.
  ⚠ «عاد إلى العدايل X% من إجمالي المحصَّل» was REMOVED: it was
  toMembers ÷ collected — one number on every phone, read by every man as his
  own. `member_years_chart_test.dart` pins all eight live members' ratios.
- **الرسم سنةً بسنة.** `MemberMonthsChart` (two waves over one calendar year)
  is gone — a curve invents the months between readings, and one year holds
  none of a member's aid when it came in 2018. `MemberYearsChart` draws a
  paired horizontal bar per year on ONE shared scale, word and figure on each
  line; a year opens (one at a time) onto its months. Data is the new
  `years` key of `api_member_value` (`PATCH_20260914_member_years.sql`, body
  lifted from the live function, every old key byte-identical — md5-checked on
  the replica). ⚠ Everything up to the year of `system_start` folds into ONE
  «حتى 2024» row, because pre-2025 subscriptions are one opening receipt while
  aid spans a decade; by-year they would show a man receiving before paying.
  Bar fills are `AppColors.chartPaid/chartReceived`, validator-picked (CVD
  ΔE 13.1 light / 8.3 dark); the figures stay success/danger.
- **«أسلافي» على صفحة المشترك تُطوى.** «حسب السنة» and «الإجمالي» start
  closed, open on tap, and opening one closes the other (`_open` in the screen
  state, `_FoldingPanel`). The total rides the closed heading; the search folds
  with the table. Since 15/09 the ADMIN's «سجل الأسلاف» folds the same way
  («اجعلهما منسدلتان»); `adeel_aid_test` opens «الإجمالي» first via `_openTotal`.
- «أسلاف للغير» is now **«أسلاف الأنساب»** (ARB value only).
- ⚠ The Supabase SQL editor shows only the LAST result set, so a patch's
  check table now comes AFTER the `assert_*` guards, just before `COMMIT`.

## منطقة الخطر أُلغيت، والمفتاح يربط الجهاز والدخول (2026-09-14 b)

- ⚠ **THE TWO PURGES ARE NO LONGER REACHABLE FROM ANY APP.** The association
  approved the app and loaded its real ledger, and asked for «منطقة الخطر» to be
  removed completely. `PATCH_20260914b_session_lock.sql` takes
  `purge_financial_data(text)` and `purge_all_data(text)` OFF the allow-list, so
  the sweep revokes EXECUTE — an admin phone still running an old APK is
  refused with 42501 and nothing is deleted. The functions still exist and the
  SQL editor (postgres) can run them; everything written above about them is
  history, not a feature. In Dart the danger zone, `PurgeWire`, `PurgeResult`,
  the repository methods and the ARB strings are gone, and
  `session_lock_test.dart` fails if any caller comes back.
- ⚠ **A MEMBER'S KEY NOW BINDS HIS PHONE AND HIS LOGIN.** `profiles.session_id`
  holds the JWT `session_id` of the login that redeemed the key. GoTrue keeps
  that id across silent token refreshes (read from `supabase/auth`
  `internal/tokens/service.go`: the refresh grant reuses `session.ID`) and makes
  a new one only on a new sign-in — so sign-out, clearing app data and
  reinstalling ALL end in a new login that does not match.
  `my_adeel_id()` now also requires `my_session_ok()`, and since every
  member-scoped policy goes through it, dues, statement, chat, calls and
  notifications all close together. `api_me.deviceLocked` covers both cases and
  the pending screen says «يلزمك مفتاح جديد» instead of «بانتظار الموافقة».
- ⚠ **A USED KEY IS DEAD, EVEN FOR ITS OWNER.** `redeem_adeel_code` used to let
  the same account re-redeem its own key for seven days — a signed-out member
  could walk back in with the old slip. The only re-redemption accepted is an
  exact retry: same account, same phone, same login, already bound.
- ⚠ **NOBODY WAS THROWN OUT ON THE DAY.** `association_settings.
  member_session_since` is stamped once (never moved by a re-run); a member with
  no bound session whose CURRENT login is older than that stamp is let through.
  Every login created after it needs a key. `issue_adeel_code` and
  `unbind_adeel` clear `session_id` with `device_id`.
- The admin is untouched: `my_role()` never looks at sessions.
- Proved on a replica with `auth.sessions` stubbed: 20 checks, and the patch
  re-applied cleanly on top of the notifications and «الجدوى» patches.

## الإلغاء في يوم العملية فقط (2026-09-15)

`PATCH_20260915b_same_day_cancel.sql`. «إلغاء وعكس» (receipt) and «إلغاء الصرف»
(voucher) are accepted ONLY on the Tripoli calendar day the row was recorded:
`cancel_payment` refuses with RUL09 and `cancel_disbursement` with RUL17 once
`(paid_at|spent_at AT TIME ZONE 'Africa/Tripoli')::date` is not today. After
midnight a transaction is part of the books for good — «حارس مهم جدا في
الحسابات».

- ⚠ **THE DATABASE IS THE GUARD, NOT THE BUTTON.** An admin phone on an older APK
  still shows the button and is refused. The date being compared is the
  server-clock stamp, so no handset can make an old row «today».
- `v_payments` and `v_disbursements` gained `cancellable` (appended last,
  security_invoker kept, grants restated) — the same test, from `now()`. The
  app shows each button only when the row says so and never reads the handset
  clock; `PaymentView/DisbursementView.cancellable` default to FALSE when the
  key is absent, so an APK built before the patch shows no cancel at all.
- Proved on a replica: 13 checks, including a receipt moved to 23:59 yesterday
  refused, today's receipt and voucher cancelled, and every function reading
  those views still running. `same_day_cancel_test.dart` pins the screen half.

## «حركة العدايل» في شاشة الصندوق (2026-09-15)

`PATCH_20260915c_member_net.sql` adds `v_member_net` (security_invoker): per
عديل, live receipts (`paid`), live vouchers made out to him (`received`),
`net` = paid − received, and `totalNet` as a window sum — the same rule as
`api_member_value`, checked equal for all eight members on a replica.

The treasury screen's «التحصيل» section is now «حركة العدايل», FOLDED: the
heading carries `totalNet` as «صافي رصيد مستحق لهم» / «رصيد مستحق عليهم», and
opening it lists EVERY member from `v_member_net` with «صافي رصيد مستحق له» or
«رصيد مستحق عليه» and the figure unsigned; his receipts and vouchers stay inside
his card. `moneySign`/`moneyMagnitude` only READ the server's string.

- ⚠ **THIS REVERSES A RULE THE SCREEN USED TO STATE** — «a count, never an
  amount; aid is never netted». The association asked for the net reading here
  as it did on «الجدوى». It is a reading, not a debt: no receivable, payment,
  allocation or statement is touched, which is where الجمعية خيرية is enforced.
- `memberNetProvider` is in refreshAll and invalidated beside every receipt /
  voucher write and reversal. `members_movement_test.dart`, and the rewritten
  `cash_grouping_test` / `direction_test`, pin it.

## الإشعار عشرون ثانية، والتفاصيل ثلاثون ثانية سكون (2026-09-15 d)

Dart only — no SQL, and no financial path touched: everything reads
`v_notifications` rows the database already wrote.

- **App in front → its own banner; app away → the phone's.** `NoticesUnread.
  _announce` asks `decideNoticeDelivery(foreground, haveNotice)`. The banner is
  `NoticePeekHost` in `MaterialApp.builder` (a LAYER over the column, so no
  screen moves), fed by `noticePeekProvider`, whose Timer — not the widget's —
  takes it down at exactly 20 s; a newer notice replaces it and restarts. No
  phone notification is posted while the banner shows: Android would pop one
  over the same screen.
- ⚠ **The phone notification's 20 s is `timeoutAfter`**, a NOTIFICATION property,
  so the `association_notices` channel (already HIGH = heads-up) keeps its id.
  How long Android's heads-up pop-up itself stays down is the SYSTEM's call — a
  few seconds, then it waits in the status bar for the rest of the 20. Only a
  `fullScreenIntent` holds the screen longer, and the call channel's note
  records why that is not used.
- **A tap opens that notice.** Payload `notice:<id>`; `AppNotifier.init()` wires
  `onDidReceiveNotificationResponse` and reads `getNotificationAppLaunchDetails`,
  and `NoticesUnread.build` now calls `init()` for a member so a launch BY a tap
  is heard. The id waits in `AppNotifier.tappedNotice` until the member is on
  `/my-dues` or `/chat` (approved, key not revoked); then `byId` + push.
  ⚠ **Drained AFTER the frame** — go_router notifies listeners before it rebuilds
  the Navigator, so a page pushed inside that call sat on the OLD page
  (/pending, splash) and was thrown away with it.
- **The tab shows titles only** — icon, title, day stamp, «جديد», chevron. The
  stamp stays because the database writes the same title for every notice of a
  kind. Sentence, full date and (for the admin) the recipient are on
  `NoticeDetailScreen`: full screen, «رجوع» and ✕ close at once, and it pops
  itself after **30 s without a touch** (a tap or a scroll re-arms; if another
  page is above it, it re-arms instead of popping the wrong one).
- `readOne(id)` marks read from the banner/phone ONLY when that notice is the
  only one waiting — the mark is «everything ≤ id».
- ⚠ `NotificationsScreen.dispose` wrote `noticesScreenOpenProvider` while the
  tree was locked and asserted in debug on every exit from the tab; it now
  clears it in a microtask. `notice_peek_test.dart` pins all of the above.

## قانون الجمعية ومقترحات المشتركين (2026-09-15 e)

`PATCH_20260915d_bylaws_proposals.sql` + `features/bylaws/` + `features/proposals/`.
No financial table, function or figure is touched (the patch's last row checks it).

- **قانون الجمعية = photographs of the contract, stored IN the database**
  (`bylaw_pages.image bytea`, ≤ 3 MB, `STORAGE EXTERNAL`), not Supabase Storage:
  the Storage API does not carry the `x-device-id` header `my_adeel_id()` needs,
  so a member's read there would be refused while staff's worked. Read through
  `v_bylaw_pages` (base64 with the line breaks stripped — `encode()` wraps at 76
  and Dart's decoder rejects them); the list selects `id,mime,sizeBytes,createdAt`
  and each image is fetched alone by id. `add_bylaw_page` / `delete_bylaw_page`
  are admin-only and match the type by the first BYTES, not the mime sent.
- The admin's copy is `/bylaws` behind «المزيد» (camera or phone, via
  `image_picker` resized to 2000 px / q80 before upload; page numbers; delete
  with confirmation). The member's copy is pushed from his «المزيد» and shows the
  images ONLY — no button, no number, no hint (the association's words: «للعرض
  فقط وبدون ماتذكر ذلك في تلميح او ايحاء»). `bylaws_proposals_test` asserts the
  member screen's only text is its title. ⚠ Lazy list, decoded at display width.
  ⚠ `BylawViewer` shows ONE page with pinch-zoom and NO swipe between pages: on
  the emulator a quick swipe inside a PageView was taken by InteractiveViewer
  and the next page never came (a test reproduced it with `timedDrag`).
- **Proposals:** `proposals` (title ≤ 20 CODE POINTS — `char_length`, and the
  field's `CodePointLimit` counts the same way; body ≤ 2000; name/code snapshot;
  no FK, for the purge). `submit_proposal` needs `my_adeel_id()`; the member reads
  only his own. `accept_proposal` → kept forever: `proposals_guard` refuses every
  edit and delete of an accepted row, even from the SQL editor. `reject_proposal`
  → the row is DELETED («يختفي تماما» from both sides), and an accepted one cannot
  be rejected. Errors RUL20 (proposals) / RUL21 (pages), both 422.
- Admin tab `/proposals`: small cards (name + title), waiting first, accepted
  below. The detail page — for both readers — is the notice's mechanism, now the
  shared `core/widgets/idle_auto_close.dart`: 30 s without a touch closes it,
  «رجوع»/✕ at once. Accept/Reject appear only to the admin on a waiting one;
  reject asks first.
- ⚠ Both «المزيد» sheets now SCROLL: six member sections and eleven admin tiles
  overflowed a 360×640 phone (the admin's by 235 px).
- ⚠ `refresh_coverage_test`'s scan now allows digits in the declared type —
  `FutureProviderFamily<Uint8List, int>` was invisible to it.
- Proved on a replica: 52 checks (member reads but cannot write pages, wrong
  phone reads nothing, 21-letter title refused, accepted row immutable to the
  owner, rejected row gone for both, guards pass, re-run safe). Debug APK built
  with `image_picker` on this machine.
- **The admin is told when a proposal arrives (15/09 f).** `ProposalsWaiting`
  (admin only, not auto-disposed, 10 s poll + resume + background beat, no DB
  change) reads the waiting ids and alerts by the NEWEST ID, not the count —
  one decided and one arrived in the same tick leaves the count unchanged.
  In front: the notice banner (`NoticePeek.route` → `router.go('/proposals')`);
  away: `AppNotifier.proposal` (id 4, payload `route:/proposals`, drained by
  `NoticePeekHost` only for an approved admin past the sign-in screens).
  Nothing is announced while `proposalsScreenOpenProvider` is true. The count
  rides «المزيد», the tab's tile and the wide rail.
- **Camera verified on the Android emulator** (API 36, virtual scene) with the
  REAL `BylawsScreen` + `PagePicker` over an in-memory repository: the camera
  intent opens with no permission prompt (the merged manifest declares no
  CAMERA), the photo returns as JPEG and is listed; the photo picker returned two
  images. The probe entry point was deleted afterwards.
- Live state was probed read-only with the public anon key: an existing view,
  column or function answers 42501, a missing one 42703 / PGRST205 / PGRST202.
  Body-only patches (14, 15) cannot be seen that way — `supabase/CHECK_PATCHES.sql`
  (read-only, seven patches, verdict row first) answers those.
- **«مسح كل الإشعارات» — a red button in the admin's notifications tab (15/09 g).**
  `PATCH_20260915e_clear_notifications.sql` adds `clear_notifications()`:
  `require_role('admin')`, `DELETE FROM notifications` (⚠ never TRUNCATE …
  RESTART IDENTITY — each member's phone stores the last notice id it saw, and a
  restarted numbering would make every new notice count as already read, with no
  alert and no badge), an audit entry `notifications.clear` with the count, and
  `{deleted: n}`. The button shows only to the admin and only while the list has
  rows; it asks first in a destructive dialog naming the count. A member's open
  list empties on the next sweep or pull. `supabase/CLEAR_NOTIFICATIONS.sql` is the
  same act for the SQL editor. `CHECK_PATCHES.sql` now covers eight patches.
- **حذف رسائل المحادثات: فرديّ، جزئيّ، كلّيّ (15/09 h).**
  `PATCH_20260915f_chat_delete_control.sql`. ⚠ **IT CLOSES A HOLE THAT WAS LIVE:**
  `delete_chat_message` tested `AND NOT (v_role = 'admin' AND peer_a IS NULL)`;
  for a portal member `my_role()` is NULL, the whole expression is NULL, and
  `IF NULL` does not raise — so any member could tombstone the admin's messages
  and other members' board messages by id (the app never offered it). Now
  `NOT coalesce(…, false)`, body lifted from `PATCH_20260826a` otherwise intact;
  proved on a replica before and after. **Any new rule written against
  `my_role()` must coalesce it for exactly this reason.**
  - فرديّ: unchanged tombstone. The admin's long press now opens a sheet —
    «حذف هذه الرسالة» (the old dialog) or «تحديد رسائل للحذف»; a member's long
    press is the old dialog.
  - جزئيّ: `delete_chat_messages(bigint[])` — the single delete's rule per row,
    ALL OR NOTHING, ≤ 500, tombstones. Selection mode: tap toggles, the
    composer gives way to a bar (count, select-all, red «حذف», ✕), red confirm.
  - كلّيّ: `clear_chat_thread(bigint)` (one member's conversation with الإدارة,
    red «مسح المحادثة» in its header) and `clear_all_board_threads()` (red
    button atop the admin inbox). Admin-only, HARD delete (a cleared room is
    empty, not a column of tombstones), never the hall, never a peer thread.
    Every act audited (`chat.delete` / `chat.clear`). Voice files of cleared
    rows stay in the bucket but are inaudible — `voice_read` joins the message.
  - ⚠ The room's sweep treated an EMPTY answer as silence, so a cleared
    conversation stayed on the other side's open screen. A sweep that finds its
    window gone now reloads (`ChatController` and `DirectChatController`);
    `chat_poll_test` pins it. The client also rings `Ring.chat` after each act.

## رسالة إلى مشتركٍ بعينه، و«[21000]» الذي لا يقول شيئًا (2026-09-16)

`PATCH_20260916_notices_fix_and_targeted.sql`. No financial table, function or
figure is touched (the patch's last row checks it).

- **«مسح كل الإشعارات» answered `[21000]` on the admin's phone**, and nothing in
  the repository explained it: `clear_notifications()` re-applied to a replica
  built from the live ledger cleared its notices and passed every guard.
  21000 is `cardinality_violation`, which is normally a scalar subquery
  returning more than one row — and the only sub-selects in that call tree
  (`my_role()` inlined, `write_audit`'s name lookup) are keyed by `profiles.id`,
  the primary key. **The real answer was not in that family at all — see
  PATCH_20260916b below — and it could not have been found from here**: so the
  patch did two things rather than guess:
  - **It asks the live database.** §1 puts on the admin's own identity —
    `set_config('request.jwt.claims', …)` + `SET LOCAL ROLE authenticated`, the
    same shape `PROBE_21000C` used in August — calls the OLD function inside a
    sub-transaction, and prints the SQLSTATE, the message and the first line of
    `PG_EXCEPTION_CONTEXT` in the result table. ⚠ The capture uses
    `set_config(…, false)`: a local setting written inside the failing block is
    rolled back with it, and the diagnosis would vanish with the error.
  - **And it removes the suspects.** The rewritten function asks «is he admin?»
    with `EXISTS` (a yes/no that cannot raise 21000 however many rows match)
    instead of `require_role`, keeps the DELETE, and puts `write_audit` in its
    own `EXCEPTION` block — clearing is the act, and a failed audit line must
    not undo it; the result says `audit` when one is skipped.
  - ⚠ **AND ANY REMAINING FAILURE NOW SPEAKS ARABIC.** The DELETE is wrapped so
    a raw SQLSTATE is re-raised as `RUL18` carrying its code and context, because
    `describeApiFailure` prints the server's sentence for a `RUL*` code and only
    the bare number for anything else. «حدث خطأ … [21000]» is unactionable for
    the association and for whoever reads it next.
- **`send_notice(bigint[], text, text)` — «مطالبة بالسداد» to one man, or a few.**
  «من الممكن ان ارسل رسالة لمشترك لمطالبته بالسداد. لا اريد ارسالها للكل».
  `send_broadcast` is untouched and still writes ONE row for everybody.
  ⚠ **One row per man, not one row carrying a list**: the member policy admits
  `adeel_id = my_adeel_id()`, so a separate row is what makes the notice private
  with no new policy and no edit to an existing one. Kind `broadcast` (it is
  from the board, not from a movement of money); audience `member`. Admin-only
  by the same `EXISTS`; refuses an empty selection, more than 200, a body that
  is empty or over 1000, a title over 120, and any id not on the register —
  all RUL18, all-or-nothing. Audited as `notifications.send`.
- In Dart the composer gained a `SegmentedButton` — «كل المشتركين» /
  «مشتركون محدَّدون» — and a picker sheet over `adeelsProvider('')` (search,
  one turn-over button, chips of the chosen names beneath the switch).
  ⚠ The audience is EXPLICIT, never inferred from whether anyone is ticked:
  sending with nobody chosen refuses and does **not** fall back to everyone,
  which is the one mistake this feature could make and cannot take back.
  ⚠ `noticePickerAll`/`noticePickerNone` share ONE button that turns over —
  side by side they overflowed a 320-wide phone by 91px, and the test that
  caught it opens the picker at 320/360/411 in both themes.
- **«إضافة مشترك» is put away** (`AdeelsScreen` is now stateful): the register is
  read daily and added to a few times a year, so the button lives behind a small
  switch beside the bell — «اجعله مخفي، فالأعلى جنب الجرس، نضغط عليه فيظهر اذا
  احتجت له». Screen state, not a provider: it must start closed every time.
  ⚠ `bottom_reach_test` reveals it first — the FAB band is only reserved while
  the button is showing, which is the state those two tests are about.
- Proved on a replica: 25 checks (a member cannot send, a second member cannot
  read the first man's demand, every refusal, the broadcast still one row for
  everyone, the clear still not restarting the numbering, no financial figure
  moved, and the patch re-applied cleanly).

## `DELETE` بلا شرطٍ يرفضه حسابُ التطبيق وحدَه (2026-09-16 b)

`PATCH_20260916b_where_clause.sql`. **The Arabic message paid for itself within
the hour**: the very next tap printed the whole cause on the admin's screen —

> تعذّر مسحُ الإشعارات (الرمز 21000): DELETE requires a WHERE clause — عند: SQL
> statement "DELETE FROM public.notifications"

- ⚠ **The project runs `safeupdate` on the API role, and it is invisible from
  everywhere a patch is normally tested.** It refuses any UPDATE or DELETE whose
  PLAN carries no qualifier — a guard against a typo that empties a table. It is
  loaded into the app's session, not into the SQL editor (which connects as
  `postgres`) and not into a portable local Postgres. So the statement passed
  `probe.sh`, passed every replica run, passed the patch's own impersonated
  self-check — and failed on the one session that matters. **A replica proves
  the SQL; it does not prove the platform** (the two-layer rule in Testing model
  has always said so — this is what it looks like when only the first layer is
  available).
- The fix is one clause in two functions: `clear_notifications()` →
  `DELETE FROM public.notifications WHERE id > 0`, and
  `revoke_all_adeel_access()` → `DELETE FROM public.adeel_access_codes WHERE
  adeel_id > 0`. **Both were found by scanning every client-callable function's
  body**, not by fixing the reported one — «مسح دخول المشتركين» had never been
  pressed and would have failed identically.
- ⚠ **`> 0`, NEVER `IS NOT NULL`.** The planner DROPS a qualifier it can prove is
  always true, and `id IS NOT NULL` on a NOT NULL column is exactly that: the
  statement then reaches the guard with an empty qual list and is refused again,
  for a reason the source no longer shows. `WHERE id > 0` survives into the plan
  — verified with `EXPLAIN`, which is what the guard actually inspects. An index
  condition counts too, so `WHERE id = 1` (update_settings) was always fine.
- ⚠ **A semicolon inside a `--` comment truncates a naive scan** and made
  `update_settings` look unqualified when its `WHERE id = 1` was simply further
  down. Strip comments before scanning a `prosrc`, or the scan invents work.
- `CHECK_PATCHES.sql` row 111 now runs that scan against the live database, so
  the next unqualified DML is reported before somebody presses the button.
  **Any new patch that writes a DELETE or an UPDATE inside a client-callable
  function must give it a qualifier that survives planning.**

## المفتاح كرمز QR — بابٌ ثانٍ للمفتاح نفسِه، لا بابٌ ثالث (2026-10-03)

`features/auth/data/key_qr.dart` + `features/directory/presentation/access_code_view.dart`.
**No SQL, no patch, no policy, no grant.** The QR carries the SAME code
`issue_adeel_code` already returns and `redeem_adeel_code` is untouched: the
database still expires the key after seven days, still counts five attempts an
hour, still binds the handset and the login that redeemed it. What goes away is
DICTATION — eight characters read down a Libyan phone line, mistyped twice, and
the man locked out for an hour on the day he was being set up.

⚠ **It is therefore exactly as secret as the spoken code.** Whoever photographs
the admin's screen holds what whoever overhears the call holds. Nothing here
adds a protection and nothing removes one.

- **The admin's dialog shows the code AND the square**, in that order. The text
  is what still works when the key goes out by WhatsApp, when the camera will
  not focus, and when the man is not in the room.
- ⚠ **IT IS A LIVE SCANNER, AND THE FIRST BUILD'S REFUSAL TO BE ONE WAS WRONG.**
  The reasoning was sound and the result was unusable. The argument: any live
  scanner merges `<uses-permission android:name="android.permission.CAMERA"/>`
  into the manifest, and Android then REFUSES `ACTION_IMAGE_CAPTURE` until that
  permission is granted at run time — so photographing a bylaw page, which
  today opens the camera with no prompt at all, would start asking. Rather than
  spend that, the member PHOTOGRAPHED the square through `image_picker` and
  `zxing2` decoded it in Dart.

  It was tested end to end — encode, render, rotate 18°, add noise, crush to
  JPEG quality 60, decode — and every case passed. Then the association ran it
  once: «تفتح كاميرا عاديه بكامل الشاشه ولا تلتقط الـQR ولا تسجل الدخول».
  **Nobody takes a PICTURE of a code.** They point the phone at it. The decoder
  was never the problem; the interaction was, and no amount of decoding proof
  touches that. ⚠ **A complete test of the wrong interaction proves nothing
  about the feature** — which is why `key_qr_test` keeps the story in its header
  rather than quietly deleting it.

  So `mobile_scanner` is in, the camera permission with it, `zxing2`/`image`/
  `qr` are OUT (nothing inert left behind), and `key_qr.dart` is now the payload
  contract alone. ⚠ The cost is real and accepted: **photographing a bylaw page
  now asks for the camera once**. `image_picker` requests it itself when the
  manifest declares it, so no permission package is involved — `permission_handler`
  still does not build against this project's Gradle and is still not needed.
- **The payload is prefixed `adayl-key:`** and `keyFromQrPayload` refuses
  anything else. ⚠ Without the prefix every QR in the world — a receipt, a wifi
  card — would be fed to `redeem_adeel_code`, spending one of the five attempts
  an hour and answering «المفتاح غير صحيح» about something that was never a key.
- The scanner reads **QR only**, with `DetectionSpeed.noDuplicates`: narrowing
  the formats is what keeps the barcode on a tin of tomatoes from being read as
  a key, and the duplicate guard is what stops one square firing thirty times a
  second while the member holds the phone still. A QR that is not ours says so
  and **keeps scanning** rather than closing the camera on a man who pointed it
  at the wrong thing; a refused camera draws a sentence and the way out, never
  a black rectangle that reads as a broken app. `_done` latches on the first
  key, because `onDetect` goes on arriving while the page is popping and a
  second pop would take the screen underneath it.
- ⚠ **`AppColors.qrPaper` / `qrInk` are the only tokens `applyAppTheme` leaves
  alone.** A QR is read by a camera, not a person: it needs dark modules on a
  light quiet zone, and a square that politely inverted itself in الوضع الليلي
  is a square no phone can read. They are tokens rather than literals because
  `dark_render_test`'s sweep forbids a literal colour in a screen — and it was
  right to: the exception belongs in the palette where it can be read, not in a
  widget where it looks like an oversight.
- ⚠ **AND REBUILDING FOR IT EXPOSED A TRAP IN `build_apk.bat`.** The script
  printed «Build finished. 4 APK file(s) here» and listed every `.apk` in the
  folder — including three left by a `--split` build six weeks earlier. A plain
  `build_apk.bat` produces only the universal APK, so following the runbook's
  «distribute the arm64 one» after it would have put an August build on eight
  handsets. It now deletes that mode's previous copies before it copies, which
  is the same rule `bundle.sh` learned about `RESET_AND_APPLY.sql`: a generated
  file that survives into the next run is a trap, not a convenience. The runbook
  now says `build_apk.bat --split` and to look at the file's date anyway.

  ⚠ **AND CLEARING `apk\` WAS HALF THE FIX.** Flutter's own output folder keeps
  the previous build's artifacts too, the copy loop globs `*release*.apk` there,
  and **`copy` preserves the SOURCE timestamp** — so a universal APK from an
  earlier run reappeared in a freshly-cleaned folder wearing its old date. The
  script now clears `build\app\outputs\flutter-apk\*.apk` BEFORE the build as
  well, and the proof is the folder: three files, all stamped this minute, and
  the count says three rather than four. The closing «adb install» line also
  named `adayl-release.apk` after a `--split` build that never writes one.

  ⚠ **AND DO NOT EDIT A `.bat` WHILE IT IS RUNNING.** cmd reads a batch file
  line by line AS IT EXECUTES, from a byte offset — rewriting the file under it
  made it resume mid-line and try to run `NES`. Twice, on the same afternoon.
  The build itself had already succeeded both times; only the script's tail
  died, which is a confusing way to learn this.
- `test/key_qr_test.dart` pins **the contract, which is all a test can reach
  now**: the prefix both ways, a foreign QR refused, and — the one that matters
  — that what the admin's widget DRAWS is what the scanner accepts. Reading the
  square belongs to the phone's camera and no widget test owns one.
- **What WAS verified on a handset**, with a throwaway entry point
  (`lib/main_scan_probe.dart`, built, run, then deleted — the same method the
  bylaws camera was checked with in September): the scanner screen opens, the
  Arabic aiming frame and hint draw over the preview, **Android asks for the
  camera once** and the live preview runs after it is granted. ⚠ What could NOT
  be shown there is the READ: the emulator's virtual scene takes a poster image
  (`-virtualscene-poster wall=…`) but its camera cannot be aimed at it from the
  command line, and nothing else on that machine can hold a code in front of a
  lens. ML Kit decoding a standard QR is not the risk; the permission flow and
  the preview were, and both are now seen working.

## استلامُ المشروع قبل الإطلاق — ما فُحص وما وُجد (2026-09-19)

A delivery review before the association goes live. What it found, in the order
it matters:

- **`tool/rpc_lint.dart` is new** and is the fourth lint — see «Four custom
  lints». Every one of the app's **51 `.rpc()` call sites** was checked against
  the SQL that defines it: names, argument names, optional-vs-required. All
  pass; the tool was proved to bite by renaming one key.
- **Every view the app reads (19) and every column it filters or orders by** was
  checked against a replica of the live schema: all present, all granted to
  `authenticated`, none readable by `anon`, all `security_invoker`.
- **The empty-list crash class was looked for and is not there**: the four Dart
  casts with no null fallback (`movements`, `items`, `topDebtors`, `payments`)
  are all fed by `coalesce(…, '[]')` on the SQL side, verified by calling each
  function with parameters that return nothing.
- **The release APK was built, installed and run** — not merely built. R8 and
  resource shrinking are ON, and that is the one configuration no test exercises:
  it starts clean, draws the Arabic sign-in screen, carries its Supabase
  credentials, shows no dev-login button, and every plugin survives in the DEX
  (notifications, foreground service, audioplayers, webrtc, google-sign-in,
  secure-storage).

  ⚠ **CORRECTION (2026-10-03): the file installed that day was six weeks old.**
  `build_apk.bat` without `--split` writes only the universal APK, so
  `adayl-x86_64-release.apk` — the one installed on the emulator, and the one
  whose DEX was searched for plugin classes — was left over from an August
  build. The conclusions happen to still hold (today's build was installed and
  run on a device, dark mode included, with a clean log), but the method was
  wrong: **a check that names a FILE must confirm the file's date.** The script
  now deletes stale copies, which is the fix that keeps this from recurring.
- **`CHECK_PATCHES.sql` gained a «قبل الإطلاق» group** that asks what nothing
  else asks: can the LIVE database serve the app? All 49 RPC signatures callable,
  all 19 views readable, and no approved admin on a `.test` domain — the last
  one closes the `run_emulator.bat` password that is still in git history.
  `supabase/LAUNCH_CLOSE_DEV_ACCOUNT.sql` is the remedy, and it refuses to run
  if it would leave the association with no admin at all (both paths tested).
- **`supabase/BACKUP_EXPORT.sql`** — the whole ledger as one JSON cell (366 KB
  for the live-sized data), because the free tier keeps no restorable daily
  backup and one wrong statement in the SQL editor is otherwise final.
- The 497-check SQL suite, `flutter analyze`, all four lints and 832 tests pass.

## «صرف جماعي» تُطوى في شاشة الصندوق (2026-09-16 c)

Dart only. The collective vouchers at the foot of الصندوق now sit behind a
heading that opens and closes on tap — the same `GlassCard` + `AnimatedSize`
fold as «حركة العدايل» above them («اجعله في حاوية منطوية تفتح وتغلق بالضغط»).
The page is opened to read a balance, and two open lists pushed it off the first
screen.

⚠ **Its heading carries a COUNT, not an amount**, unlike the fold above it. That
one prints `v_member_net.totalNet`, which the SERVER computes for exactly the
rows underneath. There is no server total for collective vouchers alone —
`v_cash_summary.disbursed` is ALL money out, individual aid included — so a
figure here would be either a sum added up in Dart (money on binary floating
point) or the wrong number under the right heading. «الإنفاق حسب الوجه» on the
الصرف tab is where the outgoing totals live.

## التحديث الإجباري (2026-12-02)

`PATCH_20261202_force_update.sql` + `features/update/` + `SET_MIN_APP_BUILD.sql`.
`association_settings.min_app_build` (0 = no force, the default) and
`update_message`; `api_app_requirement()` answers any SIGNED-IN account.

- ⚠ **AN UPDATE MUST NEVER CLOSE THE APP** — the association's rule. The gate
  only shows a screen (`UpdateGate`, outermost in `MaterialApp.builder`, replacing
  the app so nothing polls underneath), and **fails open**: a failed request, a
  build number that cannot be read, or zero all leave the app running.
  `update_gate_test.dart` pins each.
- ⚠ **NOT CHECKED BEFORE SIGN-IN**: `anon` holds no function in this project and
  the lockdown asserts it. The sign-in screen is never blocked; the stop comes
  right after login.
- ⚠ **THE BUILD NUMBER IS THE PART AFTER `+` in `app/pubspec.yaml`.** It must be
  raised for every release, or a new APK is indistinguishable from the old one.
  Order: build and distribute, confirm it is installed, THEN run
  `SET_MIN_APP_BUILD.sql` — the reverse locks people out with nothing to install.

## ترقيم الإصدار (2026-12-02)

`app/pubspec.yaml` يكتب الإصدار هكذا: `01.00.RR+B`، كل جزء من رقمين. الجزء الأيمن RR
هو رقم الإصدار (01.00.01 ثم 01.00.02 ثم 01.00.03 …)، و`+B` رقم البناء الذي يقارنه
التحديث الإجباري. يُرفع الاثنان بواحد عند كل إصدار يُوزَّع، ولا يُعاد استخدام رقم بناء.
أول إصدار بهذا النظام `01.00.01+2`.

⚠ **رقم البناء على أندرويد يصل مضافًا إليه إزاحة المعالج** (+1000 armeabi-v7a،
+2000 arm64-v8a، +4000 x86_64) في الـAPK المنقسم، فالبناء 2 يظهر 2002. لذلك
`buildFromVersionCode` يأخذ الباقي على 1000، ويجب أن يبقى رقم البناء أقل من 1000.
بدونه كان البناء القديم (2001) يجتاز حدًّا أدنى قدره 2. `update_gate_test` يثبّت ذلك.

⚠ **ما يُوزَّع هو الملف الشامل `adayl-release.apk` (بدون `--split`).** في 2026-12-02 رفض
هاتف Samsung A07 (أندرويد 15، 64 بت) تثبيت `adayl-arm64-v8a-release.apk` برسالة «التطبيق
ليس مثبتًا» رغم أن الملف سليم (ثُبّت نسخة x86_64 منه على المحاكي) واشتغل الملف الشامل
فورًا. السبب الدقيق لم يُعرف، لذلك: لا تُرسل ملفًا مقسَّمًا لأحد. وما ورد أعلاه من
«وزّع الملف arm64» بعد `--split` ليس هو الطريق.

## قاعدة الإصدار: ثلاثة أشياء معًا (2026-12-02)

كل إصدار جديد يُوزَّع يتم هكذا، **كلها معًا ولا يُترك واحد منها**:

1. رفع رقم الإصدار في `app/pubspec.yaml` (`01.00.RR+B`، يزيد الاثنان بواحد).
2. بناء الـAPK الشامل: `build_apk.bat` (بدون `--split`).
3. بناء الموقع وضغطه: `build_web.bat` ← `app\build\adayl-web.zip`، ثم يُسحب الملف إلى
   `https://app.netlify.com/projects/adayl/deploys`. الرابط: `https://adayl.netlify.app`.

وبعدها تُحفظ التغييرات وتُرفع إلى GitHub. لا يُنشأ APK بدون تحديث الرابط ولا العكس.

⚠ **الموقع يُرفع مضغوطًا بشرطات مائلة للأمام فقط.** `Compress-Archive` في PowerShell 5.1
يكتب الشرطات المعكوسة، فيُسقط Netlify مجلدي `canvaskit` و`assets` ويظهر الموقع فارغًا. لذلك
`tool/zip_web.ps1`. وسحب المجلد نفسه إلى Netlify رفع الملفات ناقصة مرة، فلا يُستعمل.

⚠ **دخول Google على الويب** يمرّ بعميل Web في مشروع Google Cloud `adyl-dev`
(`581970576385-nc7vk2…`)، وليس بالعميل الذي في `run_emulator.bat` و`build_apk.bat`
(`891008495666-6bl9gct…`، وهو لأندرويد). يلزم:
 - `https://adayl.netlify.app` في **Authorized JavaScript origins** لعميل adayl-web؛
 - الرقمان في Supabase ← Providers ← Google ← **Client IDs** مفصولين بفاصلة؛
 - **Skip nonce checks** مفعّل: رمز Google على الويب يحمل nonce والتطبيق لا يرسله،
   فيرفض Supabase بـ«Passed nonce and nonce in id token should either both exist or not».
 - الموقع على Netlify مضبوط **Public**؛ الافتراضي Private ويطلب من الزائر دخول Netlify.
