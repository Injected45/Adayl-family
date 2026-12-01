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

/// This handset's build number, or null when the platform will not say.
///
/// ⚠ NULL IS «DO NOT BLOCK». A number that cannot be read must never read as
///   zero, because zero is below every minimum and would stop a working phone.
final FutureProvider<int?> appBuildProvider = FutureProvider<int?>((
  Ref ref,
) async {
  try {
    final PackageInfo info = await PackageInfo.fromPlatform();
    return int.tryParse(info.buildNumber);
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
