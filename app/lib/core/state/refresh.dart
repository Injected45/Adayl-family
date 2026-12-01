import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/bylaws/presentation/providers.dart' as bylaws;
import '../../features/call/presentation/providers.dart' as call;
import '../../features/chat/presentation/providers.dart' as chat;
import '../../features/directory/presentation/providers.dart' as directory;
import '../../features/finance/presentation/providers.dart' as finance;
import '../../features/notifications/presentation/providers.dart' as notices;
import '../../features/oversight/presentation/providers.dart' as oversight;
import '../../features/proposals/presentation/providers.dart' as proposals;
import '../../features/update/presentation/providers.dart' as update;

/// Throws away every cached read so the next build refetches from the database.
///
/// WHY ONE FUNCTION RATHER THAN A REFRESH PER SCREEN: nothing in this app is
/// only local. A treasurer registering a payment moves the دفعة list, the
/// treasury, the register's debt column, the dashboard, the alerts and the audit
/// trail in the same transaction — so a refresh that reloads only the screen in
/// front of you leaves five other screens quietly stale, and stale money reads
/// as a bug in the ledger rather than a bug in the cache.
///
/// It is also what makes the button in the app bar honest: pressing it means
/// "everything you can see is what the database says right now", and that is
/// only true if it covers everything.
///
/// Riverpod discards the value and refetches on next watch, so a screen nobody
/// is looking at costs nothing — the request is only issued when it is rebuilt.
///
/// WHAT IT DOES NOT DO: it does not reload the app's CODE. A code change needs
/// hot reload from the host (VS Code's ⚡, or `r` in the `flutter run` console).
/// An app cannot patch itself from inside — see .vscode/launch.json.
void refreshAll(WidgetRef ref) {
  // Directory. The two `.family` providers are invalidated wholesale rather than
  // per-argument: `ref.invalidate(p)` on a family clears every instance, which
  // is what is wanted here — the عديل whose detail is cached may be exactly the
  // one whose balance just moved.
  ref.invalidate(directory.adeelsProvider);
  ref.invalidate(directory.adeelDetailProvider);
  ref.invalidate(directory.statementProvider);
  ref.invalidate(directory.receivablesProvider);
  ref.invalidate(directory.settingsProvider);
  ref.invalidate(directory.officialsProvider);

  // ⚠ AND WHAT THE ASSOCIATION GAVE HIM. This was missing, and it is what
  //   sent us looking through the database for an afternoon: a voucher was
  //   recorded for a member, the admin saw it in الصندوق, and the member’s
  //   «مصروفات للمشترك» stayed empty — through the refresh button, through
  //   the automatic refresh, and through closing and reopening the screen.
  //
  //   adeelAidProvider is a `.family` and NOT autoDispose, so once it had
  //   answered "no vouchers" it kept answering that for the life of the app.
  //   Every check we ran against Postgres came back healthy, because Postgres
  //   was healthy — the stale answer was in the phone.
  ref.invalidate(finance.adeelAidProvider);
  // And what it gave everyone else — the same screen, the other direction.
  ref.invalidate(finance.aidOthersProvider);
  // And the membership-value screen, which reads both sides at once.
  ref.invalidate(finance.memberValueProvider);

  // Finance.
  ref.invalidate(finance.paymentsProvider);
  ref.invalidate(finance.cashSummaryProvider);
  ref.invalidate(finance.cashMovementsProvider);
  // «حركة العدايل» — every member's net moves with the same receipt.
  ref.invalidate(finance.memberNetProvider);
  // Money OUT. The voucher list and the spend-by-heading panel move together
  // with every disbursement and every reversal.
  ref.invalidate(finance.disbursementsProvider);
  ref.invalidate(finance.expenseByCategoryProvider);
  // What the member is shown of the association’s position. Same figures,
  // different reader — and it went stale the same way.
  ref.invalidate(directory.associationFinanceProvider);
  ref.invalidate(directory.arrearsBoardProvider);
  // Which month may be closed next. It changes the moment one is closed, and
  // a stale answer offers a month that rule 15a will refuse.
  ref.invalidate(finance.closablePeriodsProvider);

  // The board’s inbox of private conversations. The messages themselves have
  // their own clock; this is the LIST, which nothing else refreshes.
  ref.invalidate(chat.chatThreadsProvider);

  // الإشعارات — the list. Its badge has its own clock and is exempt, like the
  // chat's; the LIST is what a pull on that screen must bring back.
  ref.invalidate(notices.noticesProvider);

  ref.invalidate(bylaws.bylawPagesProvider);
  ref.invalidate(proposals.proposalsProvider);

  // ⚠ WHO MAY BE CALLED CHANGES WITHOUT ANYBODY ON THIS PHONE DOING
  //   ANYTHING. api_call_directory lists only men whose app is bound to a
  //   handset, so a member appears in it the moment he redeems his key —
  //   somewhere else, on another phone. Left cached, the man who was told
  //   «لا يوجد مشترك فعّل تطبيقه» would go on being told it after the whole
  //   association had joined.
  ref.invalidate(call.callDirectoryProvider);

  // Oversight.
  ref.invalidate(oversight.dashboardProvider);
  ref.invalidate(oversight.reportProvider);
  ref.invalidate(oversight.auditProvider);
  ref.invalidate(oversight.usersProvider);
  ref.invalidate(oversight.editableSettingsProvider);

  ref.invalidate(update.appRequirementProvider);
}
