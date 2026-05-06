import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'add_product_screen.dart';
import '../auth/login_screen.dart';
import '../features/my_orders.dart';
import '../../app_theme.dart';
import '../../widgets/language_selector.dart';
import '../../l10n/app_localizations.dart';

class FarmerDashboard extends StatelessWidget {
  const FarmerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final appLocalizations = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(appLocalizations.farmerDashboard),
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
            // 🌿 Header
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child:
                            const Text('👨‍🌾', style: TextStyle(fontSize: 28)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appLocalizations.welcomeBackFarmer,
                              style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  fontFamily: 'Poppins'),
                            ),
                            Text(
                              user?.email?.split('@')[0] ?? 'Farmer',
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
                ],
              ),
            ),

            // 📊 Stats Row
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('products')
                    .where('farmerId', isEqualTo: user?.uid)
                    .snapshots(),
                builder: (ctx, prodSnap) {
                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('orders')
                        .where('farmerId', isEqualTo: user?.uid)
                        .snapshots(),
                    builder: (ctx, orderSnap) {
                      int products = prodSnap.data?.docs.length ?? 0;
                      int orders = orderSnap.data?.docs.length ?? 0;
                      int pending = orderSnap.data?.docs
                              .where((d) => d['status'] == 'pending')
                              .length ??
                          0;
                      return Row(
                        children: [
                          _StatCard(
                              label: appLocalizations.products,
                              value: '$products',
                              icon: Icons.inventory_2_outlined,
                              color: AppTheme.primary),
                          const SizedBox(width: 12),
                          _StatCard(
                              label: appLocalizations.orders,
                              value: '$orders',
                              icon: Icons.shopping_bag_outlined,
                              color: AppTheme.accent),
                          const SizedBox(width: 12),
                          _StatCard(
                              label: appLocalizations.pending,
                              value: '$pending',
                              icon: Icons.pending_actions_outlined,
                              color: AppTheme.error),
                        ],
                      );
                    },
                  );
                },
              ),
            ),

            // 🔧 Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
              child: Text(
                appLocalizations.quickActions,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                    fontFamily: 'Poppins'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.add_box_outlined,
                      label: appLocalizations.addProduct,
                      color: AppTheme.primary,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AddProductScreen()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.receipt_long_outlined,
                      label: appLocalizations.viewOrders,
                      color: AppTheme.accent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                const MyOrdersScreen(role: 'farmer')),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 📦 My Products
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 28, 16, 8),
              child: Text(
                appLocalizations.myProducts,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                    fontFamily: 'Poppins'),
              ),
            ),
            StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('products')
                    .where('farmerId', isEqualTo: user?.uid)
                    .snapshots(),
                builder: (ctx, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    );
                  }

                  final products = snapshot.data!.docs;

                  if (products.isEmpty) {
                    return Center(
                      child: Text(appLocalizations.noProductsYet),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    itemBuilder: (ctx, i) {
                      return _FarmerProductTile(
                        product: products[i],
                        appLocalizations: appLocalizations,
                      );
                    },
                  );
                }),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddProductScreen()),
        ),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(appLocalizations.addProduct,
            style: TextStyle(
                color: Colors.white,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600)),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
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
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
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
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontFamily: 'Poppins')),
            Text(label,
                style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.textLight,
                    fontFamily: 'Poppins')),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionCard(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: color,
                  fontFamily: 'Poppins'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FarmerProductTile extends StatelessWidget {
  final QueryDocumentSnapshot product;
  final AppLocalizations appLocalizations;

  const _FarmerProductTile({
    required this.product,
    required this.appLocalizations,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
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
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: (product['image'] != null && product['image'] != '')
              ? Image.file(
                  File(product['image']),
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                )
              : Container(
                  width: 48,
                  height: 48,
                  color: Colors.grey[200],
                  child: const Icon(Icons.image, size: 20),
                ),
        ),
        title: Text(
          product['name'] ?? '',
          style: const TextStyle(
              fontWeight: FontWeight.w600, fontFamily: 'Poppins', fontSize: 15),
        ),
        subtitle: Text(
          '₹${product['price']} • ${product['quantity']} • ${product['location']}',
          style: const TextStyle(
              color: AppTheme.textLight, fontFamily: 'Poppins', fontSize: 12),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: AppTheme.error),
          onPressed: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Text(appLocalizations.deleteProduct,
                    style: TextStyle(fontFamily: 'Poppins')),
                content: Text(appLocalizations.deleteProductConfirm,
                    style: TextStyle(fontFamily: 'Poppins')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(appLocalizations.cancel)),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(
                      appLocalizations.delete,
                      style: TextStyle(color: AppTheme.error),
                    ),
                  ),
                ],
              ),
            );
            if (confirm == true) {
              await FirebaseFirestore.instance
                  .collection('products')
                  .doc(product.id)
                  .delete();
            }
          },
        ),
      ),
    );
  }
}
