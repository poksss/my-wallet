import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_wallet/app.dart';
import 'package:my_wallet/core/database/app_database.dart';
import 'package:my_wallet/core/database/database_connection.dart';
import 'package:my_wallet/core/providers/core_providers.dart';

void main() {
  testWidgets('renders 5-tab navigation shell and switches tabs cleanly', (tester) async {
    final testDb = AppDatabase.forTesting(openInMemoryDatabase());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(testDb),
        ],
        child: const MyWalletApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsWidgets);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('Accounts'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Total Kekayaan Bersih'), findsOneWidget);

    await tester.tap(find.text('Accounts'));
    await tester.pumpAndSettle();
    expect(find.text('Belum Ada Rekening'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Mode Tampilan'), findsOneWidget);

    // Unmount widget tree before closing DB to cleanly dispose Drift stream listeners.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await testDb.close();
  });
}
