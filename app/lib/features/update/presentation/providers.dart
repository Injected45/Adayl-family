import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/supabase/supabase_client_provider.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/update_repository.dart';
import '../domain/app_requirement.dart';

final Provider<UpdateRepository> updateRepositoryProvider =
    Provider<UpdateRepository>(
      (Ref ref) => UpdateRepository(ref.watch(supabaseClientProvider)),
    );

/// ⚠ ANDROID ADDS AN OFFSET PER CPU TYPE to a split APK's versionCode (+1000 for
///   armeabi-v7a, +2000 for arm64-v8a, +4000 for x86_64), and the plugin reports
///   that code. Build 2 therefore arrives as 2002 on the phones that matter, and a
///   plain comparison with the server's minimum would pass the OLD build 1 (2001)
///   for a minimum of 2. Reducing modulo 1000 recovers the number pubspec says,
///   for split and universal builds alike — so build numbers must stay below 1000.
int? buildFromVersionCode(int? code) => code == null ? null : code % 1000;

/// This handset's build number, or null when the platform will not say.
///
/// ⚠ NULL IS «DO NOT BLOCK». A number that cannot be read must never read as
///   zero, because zero is below every minimum and would stop a working phone.
final FutureProvider<int?> appBuildProvider = FutureProvider<int?>((
  Ref ref,
) async {
  try {
    final PackageInfo info = await PackageInfo.fromPlatform();
    return buildFromVersionCode(int.tryParse(info.buildNumber));
  } on Object {
    return null;
  }
});

/// The requirement, or null when it cannot be known — and null never blocks.
///
/// ⚠ FAIL OPEN, DELIBERATELY. A check that stopped the app whenever the network
///   hiccuped would turn every dropped connection into «update required», on
///   the one screen that offers no way past it. A genuinely old build simply
///   asks again at the next refresh.
///
/// It asks only once the account is signed in: the function is not granted to
/// `anon`, so a signed-out handset would be refused and read that as «fine».
final FutureProvider<AppRequirement?> appRequirementProvider =
    FutureProvider<AppRequirement?>((Ref ref) async {
      final AuthStage stage = ref.watch(
        authControllerProvider.select((AuthState s) => s.stage),
      );
      final bool signedIn =
          stage == AuthStage.signedIn ||
          stage == AuthStage.pending ||
          stage == AuthStage.suspended;
      if (!signedIn) return null;
      try {
        return await ref.watch(updateRepositoryProvider).requirement();
      } on Object {
        return null;
      }
    });
