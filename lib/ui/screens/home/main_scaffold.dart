// lib/ui/screens/home/main_scaffold.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:annuur_mobile/core/theme/app_theme.dart';
import 'package:annuur_mobile/providers/auth_provider.dart';
import 'package:annuur_mobile/ui/screens/home/home_tab.dart';
import 'package:annuur_mobile/ui/screens/transparency/transparency_tab.dart';
import 'package:annuur_mobile/ui/screens/donation/donation_history_tab.dart';
import 'package:annuur_mobile/ui/screens/profile/profile_tab.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;
  int? _lastOwnerId;
  bool _initializedOwner = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentOwnerId = Provider.of<AuthProvider>(context).user?.id;
    if (!_initializedOwner) {
      _initializedOwner = true;
      _lastOwnerId = currentOwnerId;
    } else if (_lastOwnerId != currentOwnerId) {
      _lastOwnerId = currentOwnerId;
      // Reset ke tab Beranda (Dashboard) saat login atau logout.
      // Subtree IndexedStack di-recreate lewat ValueKey('tabs_$ownerId'),
      // sehingga HomeTab.initState() memuat ulang data sekali saja.
      _currentIndex = 0;
    }
  }

  void _switchTab(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ownerId = context.select<AuthProvider, int?>((a) => a.user?.id);
    final tabs = [
      HomeTab(
        onNavigateToTransparency: () => _switchTab(1),
        onNavigateToHistory: () => _switchTab(2),
      ),
      const TransparencyTab(),
      const DonationHistoryTab(),
      const ProfileTab(),
    ];

    return Scaffold(
      body: IndexedStack(
        key: ValueKey('tabs_$ownerId'),
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.divider, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _switchTab,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.onSurfaceVariant,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home_rounded, color: AppColors.brandGreen),
              label: 'Beranda',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics_outlined),
              activeIcon: Icon(
                Icons.analytics_rounded,
                color: AppColors.brandGreen,
              ),
              label: 'Transparansi',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_rounded),
              activeIcon: Icon(
                Icons.history_rounded,
                color: AppColors.brandGreen,
              ),
              label: 'Riwayat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(
                Icons.person_rounded,
                color: AppColors.brandGreen,
              ),
              label: 'Akun',
            ),
          ],
        ),
      ),
    );
  }
}
