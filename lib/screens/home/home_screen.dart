import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../controllers/expense_controller.dart';
import '../../models/expense.dart';
import '../../models/expense_category.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../controllers/notification_controller.dart';
import '../../widgets/app_sidebar.dart';
// import '../../widgets/banner_ad_widget.dart';
import '../../widgets/expense_analytics.dart';
import '../../widgets/expense_list_tile.dart';
import '../../widgets/export_bottom_sheet.dart';
import '../../widgets/summary_card.dart';
import '../add_expense/add_expense_screen.dart';
import '../notifications/notification_inbox_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.darkSurface : AppTheme.surfaceColor;
    final cardBg = isDark ? AppTheme.darkCard : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      drawer: const AppSidebar(),
      // ── Banner Ad ──────────────────────────────────────────────────────────
      bottomNavigationBar: const SafeArea(
        top: false,
        child: Text('BannerAdWidget()'),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Builder(
              builder: (scaffoldCtx) =>
                  _buildHeader(scaffoldCtx, isDark, cardBg),
            ),
            Expanded(
              child: Consumer<ExpenseController>(
                builder: (context, controller, _) {
                  return CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                          child: SummaryCard(
                            totalExpenses: controller.filteredTotal,
                            totalIncome: 0,
                            periodLabel: _periodLabel(controller.activeFilter),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _buildFilterChips(context, controller, isDark, cardBg),
                      ),
                      SliverToBoxAdapter(
                        child: _buildCategoryFilter(context, controller, isDark, cardBg),
                      ),
                      // ── Analytics Section ──────────────────────────────────
                      const SliverToBoxAdapter(
                        child: ExpenseAnalytics(),
                      ),
                      SliverToBoxAdapter(
                        child: _buildSectionHeader(
                          context,
                          'recent_transactions'.tr(),
                          controller.filteredExpenses.length,
                          isDark,
                        ),
                      ),
                      if (controller.filteredExpenses.isEmpty)
                        SliverToBoxAdapter(
                          child: _buildEmptyState(context, isDark),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 130),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final expense =
                                    controller.filteredExpenses[index];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: ExpenseListTile(
                                    expense: expense,
                                    onTap: () =>
                                        _openEditScreen(context, expense),
                                    onDelete: () =>
                                        controller.deleteExpense(expense.id),
                                  ),
                                );
                              },
                              childCount: controller.filteredExpenses.length,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddScreen(context),
        label: Text(
          'add'.tr(),
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 6,
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────────

  Widget _buildHeader(BuildContext context, bool isDark, Color cardBg) {
    final now = DateTime.now();
    final textColor = isDark ? AppTheme.darkText : const Color(0xFF1A1A2E);
    final subtextColor = isDark ? AppTheme.darkSubtext : const Color(0xFF9A9AB0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // ── Menu button ──────────────────────────────────────────────────────
          GestureDetector(
            onTap: () => Scaffold.of(context).openDrawer(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.menu_rounded,
                size: 20,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // ── Title ────────────────────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting(),
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: subtextColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'my_expenses'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Notification bell ──────────────────────────────────────────
              Consumer<NotificationController>(
                builder: (context, notifCtrl, _) {
                  final count = notifCtrl.unreadCount;
                  return GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) =>
                              const NotificationInboxScreen()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Icon(
                            Icons.notifications_outlined,
                            size: 20,
                            color: AppTheme.primaryColor,
                          ),
                          if (count > 0)
                            Positioned(
                              top: -4,
                              right: -4,
                              child: Container(
                                width: 16,
                                height: 16,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFF6B6B),
                                  shape: BoxShape.circle,
                                ),
                                child: Center(
                                  child: Text(
                                    count > 9 ? '9+' : '$count',
                                    style: GoogleFonts.poppins(
                                      fontSize: 8,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(width: 8),
              // ── Export button ──────────────────────────────────────────────
              GestureDetector(
                onTap: () => ExportBottomSheet.show(context),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.upload_file_rounded,
                    size: 20,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // ── Month badge ────────────────────────────────────────────────
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        size: 16, color: AppTheme.primaryColor),
                    const SizedBox(width: 6),
                    Text(
                      Formatters.monthYear(now),
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppTheme.darkText : const Color(0xFF1A1A2E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Time Filter Chips ─────────────────────────────────────────────────────────

  Widget _buildFilterChips(
      BuildContext context, ExpenseController controller, bool isDark, Color cardBg) {
    final filters = [
      (ExpenseFilter.today, 'today'.tr()),
      (ExpenseFilter.thisWeek, 'this_week'.tr()),
      (ExpenseFilter.thisMonth, 'this_month'.tr()),
      (ExpenseFilter.all, 'all_time'.tr()),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: filters.map((f) {
            final isSelected = controller.activeFilter == f.$1;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => controller.setFilter(f.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppTheme.primaryColor : cardBg,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color:
                                  AppTheme.primaryColor.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            )
                          ]
                        : [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            )
                          ],
                  ),
                  child: Text(
                    f.$2,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? AppTheme.darkSubtext : const Color(0xFF6B6B8A)),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Category Filter ───────────────────────────────────────────────────────────

  Widget _buildCategoryFilter(
      BuildContext context, ExpenseController controller, bool isDark, Color cardBg) {
    final categories = [null, ...ExpenseCategory.values];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: categories.map((cat) {
            final isSelected = controller.selectedCategory == cat;
            final color = cat?.color ?? AppTheme.primaryColor;
            final icon = cat?.icon ?? Icons.grid_view_rounded;
            final label = cat?.label ?? 'all'.tr();

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => controller.setCategoryFilter(cat),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? color.withValues(alpha: 0.15)
                        : cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? color : Colors.transparent,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      )
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(icon,
                          size: 15,
                          color: isSelected
                              ? color
                              : (isDark ? AppTheme.darkSubtext : const Color(0xFF9A9AB0))),
                      const SizedBox(width: 6),
                      Text(
                        label,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? color
                              : (isDark ? AppTheme.darkSubtext : const Color(0xFF6B6B8A)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Section Header ────────────────────────────────────────────────────────────

  Widget _buildSectionHeader(
      BuildContext context, String title, int count, bool isDark) {
    final textColor = isDark ? AppTheme.darkText : const Color(0xFF1A1A2E);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$count ${'items'.tr()}',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Empty State ───────────────────────────────────────────────────────────────

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    final textColor = isDark ? AppTheme.darkText : const Color(0xFF1A1A2E);
    final subtextColor = isDark ? AppTheme.darkSubtext : const Color(0xFF9A9AB0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 40),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              size: 36,
              color: AppTheme.primaryColor,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'no_expenses_yet'.tr(),
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'no_expenses_hint'.tr(),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: subtextColor,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  // ── Navigation ────────────────────────────────────────────────────────────────

  void _openAddScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
    );
  }

  void _openEditScreen(BuildContext context, Expense expense) {
    Navigator.of(context).push(
      MaterialPageRoute(
          builder: (_) => AddExpenseScreen(expenseToEdit: expense)),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'greeting_morning'.tr();
    if (hour < 17) return 'greeting_afternoon'.tr();
    return 'greeting_evening'.tr();
  }

  String _periodLabel(ExpenseFilter filter) {
    switch (filter) {
      case ExpenseFilter.today:
        return 'today'.tr();
      case ExpenseFilter.thisWeek:
        return 'this_week'.tr();
      case ExpenseFilter.thisMonth:
        return Formatters.monthYear(DateTime.now());
      case ExpenseFilter.all:
        return 'all_time'.tr();
    }
  }
}
