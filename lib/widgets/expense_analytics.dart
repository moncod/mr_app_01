import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../controllers/expense_controller.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Displays a Pie Chart (by category) and a Bar Chart (spending trends)
/// that both react to the active time filter and category filter.
class ExpenseAnalytics extends StatefulWidget {
  const ExpenseAnalytics({super.key});

  @override
  State<ExpenseAnalytics> createState() => _ExpenseAnalyticsState();
}

class _ExpenseAnalyticsState extends State<ExpenseAnalytics>
    with SingleTickerProviderStateMixin {
  // 0 = Pie Chart, 1 = Bar Chart
  int _activeTab = 0;
  int _touchedPieIndex = -1;

  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() => _activeTab = _tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ExpenseController>(
      builder: (context, controller, _) {
        final expenses = controller.filteredExpenses;
        final categoryTotals = controller.categoryTotals;
        final total = controller.filteredTotal;

        return Container(
          margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(controller),
              _buildTabBar(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: child,
                ),
                child: _activeTab == 0
                    ? _buildPieSection(
                        key: const ValueKey('pie'),
                        categoryTotals: categoryTotals,
                        total: total,
                      )
                    : _buildBarSection(
                        key: const ValueKey('bar'),
                        controller: controller,
                        expenses: expenses,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────────

  Widget _buildHeader(ExpenseController controller) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.bar_chart_rounded,
              color: AppTheme.primaryColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Expense Analytics',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A1A2E),
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab Bar ───────────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFF0F0F8),
          borderRadius: BorderRadius.circular(12),
        ),
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            color: AppTheme.primaryColor,
            borderRadius: BorderRadius.circular(10),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelColor: Colors.white,
          unselectedLabelColor: const Color(0xFF6B6B8A),
          labelStyle: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
          tabs: const [
            Tab(text: 'By Category'),
            Tab(text: 'Trends'),
          ],
        ),
      ),
    );
  }

  // ── Pie Chart Section ─────────────────────────────────────────────────────────

  Widget _buildPieSection({
    required Key key,
    required Map<ExpenseCategory, double> categoryTotals,
    required double total,
  }) {
    if (categoryTotals.isEmpty) {
      return _buildEmptyChart(key: key);
    }

    final sections = _buildPieSections(categoryTotals, total);

    return Padding(
      key: key,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sections: sections,
                    centerSpaceRadius: 60,
                    sectionsSpace: 3,
                    pieTouchData: PieTouchData(
                      touchCallback: (event, response) {
                        setState(() {
                          if (!event.isInterestedForInteractions ||
                              response == null ||
                              response.touchedSection == null) {
                            _touchedPieIndex = -1;
                            return;
                          }
                          _touchedPieIndex =
                              response.touchedSection!.touchedSectionIndex;
                        });
                      },
                    ),
                  ),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOut,
                ),
                // Center label
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Total',
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: const Color(0xFF9A9AB0),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      Formatters.shortCurrency(total),
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1A1A2E),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildPieLegend(categoryTotals, total),
        ],
      ),
    );
  }

  List<PieChartSectionData> _buildPieSections(
    Map<ExpenseCategory, double> categoryTotals,
    double total,
  ) {
    final entries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return entries.asMap().entries.map((mapEntry) {
      final index = mapEntry.key;
      final entry = mapEntry.value;
      final percentage = total > 0 ? (entry.value / total * 100) : 0.0;
      final isTouched = index == _touchedPieIndex;
      final radius = isTouched ? 60.0 : 50.0;

      return PieChartSectionData(
        color: entry.key.color,
        value: entry.value,
        title: isTouched ? '${percentage.toStringAsFixed(1)}%' : '',
        radius: radius,
        titleStyle: GoogleFonts.poppins(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        badgeWidget: isTouched
            ? null
            : null,
      );
    }).toList();
  }

  Widget _buildPieLegend(
    Map<ExpenseCategory, double> categoryTotals,
    double total,
  ) {
    final entries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: entries.map((entry) {
        final percentage = total > 0 ? (entry.value / total * 100) : 0.0;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: entry.key.color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: entry.key.color.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: entry.key.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                entry.key.label,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '${percentage.toStringAsFixed(0)}%',
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: entry.key.color,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ── Bar Chart Section ─────────────────────────────────────────────────────────

  Widget _buildBarSection({
    required Key key,
    required ExpenseController controller,
    required List<Expense> expenses,
  }) {
    if (expenses.isEmpty) {
      return _buildEmptyChart(key: key);
    }

    final isWeeklyView = controller.activeFilter == ExpenseFilter.today ||
        controller.activeFilter == ExpenseFilter.thisWeek;

    final barData = isWeeklyView
        ? _buildWeeklyBarData(expenses)
        : _buildMonthlyBarData(expenses);

    if (barData.isEmpty) {
      return _buildEmptyChart(key: key);
    }

    final maxY = barData.map((d) => d.value).reduce((a, b) => a > b ? a : b);
    final yInterval = _niceInterval(maxY);

    return Padding(
      key: key,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isWeeklyView ? 'Daily Spending (This Week)' : 'Monthly Spending',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF9A9AB0),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY * 1.2,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => const Color(0xFF1A1A2E),
                    tooltipBorderRadius: BorderRadius.circular(8),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        Formatters.shortCurrency(rod.toY),
                        GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= barData.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            barData[index].label,
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              color: const Color(0xFF9A9AB0),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        );
                      },
                      reservedSize: 28,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: yInterval,
                      getTitlesWidget: (value, meta) {
                        if (value == 0) return const SizedBox.shrink();
                        return Text(
                          _compactCurrency(value),
                          style: GoogleFonts.poppins(
                            fontSize: 9,
                            color: const Color(0xFF9A9AB0),
                          ),
                        );
                      },
                      reservedSize: 36,
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: yInterval,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: const Color(0xFFEEEEF5),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: barData.asMap().entries.map((entry) {
                  final index = entry.key;
                  final data = entry.value;
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: data.value,
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryColor,
                            AppTheme.primaryLight,
                          ],
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                        ),
                        width: isWeeklyView ? 28 : 18,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxY * 1.2,
                          color: const Color(0xFFF0F0F8),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
            ),
          ),
        ],
      ),
    );
  }

  // ── Bar Data Builders ─────────────────────────────────────────────────────────

  List<_BarEntry> _buildWeeklyBarData(List<Expense> expenses) {
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final weekStart = DateTime(
        startOfWeek.year, startOfWeek.month, startOfWeek.day);

    final totals = List<double>.filled(7, 0.0);
    for (final e in expenses) {
      final diff = DateTime(e.date.year, e.date.month, e.date.day)
          .difference(weekStart)
          .inDays;
      if (diff >= 0 && diff < 7) {
        totals[diff] += e.amount;
      }
    }

    return List.generate(
      7,
      (i) => _BarEntry(label: dayLabels[i], value: totals[i]),
    );
  }

  List<_BarEntry> _buildMonthlyBarData(List<Expense> expenses) {
    // Group by month for the last 6 months
    final now = DateTime.now();
    final months = <DateTime>[];
    for (int i = 5; i >= 0; i--) {
      final m = DateTime(now.year, now.month - i, 1);
      months.add(m);
    }

    final totals = <DateTime, double>{};
    for (final m in months) {
      totals[m] = 0.0;
    }

    for (final e in expenses) {
      final key = DateTime(e.date.year, e.date.month, 1);
      if (totals.containsKey(key)) {
        totals[key] = (totals[key] ?? 0) + e.amount;
      }
    }

    return months.map((m) {
      final label = _shortMonthLabel(m.month);
      return _BarEntry(label: label, value: totals[m] ?? 0.0);
    }).toList();
  }

  // ── Empty State ───────────────────────────────────────────────────────────────

  Widget _buildEmptyChart({required Key key}) {
    return Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.insert_chart_outlined_rounded,
              size: 48,
              color: AppTheme.primaryColor.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 12),
            Text(
              'No data to display',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: const Color(0xFF9A9AB0),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Add expenses to see your analytics.',
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: const Color(0xFFB0B0C0),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  String _shortMonthLabel(int month) {
    const labels = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return labels[month - 1];
  }

  double _niceInterval(double maxY) {
    if (maxY <= 0) return 1;
    final raw = maxY / 4;
    final magnitude = (raw == 0) ? 1 : (raw.abs()).toString().length - 1;
    final factor = _pow10(magnitude);
    return ((raw / factor).ceil() * factor).toDouble();
  }

  double _pow10(int exp) {
    double result = 1;
    for (int i = 0; i < exp; i++) {
      result *= 10;
    }
    return result;
  }

  String _compactCurrency(double value) {
    if (value >= 1000) {
      return '\$${(value / 1000).toStringAsFixed(1)}k';
    }
    return '\$${value.toStringAsFixed(0)}';
  }
}

// ── Data Model ────────────────────────────────────────────────────────────────

class _BarEntry {
  final String label;
  final double value;
  const _BarEntry({required this.label, required this.value});
}
