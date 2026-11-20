// lib/ui/screens/donation/create_donation_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:annuur_mobile/core/theme/app_theme.dart';
import 'package:annuur_mobile/core/utils/formatters.dart';
import 'package:annuur_mobile/data/models/donation_models.dart';
import 'package:annuur_mobile/data/repositories/donation_repository.dart';
import 'package:annuur_mobile/providers/auth_provider.dart';
import 'package:annuur_mobile/providers/donation_provider.dart';

class CreateDonationScreen extends StatefulWidget {
  const CreateDonationScreen({super.key});

  @override
  State<CreateDonationScreen> createState() => _CreateDonationScreenState();
}

class _CreateDonationScreenState extends State<CreateDonationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _whatsappController = TextEditingController();
  final _emailController = TextEditingController();
  final _nominalController = TextEditingController();
  final _catatanController = TextEditingController();

  DonationCategoryModel? _selectedCategory;
  int? _selectedPreset;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitialData();
    });
  }

  Future<void> _loadInitialData() async {
    final donation = context.read<DonationProvider>();
    await Future.wait([
      if (donation.categories.isEmpty) donation.loadCategories(),
      donation.loadNominalPresets(),
    ]);
    if (mounted && donation.categories.isNotEmpty) {
      setState(() {
        _selectedCategory = donation.categories.first;
      });
    }

    final savedIdentity = await DonationRepository.getSavedGuestIdentity();
    if (mounted && savedIdentity.isNotEmpty) {
      if (_namaController.text.isEmpty) {
        _namaController.text = savedIdentity['nama'] ?? '';
      }
      if (_whatsappController.text.isEmpty) {
        _whatsappController.text = savedIdentity['whatsapp'] ?? '';
      }
      if (_emailController.text.isEmpty) {
        _emailController.text = savedIdentity['email'] ?? '';
      }
    }
  }

  @override
  void dispose() {
    _namaController.dispose();
    _whatsappController.dispose();
    _emailController.dispose();
    _nominalController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  void _onSelectPreset(int nominal) {
    setState(() {
      _selectedPreset = nominal;
      _nominalController.text = nominal.toString();
    });
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih kategori donasi terlebih dahulu')),
      );
      return;
    }

    final donationProvider = context.read<DonationProvider>();
    final nominal = int.tryParse(_nominalController.text.trim()) ?? 0;

    if (nominal < donationProvider.minimumNominal) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Nominal donasi minimal ${Formatters.currency(donationProvider.minimumNominal)}',
          ),
        ),
      );
      return;
    }

    FocusScope.of(context).unfocus();

    final result = await donationProvider.createDonation(
      kategoriId: _selectedCategory!.id,
      nominal: nominal,
      nama: _namaController.text.trim(),
      whatsapp: _whatsappController.text.trim(),
      email: _emailController.text.trim().isNotEmpty
          ? _emailController.text.trim()
          : null,
      catatan: _catatanController.text.trim().isNotEmpty
          ? _catatanController.text.trim()
          : null,
    );

    if (result != null && mounted) {
      final data = result['data'] as Map<String, dynamic>;
      final payment = data['payment'] as Map<String, dynamic>;
      final paymentUrl = payment['payment_url'] as String?;
      final donationId = data['id'] as int;

      if (paymentUrl != null && paymentUrl.isNotEmpty) {
        context.pushReplacement(
          '/home/pay',
          extra: {
            'url': paymentUrl,
            'donationId': donationId.toString(),
            'returnUrl': payment['return_url'] as String? ?? '',
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Donasi berhasil dibuat.'),
            backgroundColor: AppColors.success,
          ),
        );
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final donation = context.watch<DonationProvider>();
    final isGuest = !auth.isAuthenticated;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Salurkan Donasi')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Error banner
              if (donation.createError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          donation.createError!,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Identitas Donatur (untuk Donatur Biasa / Tanpa Login)
              if (isGuest) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.volunteer_activism_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Anda berdonasi sebagai Donatur Biasa tanpa perlu login. Setelah donasi berhasil, riwayat donasi Anda dapat diverifikasi oleh pengurus untuk menjadi Donatur Tetap.',
                          style: AppTextStyles.caption.copyWith(height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text('Identitas Donatur', style: AppTextStyles.titleMedium),
                const SizedBox(height: 12),
                Text('Nama Lengkap', style: AppTextStyles.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _namaController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: H. Ahmad Fauzi',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (v) {
                    if (!isGuest) return null;
                    if (v == null || v.trim().isEmpty) {
                      return 'Nama lengkap wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Text('Nomor WhatsApp Aktif', style: AppTextStyles.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _whatsappController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: '081234567890',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: (v) {
                    if (!isGuest) return null;
                    if (v == null || v.trim().isEmpty) {
                      return 'Nomor WhatsApp wajib diisi';
                    }
                    final digits = v.replaceAll(RegExp(r'[\s()+-]'), '');
                    if (!RegExp(r'^(08|628|8)[0-9]{7,11}$').hasMatch(digits)) {
                      return 'Gunakan nomor WhatsApp yang valid (contoh: 081234567890)';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Text('Email (Opsional)', style: AppTextStyles.labelLarge),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Digunakan bila diaktifkan sebagai Donatur Tetap',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) {
                    if (!isGuest || v == null || v.trim().isEmpty) return null;
                    if (!v.contains('@') || !v.contains('.')) {
                      return 'Format email tidak valid';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
              ],

              // 1. Pilih Kategori Donasi
              Text('Pilih Peruntukan Donasi', style: AppTextStyles.titleMedium),
              const SizedBox(height: 8),

              if (donation.categoriesLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: donation.categories.map((cat) {
                    final isSelected = _selectedCategory?.id == cat.id;
                    return ChoiceChip(
                      selected: isSelected,
                      label: Text(cat.nama),
                      onSelected: (_) {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      },
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.onSurface,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                      backgroundColor: AppColors.surface,
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.outline,
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 24),

              // 2. Nominal Donasi
              Text('Pilih Nominal Donasi', style: AppTextStyles.titleMedium),
              const SizedBox(height: 12),

              // Preset Buttons Grid
              GridView.count(
                crossAxisCount:
                    MediaQuery.sizeOf(context).width < 360 ||
                        MediaQuery.textScalerOf(context).scale(14) > 19
                    ? 2
                    : 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 64,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: donation.nominalPresets.map((nominal) {
                  final isSelected = _selectedPreset == nominal;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _onSelectPreset(nominal),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.outline,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          Formatters.currency(nominal),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.onSurface,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Input Nominal Kustom
              Text(
                'Atau Masukkan Nominal Lainnya (Rp)',
                style: AppTextStyles.labelLarge,
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nominalController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  prefixText: 'Rp  ',
                  prefixStyle: AppTextStyles.titleMedium.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  hintText: '100000',
                ),
                onChanged: (_) {
                  setState(() {
                    _selectedPreset = null;
                  });
                },
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Nominal donasi wajib diisi';
                  }
                  final parsed = int.tryParse(v.trim());
                  if (parsed == null || parsed < donation.minimumNominal) {
                    return 'Minimal donasi ${Formatters.currency(donation.minimumNominal)}';
                  }
                  if (parsed > 999999999) {
                    return 'Maksimal donasi Rp999.999.999';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // 3. Catatan / Doa Donatur
              Text('Doa / Catatan (Opsional)', style: AppTextStyles.labelLarge),
              const SizedBox(height: 8),
              TextFormField(
                controller: _catatanController,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(
                  hintText: 'Tuliskan niat donasi, doa, atau pesan untuk anak-anak panti...',
                ),
              ),
              const SizedBox(height: 24),

              // Security & Midtrans Info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.shield_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pilih metode pembayaran pada langkah berikutnya. Pembayaran diproses melalui Midtrans.',
                        style: AppTextStyles.caption.copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: donation.creating ? null : _handleSubmit,
                  child: donation.creating
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Lanjutkan Pembayaran'),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
