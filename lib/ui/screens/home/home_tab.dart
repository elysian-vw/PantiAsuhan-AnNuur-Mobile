// lib/ui/screens/home/home_tab.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:annuur_mobile/core/theme/app_theme.dart';
import 'package:annuur_mobile/core/utils/formatters.dart';
import 'package:annuur_mobile/providers/auth_provider.dart';
import 'package:annuur_mobile/providers/donation_provider.dart';
import 'package:annuur_mobile/providers/transparency_provider.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback onNavigateToTransparency;
  final VoidCallback onNavigateToHistory;

  const HomeTab({
    super.key,
    required this.onNavigateToTransparency,
    required this.onNavigateToHistory,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final now = DateTime.now();
    await Future.wait([
      context.read<DonationProvider>().loadSummary(),
      context.read<DonationProvider>().loadDonations(refresh: true),
      context.read<DonationProvider>().loadCategories(),
      context.read<TransparencyProvider>().loadForMonth(
        month: now.month,
        year: now.year,
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final donation = context.watch<DonationProvider>();
    final transparency = context.watch<TransparencyProvider>();
    final donorName = auth.donor?.nama ?? auth.user?.name ?? 'Donatur';
    final cashflow = transparency.cashflow;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.brandGreen,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.goldBright.withValues(alpha: 0.65),
                  width: 1.2,
                ),
              ),
              alignment: Alignment.center,
              child: const Text(
                'ن',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'An-Nuur 2',
                style: AppTextStyles.titleLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.divider),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'KOTA KEDIRI',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 10,
                      letterSpacing: 1.1,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.brandGreen,
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: AppColors.gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Assalamu’alaikum,',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.brandGreen,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(donorName, style: AppTextStyles.displayLarge),
              const SizedBox(height: 6),
              Text(
                'Terima kasih telah menjadi bagian dari keluarga An-Nuur.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 22),

              // Hero Donation Card (Midnight Mirage -> Nuit Blanche + crisp white CTA button)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.gradientStart, AppColors.gradientEnd],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.16),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Donasi yang telah tersalurkan',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      donation.summary?.totalNominalFormatted ?? '—',
                      style: AppTextStyles.displayLarge.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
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
                        Expanded(
                          child: Text(
                            donation.summaryLoading
                                ? 'Memuat ringkasan…'
                                : donation.summary == null
                                ? 'Ringkasan belum tersedia'
                                : '${donation.summary!.countBerhasil} donasi berhasil',
                            style: AppTextStyles.caption.copyWith(
                              color: Colors.white.withValues(alpha: 0.86),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => context.push('/home/donate'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primary,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('Salurkan donasi')),
                            SizedBox(width: 12),
                            Icon(Icons.arrow_forward_rounded, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Kas Panti Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SectionHeading(
                      title: 'Kas panti',
                      action: 'Lihat laporan',
                      onTap: widget.onNavigateToTransparency,
                    ),
                    Text(
                      Formatters.monthYear(
                        transparency.selectedMonth,
                        transparency.selectedYear,
                      ),
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 16),
                    if (cashflow != null) ...[
                      if (cashflow.isProvisional)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.info.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            cashflow.calculationNotice,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.primary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      Text('Saldo berjalan', style: AppTextStyles.labelSmall),
                      const SizedBox(height: 4),
                      Text(
                        cashflow.saldoFormatted,
                        style: AppTextStyles.headlineMedium,
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final values = [
                            _CashValue(
                              label: 'Pemasukan',
                              value: cashflow.totalPemasukanFormatted,
                              icon: Icons.south_west_rounded,
                              color: AppColors.brandGreen,
                            ),
                            _CashValue(
                              label: 'Pengeluaran',
                              value: cashflow.totalPengeluaranFormatted,
                              icon: Icons.north_east_rounded,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ];
                          if (constraints.maxWidth < 340 ||
                              MediaQuery.textScalerOf(context).scale(14) > 19) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                values[0],
                                const SizedBox(height: 14),
                                values[1],
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: values[0]),
                              const SizedBox(width: 16),
                              Expanded(child: values[1]),
                            ],
                          );
                        },
                      ),
                    ] else if (transparency.loading)
                      const LinearProgressIndicator(
                        minHeight: 3,
                        color: AppColors.brandGreen,
                      )
                    else
                      Text(
                        'Laporan belum dapat ditampilkan. Tarik ke bawah untuk memuat ulang.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              _SectionHeading(
                title: 'Donasi terakhir',
                action: 'Lihat semua',
                onTap: widget.onNavigateToHistory,
              ),
              const SizedBox(height: 10),
              if (donation.donationsLoading)
                const LinearProgressIndicator(
                  minHeight: 3,
                  color: AppColors.brandGreen,
                )
              else if (donation.donations.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belum ada donasi yang ditampilkan',
                        style: AppTextStyles.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Riwayat dan status pembayaran Anda akan muncul di sini.',
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...donation.donations.take(4).map((d) {
                  final color = d.isSuccess
                      ? AppColors.success
                      : d.isPending
                      ? AppColors.warning
                      : AppColors.error;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: const BorderSide(color: AppColors.divider),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => context.push('/home/donation/${d.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  d.isSuccess
                                      ? Icons.check_rounded
                                      : d.isPending
                                      ? Icons.schedule_rounded
                                      : Icons.close_rounded,
                                  color: color,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      d.nominalFormatted,
                                      style: AppTextStyles.titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 4,
                                      children: [
                                        Text(
                                          '${d.kategori?.nama ?? "Umum"} · ${Formatters.dateShort(d.createdAt)}',
                                          style: AppTextStyles.caption,
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: color.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: Text(
                                            Formatters.donationStatus(d.status),
                                            style: AppTextStyles.labelSmall
                                                .copyWith(
                                                  fontSize: 11,
                                                  color: color,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.onSurfaceVariant,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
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

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.action,
    required this.onTap,
  });
  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      children: [
        Text(title, style: AppTextStyles.titleLarge),
        TextButton(onPressed: onTap, child: Text(action)),
      ],
    ),
  );
}

class _CashValue extends StatelessWidget {
  const _CashValue({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(child: Text(label, style: AppTextStyles.caption)),
        ],
      ),
      const SizedBox(height: 6),
      Text(value, style: AppTextStyles.labelLarge.copyWith(color: color)),
    ],
  );
}
