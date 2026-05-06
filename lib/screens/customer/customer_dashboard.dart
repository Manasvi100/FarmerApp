import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'view_products_screen.dart';
import '../auth/login_screen.dart';
import '../features/my_orders.dart';
import '../../app_theme.dart';
import '../../widgets/language_selector.dart';
import '../../l10n/app_localizations.dart';

class CustomerDashboard extends StatelessWidget {
  const CustomerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final appLocalizations = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(appLocalizations.customerDashboard),
        automaticallyImplyLeading: false,
        actions: [
          const LanguageSelector(),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🛒 Header
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Text('🛒', style: TextStyle(fontSize: 28)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Hello,',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              fontFamily: 'Poppins'),
                        ),
                        Text(
                          user?.email?.split('@')[0] ?? 'Customer',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Poppins',
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 📊 Stats
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('orders')
                    .where('buyerId', isEqualTo: user?.uid)
                    .snapshots(),
                builder: (ctx, snap) {
                  int total = snap.data?.docs.length ?? 0;
                  int pending = snap.data?.docs
                          .where((d) => d['status'] == 'pending')
                          .length ??
                      0;
                  int confirmed = snap.data?.docs
                          .where((d) => d['status'] == 'confirmed')
                          .length ??
                      0;
                  return Row(
                    children: [
                      _StatCard(
                          label: 'Total Orders',
                          value: '$total',
                          icon: Icons.shopping_bag_outlined,
                          color: AppTheme.primary),
                      const SizedBox(width: 12),
                      _StatCard(
                          label: 'Pending',
                          value: '$pending',
                          icon: Icons.pending_outlined,
                          color: AppTheme.warning),
                      const SizedBox(width: 12),
                      _StatCard(
                          label: 'Confirmed',
                          value: '$confirmed',
                          icon: Icons.check_circle_outline,
                          color: AppTheme.success),
                    ],
                  );
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
              child: const Text(
                'Explore',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                    fontFamily: 'Poppins'),
              ),
            ),

            // 🔧 Action Cards
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  _BigActionCard(
                    icon: '🌿',
                    title: 'Browse Products',
                    subtitle: 'Discover fresh produce from local farmers',
                    color: AppTheme.primary,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ViewProductsScreen()),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _BigActionCard(
                    icon: '📦',
                    title: 'My Orders',
                    subtitle: 'Track your order requests and status',
                    color: AppTheme.accent,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              const MyOrdersScreen(role: 'customer')),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // 💡 Tip
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Text('💡', style: TextStyle(fontSize: 24)),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Filter products by location or sort by price to find the best deals near you!',
                        style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textMid,
                            fontFamily: 'Poppins'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 5),
            Text(value,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontFamily: 'Poppins')),
            Text(label,
                style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textLight,
                    fontFamily: 'Poppins'),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _BigActionCard extends StatelessWidget {
  final String icon, title, subtitle;
  final Color color;
  final VoidCallback onTap;
  const _BigActionCard(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 12,
                offset: const Offset(0, 4))
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                ),
              ),
              child: Center(
                  child: Text(icon, style: const TextStyle(fontSize: 36))),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: color,
                          fontFamily: 'Poppins')),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textLight,
                          fontFamily: 'Poppins')),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child:
                  Icon(Icons.arrow_forward_ios_rounded, size: 16, color: color),
            ),
          ],
        ),
      ),
    );
  }
}
