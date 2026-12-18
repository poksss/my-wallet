import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../constants/app_constants.dart';
import 'database_key_manager.dart';

/// Opens the encrypted SQLite (SQLCipher via sqlite3 v3 native hooks) database
/// in a background isolate so I/O and encryption never block the UI thread.
LazyDatabase openEncryptedDatabase({DatabaseKeyManager? keyManager}) {
  final manager = keyManager ?? DatabaseKeyManager();

  return LazyDatabase(() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final dbFile = File(p.join(docsDir.path, AppConstants.databaseFileName));
    final hexKey = await manager.getOrCreateEncryptionKey();

    return NativeDatabase.createInBackground(
      dbFile,
      setup: (rawDb) {
        // Verify SQLCipher binary is loaded (guards against silent fallback to plaintext SQLite).
        final cipherVersion = rawDb.select('PRAGMA cipher_version;');
        if (cipherVersion.isEmpty) {
          throw StateError(
            'SQLCipher native library failed to load; refusing to open plaintext DB.',
          );
        }
        rawDb.execute("PRAGMA key = \"x'$hexKey'\";");
        rawDb.execute('PRAGMA journal_mode = WAL;');
        rawDb.execute('PRAGMA synchronous = NORMAL;');
        rawDb.execute('PRAGMA foreign_keys = ON;');
      },
    );
  });
}

/// Opens an in-memory SQLite database for fast, isolated unit & integration tests.
QueryExecutor openInMemoryDatabase() {
  return NativeDatabase.memory(
    setup: (rawDb) {
      rawDb.execute('PRAGMA foreign_keys = ON;');
    },
  );
}
