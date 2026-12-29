// lib/ui/screens/transparency/transparency_tab.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:annuur_mobile/core/config/app_config.dart';
import 'package:annuur_mobile/core/services/auth_storage.dart';
import 'package:annuur_mobile/core/theme/app_theme.dart';
import 'package:annuur_mobile/core/utils/formatters.dart';
import 'package:annuur_mobile/data/models/transparency_models.dart';
import 'package:annuur_mobile/providers/transparency_provider.dart';

class TransparencyTab extends StatelessWidget {
  const TransparencyTab({super.key});

  void _showProofDialog(BuildContext context, ExpenseModel expense) async {
    final token = await AuthStorage.getToken();
    final proofApiUrl =
        '${AppConfig.apiBaseUrl}/transparency/expenses/${expense.id}/proof';

    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Bukti Pengeluaran',
                      style: AppTextStyles.titleMedium,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                expense.keterangan,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${Formatters.date(expense.tanggal)} • ${expense.nominalFormatted}',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 340),
                  width: double.infinity,
                  color: AppColors.surfaceVariant,
                  child: CachedNetworkImage(
                    imageUrl: proofApiUrl,
                    httpHeaders: {
                      if (token != null) 'Authorization': 'Bearer $token',
                      'Accept': 'image/*',
                    },
                    fit: BoxFit.contain,
                    placeholder: (context, url) => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    errorWidget: (context, url, error) => const Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.broken_image_outlined,
                            size: 40,
                            color: AppColors.error,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Berkas bukti tidak dapat dimuat atau berformat non-gambar.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.08) : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color : AppColors.divider,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.caption,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  selected
                      ? Icons.visibility_rounded
                      : Icons.visibility_outlined,
                  size: 14,
                  color: color,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: AppTextStyles.titleMedium.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Ketuk untuk lihat detail',
              style: AppTextStyles.caption.copyWith(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildIncomeList(List<IncomeModel> incomes) {
    if (incomes.isEmpty) {
      return [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 36),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
          ),
          child: Center(
            child: Text(
              'Tidak ada pemasukan pada bulan ini.',
              style: AppTextStyles.caption,
            ),
          ),
        ),
      ];
    }
    return incomes.map((inc) {
      final meta = [
        Formatters.date(inc.tanggal),
        if (inc.kategori != null) inc.kategori!,
        inc.sumber == 'manual'
            ? 'Manual${inc.metode != null ? ' (${inc.metode})' : ''}'
            : 'Online',
      ].join(' • ');
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        inc.kategori ?? 'Donasi',
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(meta, style: AppTextStyles.caption),
                    ],
                  ),
                ),
                Text(
                  inc.nominalFormatted,
                  style: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (inc.sumber == 'online') ...[
              const SizedBox(height: 8),
              Text(
                inc.biayaFormatted != null
                    ? 'Biaya gateway ${inc.biayaFormatted} • Bersih ${inc.netFormatted}'
                    : 'Biaya gateway belum tersedia',
                style: AppTextStyles.caption.copyWith(fontSize: 11),
              ),
            ],
          ],
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final transparency = context.watch<TransparencyProvider>();
    final cashflow = transparency.cashflow;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Transparansi Kas Panti')),
      body: RefreshIndicator(
        onRefresh: () => transparency.loadForMonth(
          month: transparency.selectedMonth,
          year: transparency.selectedYear,
        ),
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Month Selector Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_rounded, size: 18),
                      onPressed: () => transparency.prevMonth(),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                            color: AppColors.brandGreen,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              Formatters.monthYear(
                                transparency.selectedMonth,
                                transparency.selectedYear,
                              ),
                              style: AppTextStyles.titleMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 18,
                      ),
                      onPressed: () => transparency.nextMonth(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Financial Cards
              if (cashflow != null) ...[
                if (cashflow.isProvisional)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(cashflow.calculationNotice),
                  ),
                // Saldo Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.gradientStart, AppColors.gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.goldBright,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Saldo Akhir Kas Panti',
                            style: AppTextStyles.caption.copyWith(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        cashflow.saldoFormatted,
                        style: AppTextStyles.displayLarge.copyWith(
                          color: Colors.white,
                          fontSize: 27,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Ringkasan donasi masuk dan penggunaan dana panti pada bulan ini.',
                        style: AppTextStyles.caption.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Inflow vs Outflow Row
                Row(
                  children: [
                    Expanded(
                      child: _summaryCard(
                        label: 'Pemasukan',
                        value: cashflow.totalPemasukanFormatted,
                        icon: Icons.arrow_downward_rounded,
                        color: AppColors.success,
                        selected: transparency.showIncomes,
                        onTap: () => transparency.setShowIncomes(true),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _summaryCard(
                        label: 'Pengeluaran',
                        value: cashflow.totalPengeluaranFormatted,
                        icon: Icons.arrow_upward_rounded,
                        color: AppColors.error,
                        selected: !transparency.showIncomes,
                        onTap: () => transparency.setShowIncomes(false),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),

              // Title Section Pengeluaran
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    transparency.showIncomes
                        ? 'Catatan pemasukan'
                        : 'Catatan pengeluaran',
                    style: AppTextStyles.titleMedium,
                  ),
                  Text(
                    '${transparency.showIncomes ? transparency.incomes.length : transparency.expenses.length} Catatan',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (transparency.loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (transparency.showIncomes)
                ..._buildIncomeList(transparency.incomes)
              else if (transparency.expenses.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Center(
                    child: Text(
                      'Tidak ada pengeluaran pada bulan ini.',
                      style: AppTextStyles.caption,
                    ),
                  ),
                )
              else
                ...transparency.expenses.map((exp) {
                  final hasProof = exp.isPublic && exp.buktiUrl != null;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    exp.keterangan,
                                    style: AppTextStyles.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${Formatters.date(exp.tanggal)}${exp.kategori != null ? " • ${exp.kategori}" : ""}',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              exp.nominalFormatted,
                              style: AppTextStyles.titleMedium.copyWith(
                                color: AppColors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        if (hasProof) ...[
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 8),
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.verified_outlined,
                                    size: 14,
                                    color: AppColors.brandGreen,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Nota/Kwitansi Terlampir',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        color: AppColors.brandGreen,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _showProofDialog(context, exp),
                                icon: const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 14,
                                ),
                                label: const Text('Lihat Bukti'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 34),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  side: const BorderSide(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
