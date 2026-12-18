import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/empty_state_view.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts')),
      body: const EmptyStateView(
        icon: Icons.account_balance_wallet_rounded,
        title: 'Rekening & Dompet',
        description:
            'Manajemen rekening Bank, E-Wallet, Cash, dan Savings beserta saldo otomatis akan diimplementasikan pada Phase 2.',
      ),
    );
  }
}
