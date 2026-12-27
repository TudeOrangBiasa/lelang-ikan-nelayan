import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'screens/lot_detail_screen.dart';
import 'screens/lot_form_screen.dart';
import 'screens/lot_list_screen.dart';
import 'screens/lot_result_screen.dart';
import 'screens/master_data_screen.dart';
import 'screens/report_screen.dart';
import 'theme/tokens.dart';
import 'widgets/ui.dart';

/// Transisi push layar tumpukan: geser horizontal penuh 200ms ease-out kuat,
/// keluar 180ms. Pengurangan gerak membuat perpindahan seketika.
Page<void> _slidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: AppMotion.pushMasuk,
    reverseTransitionDuration: AppMotion.pushKeluar,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (reducedMotion(context)) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.easeOutStrong,
        reverseCurve: AppMotion.easeOutStrong,
      );
      return SlideTransition(
        position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(curved),
        child: child,
      );
    },
  );
}

Page<void> _tabPage(GoRouterState state, Widget child) => NoTransitionPage<void>(
      key: state.pageKey,
      child: child,
    );

/// Tabel route datar enam layar tanpa ShellRoute dan tanpa redirect auth.
final GoRouter appRouter = GoRouter(
  initialLocation: '/lot-list',
  routes: [
    GoRoute(
      path: '/lot-list',
      pageBuilder: (context, state) => _tabPage(
        state,
        LotListScreen(pesan: state.uri.queryParameters['pesan']),
      ),
    ),
    GoRoute(
      path: '/lot-form',
      pageBuilder: (context, state) => _slidePage(
        state,
        LotFormScreen(rawId: state.uri.queryParameters['id']),
      ),
    ),
    GoRoute(
      path: '/lot-detail/:id',
      pageBuilder: (context, state) => _slidePage(
        state,
        LotDetailScreen(rawId: state.pathParameters['id']),
      ),
    ),
    GoRoute(
      path: '/lot-result/:id',
      pageBuilder: (context, state) => _slidePage(
        state,
        LotResultScreen(rawId: state.pathParameters['id']),
      ),
    ),
    GoRoute(
      path: '/master-data',
      pageBuilder: (context, state) => _tabPage(
        state,
        const MasterDataScreen(),
      ),
    ),
    GoRoute(
      path: '/report',
      pageBuilder: (context, state) => _tabPage(
        state,
        const ReportScreen(),
      ),
    ),
  ],
  errorBuilder: (context, state) => RouteErrorPage(
    title: 'Halaman tidak ditemukan',
    message: 'Alamat ${state.uri} tidak dikenali aplikasi. Kembali ke Daftar Lot lalu pilih layar dari navigasi aplikasi.',
    onBack: () => context.go('/lot-list'),
  ),
);
