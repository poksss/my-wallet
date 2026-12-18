import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/app_exception.dart';

typedef BackupMigrationStep = Map<String, dynamic> Function(
  Map<String, dynamic> payload,
);

/// Handles cross-version JSON backup compatibility per `docs/07-security-and-backup.md`
/// and `docs/10-database-evolution.md`.
class BackupPayloadMigrator {
  BackupPayloadMigrator({
    int? currentSchemaVersion,
    Map<int, BackupMigrationStep>? steps,
  })  : currentSchemaVersion =
            currentSchemaVersion ?? AppConstants.databaseSchemaVersion,
        _steps = steps ?? const {};

  final int currentSchemaVersion;
  final Map<int, BackupMigrationStep> _steps;

  /// Validates [backupSchemaVersion] against [currentSchemaVersion] and runs
  /// incremental migration steps (`v -> v+1`) when restoring an older backup.
  Map<String, dynamic> migrateIfNeeded({
    required Map<String, dynamic> payload,
    required int backupSchemaVersion,
  }) {
    if (backupSchemaVersion <= 0) {
      throw const ValidationException(
        'Versi skema backup tidak valid.',
      );
    }

    if (backupSchemaVersion > currentSchemaVersion) {
      throw ValidationException(
        'File backup ini dibuat oleh versi aplikasi yang lebih baru '
        '(Schema v$backupSchemaVersion > v$currentSchemaVersion). '
        'Silakan perbarui aplikasi terlebih dahulu.',
      );
    }

    var current = Map<String, dynamic>.from(payload);
    for (var v = backupSchemaVersion; v < currentSchemaVersion; v++) {
      final step = _steps[v];
      if (step == null) {
        throw ValidationException(
          'Migrasi backup dari Schema v$v ke v${v + 1} belum tersedia.',
        );
      }
      current = step(current);
    }
    return current;
  }
}
