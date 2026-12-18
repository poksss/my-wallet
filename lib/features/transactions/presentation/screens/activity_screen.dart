import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/empty_state_view.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: const EmptyStateView(
        icon: Icons.receipt_long_rounded,
        title: 'Riwayat Transaksi',
        description:
            'Pencatatan Income, Expense, Transfer, filter, dan pencarian akan diimplementasikan pada Phase 2.',
      ),
    );
  }
}
