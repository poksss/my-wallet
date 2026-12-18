import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/financial_math.dart';
import '../../../../core/utils/icon_color_helper.dart';
import '../../domain/entities/financial_report.dart';

class ExpenseBreakdownChart extends StatefulWidget {
  const ExpenseBreakdownChart({
    super.key,
    required this.items,
    required this.totalExpense,
    this.masked = false,
    this.onCategoryTap,
  });

  final List<CategoryBreakdownItem> items;
  final int totalExpense;
  final bool masked;
  final ValueChanged<CategoryBreakdownItem>? onCategoryTap;

  @override
  State<ExpenseBreakdownChart> createState() => _ExpenseBreakdownChartState();
}

class _ExpenseBreakdownChartState extends State<ExpenseBreakdownChart> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;

    if (widget.items.isEmpty || widget.totalExpense <= 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            'Belum ada pengeluaran pada periode ini.',
            style: theme.textTheme.bodySmall,
          ),
        ),
      );
    }

    final displayItems = widget.items.take(6).toList();
    final selected = (_touchedIndex != null && _touchedIndex! < displayItems.length)
        ? displayItems[_touchedIndex!]
        : null;

    return Row(
      children: [
        SizedBox(
          width: 146,
          height: 146,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 44,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions ||
                          response == null ||
                          response.touchedSection == null) {
                        return;
                      }
                      final idx = response.touchedSection!.touchedSectionIndex;
                      if (idx >= 0 && idx < displayItems.length) {
                        setState(() {
                          _touchedIndex = _touchedIndex == idx ? null : idx;
                        });
                      }
                    },
                  ),
                  sections: [
                    for (var i = 0; i < displayItems.length; i++)
                      PieChartSectionData(
                        value: displayItems[i].amount.toDouble(),
                        color: IconColorHelper.parseHex(displayItems[i].colorHex),
                        radius: _touchedIndex == i ? 28 : 22,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              SizedBox(
                width: 78,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selected?.categoryName ?? 'Total',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        CurrencyFormatter.formatCompactIdr(
                          selected?.amount ?? widget.totalExpense,
                          masked: widget.masked,
                        ),
                        maxLines: 1,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < displayItems.length; i++) ...[
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() {
                      _touchedIndex = _touchedIndex == i ? null : i;
                    });
                    widget.onCategoryTap?.call(displayItems[i]);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: _touchedIndex == i
                          ? semantic.surfaceVariant
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: IconColorHelper.parseHex(displayItems[i].colorHex),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            displayItems[i].categoryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          FinancialMath.formatPercent(
                            displayItems[i].percentage,
                            decimals: 0,
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
