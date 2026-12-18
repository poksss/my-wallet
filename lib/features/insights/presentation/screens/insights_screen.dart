import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/empty_state_view.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: const EmptyStateView(
        icon: Icons.pie_chart_rounded,
        title: 'Analitik & Perencanaan',
        description:
            'Laporan bulanan/tahunan, Budgets, Financial Goals, dan tren Net Worth akan diimplementasikan pada Phase 3–4.',
      ),
    );
  }
}
