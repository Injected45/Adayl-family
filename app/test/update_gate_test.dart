import 'package:family_app/core/config/theme.dart';
import 'package:family_app/core/l10n/latin_digit_localizations.dart';
import 'package:family_app/features/update/domain/app_requirement.dart';
import 'package:family_app/features/update/presentation/providers.dart';
import 'package:family_app/features/update/presentation/update_gate.dart';
import 'package:family_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// ── التحديث الإجباري ────────────────────────────────────────────────────────
/// The rule the association stated: **an update must never close the app**.
/// So the gate only ever SHOWS something, and every doubt — a failed request, a
/// build number that cannot be read, a zero — leaves the app running.
///
/// ⚠ Mounted at the real root shape (above the Navigator, no Scaffold), because
///   a Tooltip or a missing Material there would take the app down on exactly
///   the handset that is being told to update.
Future<void> _pump(
  WidgetTester t, {
  required Future<AppRequirement?> need,
  required Future<int?> build,
}) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        appRequirementProvider.overrideWith((Ref _) => need),
        appBuildProvider.overrideWith((Ref _) => build),
      ],
      child: MaterialApp(
        theme: buildAppTheme(),
        locale: const Locale('ar'),
        localizationsDelegates: latinDigitDelegates(L.localizationsDelegates),
        supportedLocales: L.supportedLocales,
        builder: (BuildContext _, Widget? child) =>
            UpdateGate(child: child ?? const SizedBox.shrink()),
        home: const Scaffold(body: Text('the app')),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  test('⚠ a split APK''s versionCode is reduced to the pubspec build number', () {
    expect(buildFromVersionCode(2), 2, reason: 'universal');
    expect(buildFromVersionCode(1002), 2, reason: 'armeabi-v7a');
    expect(buildFromVersionCode(2002), 2, reason: 'arm64-v8a');
    expect(buildFromVersionCode(4002), 2, reason: 'x86_64');
    expect(buildFromVersionCode(2001), 1, reason: 'the old build stays older');
    expect(buildFromVersionCode(null), isNull);
  });

  test('zero is «no force», whatever the build', () {
    expect(const AppRequirement(minBuild: 0).blocks(0), isFalse);
    expect(const AppRequirement(minBuild: 0).blocks(99), isFalse);
  });

  test('builds are compared as numbers, so 10 is newer than 9', () {
    expect(const AppRequirement(minBuild: 10).blocks(9), isTrue);
    expect(const AppRequirement(minBuild: 9).blocks(10), isFalse);
    expect(const AppRequirement(minBuild: 7).blocks(7), isFalse);
  });

  testWidgets('an older build is stopped, with the update sentence', (t) async {
    await _pump(
      t,
      need: Future<AppRequirement?>.value(const AppRequirement(minBuild: 5)),
      build: Future<int?>.value(3),
    );
    expect(find.text('the app'), findsNothing);
    expect(find.text('يلزم تحديث التطبيق'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the administration\'s own words replace the standard ones', (
    t,
  ) async {
    await _pump(
      t,
      need: Future<AppRequirement?>.value(
        const AppRequirement(minBuild: 5, message: 'اطلب الملف من المدير'),
      ),
      build: Future<int?>.value(1),
    );
    expect(find.text('اطلب الملف من المدير'), findsOneWidget);
  });

  testWidgets('a current build runs', (t) async {
    await _pump(
      t,
      need: Future<AppRequirement?>.value(const AppRequirement(minBuild: 5)),
      build: Future<int?>.value(5),
    );
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('⚠ nothing known -> the app runs, never stopped', (t) async {
    await _pump(
      t,
      need: Future<AppRequirement?>.value(null),
      build: Future<int?>.value(1),
    );
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('⚠ a build number that cannot be read -> the app runs', (t) async {
    await _pump(
      t,
      need: Future<AppRequirement?>.value(const AppRequirement(minBuild: 5)),
      build: Future<int?>.value(null),
    );
    expect(find.text('the app'), findsOneWidget);
  });
}
