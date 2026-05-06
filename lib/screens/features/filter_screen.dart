import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app_theme.dart';
import '../customer/view_products_screen.dart';

// NOTE: Filter logic is built directly into ViewProductsScreen for a
// seamless UX. This standalone screen can be used for deep-linking or
// if you want a dedicated full-page filter experience.

class FilterScreen extends StatefulWidget {
  const FilterScreen({super.key});

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  String _selectedCity = 'All';
  final List<String> _cities = [
    'All',
    'Pune',
    'Mumbai',
    'Nashik',
    'Nagpur',
    'Aurangabad',
    'Kolhapur',
    'Solapur'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Filter by Location')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // City selector
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select City',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                      color: AppTheme.textDark),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _cities.map((city) {
                    bool selected = city == _selectedCity;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedCity = city),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.primary : AppTheme.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                              color: selected
                                  ? AppTheme.primary
                                  : const Color(0xFFE2E8F0)),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                      color: AppTheme.primary.withOpacity(0.25),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3))
                                ]
                              : [],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (selected) ...[
                              const Icon(Icons.check,
                                  color: Colors.white, size: 14),
                              const SizedBox(width: 4),
                            ] else ...[
                              const Icon(Icons.location_on_outlined,
                                  color: AppTheme.textLight, size: 14),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              city,
                              style: TextStyle(
                                color:
                                    selected ? Colors.white : AppTheme.textDark,
                                fontFamily: 'Poppins',
                                fontWeight: FontWeight.w500,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Results
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              _selectedCity == 'All'
                  ? 'All Products'
                  : 'Products in $_selectedCity',
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  fontFamily: 'Poppins',
                  color: AppTheme.textDark),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child:
                          CircularProgressIndicator(color: AppTheme.primary));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                      child: Text('No products found',
                          style: TextStyle(
                              color: AppTheme.textLight,
                              fontFamily: 'Poppins')));
                }

                var products = snapshot.data!.docs;
                if (_selectedCity != 'All') {
                  products = products.where((p) {
                    String loc = (p['location'] ?? '').toString().toLowerCase();
                    return loc.contains(_selectedCity.toLowerCase());
                  }).toList();
                }

                if (products.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('📍', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 12),
                        Text(
                          'No products in $_selectedCity',
                          style: const TextStyle(
                              color: AppTheme.textLight, fontFamily: 'Poppins'),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: products.length,
                  itemBuilder: (ctx, i) {
                    final p = products[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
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
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        leading: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                              color: AppTheme.primary.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10)),
                          child: const Center(
                              child:
                                  Text('🌾', style: TextStyle(fontSize: 22))),
                        ),
                        title: Text(p['name'] ?? '',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Poppins',
                                fontSize: 15)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('₹${p['price']} • ${p['quantity']}',
                                style: const TextStyle(
                                    color: AppTheme.textLight,
                                    fontSize: 12,
                                    fontFamily: 'Poppins')),
                            Row(children: [
                              const Icon(Icons.location_on_outlined,
                                  size: 12, color: AppTheme.primary),
                              const SizedBox(width: 2),
                              Text(p['location'] ?? '',
                                  style: const TextStyle(
                                      color: AppTheme.primary,
                                      fontSize: 12,
                                      fontFamily: 'Poppins')),
                            ]),
                          ],
                        ),
                        trailing: const Icon(Icons.arrow_forward_ios,
                            size: 14, color: AppTheme.textLight),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
