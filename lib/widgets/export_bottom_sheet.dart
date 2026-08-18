import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../controllers/expense_controller.dart';
import '../services/export_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// A modal bottom sheet that lets the user export their expense data
/// as a PDF report or a CSV spreadsheet.
class ExportBottomSheet extends StatefulWidget {
  const ExportBottomSheet({super.key});

  @override
  State<ExportBottomSheet> createState() => _ExportBottomSheetState();

  /// Convenience method to show the sheet.
  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ExportBottomSheet(),
    );
  }
}

class _ExportBottomSheetState extends State<ExportBottomSheet> {
  bool _exportingPdf = false;
  bool _exportingCsv = false;

  @override
  Widget build(BuildContext context) {
    final controller = context.read<ExpenseController>();
    final expenses = controller.allExpenses; // always export ALL data
    final periodLabel = 'All Time (${expenses.length} transactions)';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Drag handle ──────────────────────────────────────────────────────
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFE0E0EE),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // ── Title ────────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.upload_file_rounded,
                    color: AppTheme.primaryColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Export Report',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1A1A2E),
                      ),
                    ),
                    Text(
                      '${expenses.length} transactions · ${Formatters.shortCurrency(controller.grandTotal)}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: const Color(0xFF9A9AB0),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Divider ──────────────────────────────────────────────────────────
          const Divider(height: 1, color: Color(0xFFF0F0F8)),
          const SizedBox(height: 20),

          // ── Export options ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                _ExportOptionTile(
                  icon: Icons.picture_as_pdf_rounded,
                  iconColor: const Color(0xFFFF6B6B),
                  iconBg: const Color(0xFFFF6B6B),
                  title: 'Export as PDF',
                  subtitle: 'Formatted report with charts & tables',
                  isLoading: _exportingPdf,
                  onTap: expenses.isEmpty
                      ? null
                      : () => _doExport(
                            isPdf: true,
                            expenses: expenses,
                            periodLabel: periodLabel,
                          ),
                ),
                const SizedBox(height: 12),
                _ExportOptionTile(
                  icon: Icons.table_chart_rounded,
                  iconColor: const Color(0xFF06D6A0),
                  iconBg: const Color(0xFF06D6A0),
                  title: 'Export as CSV',
                  subtitle: 'Spreadsheet compatible with Excel & Sheets',
                  isLoading: _exportingCsv,
                  onTap: expenses.isEmpty
                      ? null
                      : () => _doExport(
                            isPdf: false,
                            expenses: expenses,
                            periodLabel: periodLabel,
                          ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Empty state note ─────────────────────────────────────────────────
          if (expenses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3CD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: Color(0xFFFF9F1C), size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Add some expenses first to generate a report.',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: const Color(0xFF7A5C00),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _doExport({
    required bool isPdf,
    required expenses,
    required String periodLabel,
  }) async {
    setState(() {
      if (isPdf) {
        _exportingPdf = true;
      } else {
        _exportingCsv = true;
      }
    });

    try {
      if (isPdf) {
        await ExportService.exportPdf(
          expenses: expenses,
          periodLabel: periodLabel,
        );
      } else {
        await ExportService.exportCsv(
          expenses: expenses,
          periodLabel: periodLabel,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Export failed: ${e.toString()}',
              style: GoogleFonts.poppins(fontSize: 13),
            ),
            backgroundColor: const Color(0xFFFF6B6B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _exportingPdf = false;
          _exportingCsv = false;
        });
      }
    }
  }
}

// ── Option Tile ───────────────────────────────────────────────────────────────

class _ExportOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final bool isLoading;
  final VoidCallback? onTap;

  const _ExportOptionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.isLoading,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onTap == null;

    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDisabled
              ? const Color(0xFFF8F9FE)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDisabled
                ? const Color(0xFFEEEEF5)
                : const Color(0xFFE8E8F5),
            width: 1.5,
          ),
          boxShadow: isDisabled
              ? []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isDisabled
                    ? const Color(0xFFEEEEF5)
                    : iconBg.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: isLoading
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: iconColor,
                      ),
                    )
                  : Icon(
                      icon,
                      color: isDisabled
                          ? const Color(0xFFB0B0C0)
                          : iconColor,
                      size: 24,
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isDisabled
                          ? const Color(0xFFB0B0C0)
                          : const Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: isDisabled
                          ? const Color(0xFFCCCCDD)
                          : const Color(0xFF9A9AB0),
                    ),
                  ),
                ],
              ),
            ),
            if (!isLoading && !isDisabled)
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: const Color(0xFFB0B0C0),
              ),
          ],
        ),
      ),
    );
  }
}
