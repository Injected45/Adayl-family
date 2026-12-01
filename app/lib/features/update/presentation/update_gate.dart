import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/theme.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/app_requirement.dart';
import 'providers.dart';

/// Stops an out-of-date build from going any further.
///
/// ⚠ IT REPLACES THE APP RATHER THAN COVERING IT. A stopped handset must not
///   keep polling, ringing or showing notices underneath a message saying it
///   cannot be used, and nothing behind it should be reachable by a gesture.
///
/// ⚠ IT LIVES ABOVE THE NAVIGATOR, so nothing here may need an Overlay: no
///   Tooltip, no showDialog. CenteredMessage already honours that.
class UpdateGate extends ConsumerWidget {
  const UpdateGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppRequirement? need = ref.watch(appRequirementProvider).valueOrNull;
    final int? build = ref.watch(appBuildProvider).valueOrNull;

    if (need == null || build == null || !need.blocks(build)) return child;

    final L l = L.of(context);
    return CenteredMessage(
      icon: Icons.system_update,
      iconColor: AppColors.warning,
      title: l.updateRequiredTitle,
      body: need.message.trim().isEmpty ? l.updateRequiredBody : need.message,
      footnote: l.updateRequiredVersion('$build'),
    );
  }
}
