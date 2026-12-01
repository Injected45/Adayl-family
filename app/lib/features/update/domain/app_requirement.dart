/// What the server says the app must be at least, and what to tell a handset
/// that is not.
///
/// ⚠ ZERO MEANS «NO FORCE», and it is the default in the database: running the
///   patch alone locks nobody out. A man is stopped only after the association
///   has deliberately put a number there.
class AppRequirement {
  const AppRequirement({required this.minBuild, this.message = ''});

  /// The lowest build number (the part after `+` in pubspec's version) that may
  /// run. Compared as integers, never as strings: «10» must be newer than «9».
  final int minBuild;

  /// Free text the administration wrote for the stopped handset; empty means
  /// «use the standard sentence».
  final String message;

  bool blocks(int build) => minBuild > 0 && build < minBuild;

  factory AppRequirement.fromJson(Map<String, dynamic> json) => AppRequirement(
    minBuild: (json['minBuild'] as num?)?.toInt() ?? 0,
    message: (json['message'] as String?) ?? '',
  );
}
