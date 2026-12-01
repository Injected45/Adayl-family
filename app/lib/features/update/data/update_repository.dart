import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_failures.dart';
import '../domain/app_requirement.dart';

class UpdateRepository {
  UpdateRepository(this._db);

  final SupabaseClient _db;

  /// `api_app_requirement()` — answered to any signed-in account. It is not
  /// callable before sign-in: this project grants `anon` nothing at all.
  Future<AppRequirement> requirement() => SupabaseFailures.guard(() async {
    final dynamic row = await _db.rpc<dynamic>('api_app_requirement');
    if (row is! Map) return const AppRequirement(minBuild: 0);
    return AppRequirement.fromJson(row.cast<String, dynamic>());
  });
}
