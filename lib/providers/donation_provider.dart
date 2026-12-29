// lib/providers/donation_provider.dart

import 'package:flutter/material.dart';
import 'package:annuur_mobile/core/config/app_config.dart';
import 'package:annuur_mobile/core/services/api_client.dart';
import 'package:annuur_mobile/core/services/auth_storage.dart';
import 'package:annuur_mobile/core/utils/formatters.dart';
import 'package:annuur_mobile/data/models/donation_models.dart';
import 'package:annuur_mobile/data/repositories/donation_repository.dart';

class DonationProvider extends ChangeNotifier {
  // Categories & presets
  List<DonationCategoryModel> _categories = [];
  bool _categoriesLoading = false;
  List<int> _nominalPresets = List<int>.from(AppConfig.nominalPresets);
  int _minimumNominal = AppConfig.minimumNominal;

  // Donation history
  List<DonationModel> _donations = [];
  List<DonationModel> _allGuestDonations = [];
  bool _donationsLoading = false;
  int _currentPage = 1;
  int _lastPage = 1;
  bool _loadingMore = false;
  String? _statusFilter;
  String? _historyError;
  int _requestVersion = 0;
  bool _disposed = false;

  // Summary
  DonationSummaryModel? _summary;
  bool _summaryLoading = false;

  // Create donation
  bool _creating = false;
  String? _createError;

  // Getters
  List<DonationCategoryModel> get categories => _categories;
  bool get categoriesLoading => _categoriesLoading;
  List<int> get nominalPresets => _nominalPresets;
  int get minimumNominal => _minimumNominal;
  List<DonationModel> get donations => _donations;
  DonationModel? get latestGuestDonation =>
      _allGuestDonations.isNotEmpty ? _allGuestDonations.first : null;
  bool get isGuestApprovedPermanent =>
      _allGuestDonations.any((d) => d.donorStatusVerifikasi == 'disetujui');
  bool get isGuestVerificationRejected =>
      !isGuestApprovedPermanent &&
      _allGuestDonations.any((d) => d.donorStatusVerifikasi == 'ditolak');
  bool get isGuestVerificationPending =>
      !isGuestApprovedPermanent &&
      !isGuestVerificationRejected &&
      (_allGuestDonations.any((d) => d.donorStatusVerifikasi == 'pending') ||
          (_summary?.countBerhasil ?? 0) > 0);
  bool get donationsLoading => _donationsLoading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _currentPage <= _lastPage;
  String? get historyError => _historyError;
  String? get statusFilter => _statusFilter;

  @override
  void dispose() {
    _disposed = true;
    _requestVersion++;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<void> setStatusFilter(String? status) async {
    if (_statusFilter == status) return;
    _statusFilter = status;
    await loadDonations(refresh: true);
  }

  DonationSummaryModel? get summary => _summary;
  bool get summaryLoading => _summaryLoading;
  bool get creating => _creating;
  String? get createError => _createError;

  Future<void> loadCategories() async {
    _categoriesLoading = true;
    notifyListeners();
    try {
      _categories = await DonationRepository.getCategories();
    } catch (_) {}
    _categoriesLoading = false;
    notifyListeners();
  }

  Future<void> loadNominalPresets() async {
    try {
      final result = await DonationRepository.getNominalPresets();
      if (result.presets.isNotEmpty) {
        _nominalPresets = result.presets;
      }
      if (result.minimumNominal > 0) {
        _minimumNominal = result.minimumNominal;
      }
      notifyListeners();
    } catch (_) {
      // Keep AppConfig fallback defaults when offline or unconfigured
    }
  }

  Future<void> loadSummary() async {
    _summaryLoading = true;
    notifyListeners();
    try {
      final hasToken = await AuthStorage.hasToken();
      final localList = hasToken
          ? const <DonationModel>[]
          : await DonationRepository.getLocalGuestDonations();
      _allGuestDonations = localList;
      if (!hasToken && localList.isNotEmpty) {
        int countBerhasil = 0;
        int countMenunggu = 0;
        double totalBerhasil = 0;
        for (final d in localList) {
          if (d.isSuccess) {
            countBerhasil++;
            totalBerhasil += double.tryParse(d.nominal) ?? 0;
          } else if (d.isPending) {
            countMenunggu++;
          }
        }
        final totalInt = totalBerhasil.round();
        _summary = DonationSummaryModel(
          totalNominalBerhasil: totalBerhasil.toStringAsFixed(2),
          totalNominalFormatted: Formatters.currency(totalInt),
          countBerhasil: countBerhasil,
          countMenunggu: countMenunggu,
          countTotal: localList.length,
        );
      } else {
        try {
          _summary = await DonationRepository.getSummary();
        } on ApiException catch (e) {
          if (e.statusCode == 401 && !hasToken) {
            _summary = const DonationSummaryModel(
              totalNominalBerhasil: '0.00',
              totalNominalFormatted: 'Rp 0',
              countBerhasil: 0,
              countMenunggu: 0,
              countTotal: 0,
            );
          }
        }
      }
    } catch (_) {}
    _summaryLoading = false;
    notifyListeners();
  }

  Future<void> loadDonations({bool refresh = false}) async {
    if (_disposed || (!refresh && (_donationsLoading || _loadingMore))) return;
    final version = ++_requestVersion;
    if (refresh) {
      _currentPage = 1;
      _donations = [];
    }
    _donationsLoading = refresh;
    _historyError = null;
    _loadingMore = !refresh;
    notifyListeners();

    try {
      final hasToken = await AuthStorage.hasToken();
      var localList = hasToken
          ? const <DonationModel>[]
          : await DonationRepository.getLocalGuestDonations();
      if (!hasToken && localList.isNotEmpty) {
        if (refresh) {
          for (final item in localList.take(5)) {
            if (item.guestToken != null && item.guestToken!.isNotEmpty) {
              try {
                await DonationRepository.getGuestDonation(item.guestToken!);
              } catch (_) {}
            }
          }
          localList = await DonationRepository.getLocalGuestDonations();
        }
        if (_disposed || version != _requestVersion) return;
        _allGuestDonations = localList;
        if (_statusFilter != null) {
          localList = localList
              .where((d) => d.status == _statusFilter)
              .toList();
        }
        _donations = localList;
        _currentPage = 2;
        _lastPage = 1;
      } else {
        if (hasToken) _allGuestDonations = const [];
        final result = await DonationRepository.getDonations(
          page: _currentPage,
          status: _statusFilter,
        );
        if (_disposed || version != _requestVersion) return;
        if (refresh) {
          _donations = result.data;
        } else {
          _donations.addAll(result.data);
        }
        _currentPage = result.currentPage + 1;
        _lastPage = result.lastPage;
      }
    } on ApiException catch (e) {
      if (_disposed || version != _requestVersion) return;
      if (e.statusCode == 401 && !(await AuthStorage.hasToken())) {
        _donations = [];
        _currentPage = 2;
        _lastPage = 1;
      } else {
        _historyError =
            'Riwayat belum dapat dimuat. Periksa koneksi dan coba lagi.';
      }
    } catch (_) {
      if (_disposed || version != _requestVersion) return;
      _historyError =
          'Riwayat belum dapat dimuat. Periksa koneksi dan coba lagi.';
    }

    _donationsLoading = false;
    _loadingMore = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (!hasMore || _loadingMore) return;
    await loadDonations();
  }

  Future<Map<String, dynamic>?> createDonation({
    required int kategoriId,
    required int nominal,
    String? catatan,
    String? nama,
    String? whatsapp,
    String? email,
  }) async {
    if (_creating || _disposed) return null;
    _creating = true;
    _createError = null;
    notifyListeners();
    try {
      final hasToken = await AuthStorage.hasToken();
      final result = hasToken
          ? await DonationRepository.createDonation(
              kategoriId: kategoriId,
              nominal: nominal,
              catatan: catatan,
            )
          : await DonationRepository.createGuestDonation(
              nama: nama ?? '',
              whatsapp: whatsapp ?? '',
              email: email,
              kategoriId: kategoriId,
              nominal: nominal,
              catatan: catatan,
            );
      // Refresh summary and list
      loadSummary();
      loadDonations(refresh: true);
      return result;
    } catch (e) {
      _createError = e is ApiException
          ? e.allErrors
          : 'Tidak dapat terhubung ke server. Periksa koneksi dan coba lagi.';
      return null;
    } finally {
      _creating = false;
      notifyListeners();
    }
  }
}
