import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../features/order_screen.dart';
import '../../app_theme.dart';

class ViewProductsScreen extends StatefulWidget {
  const ViewProductsScreen({super.key});

  @override
  State<ViewProductsScreen> createState() => _ViewProductsScreenState();
}

class _ViewProductsScreenState extends State<ViewProductsScreen> {
  String _sortBy = 'newest';
  String _filterCity = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _cities = [
    'All',
    'Pune',
    'Mumbai',
    'Nashik',
    'Nagpur',
    'Aurangabad',
    'Other'
  ];

  List<QueryDocumentSnapshot> _applyFilters(List<QueryDocumentSnapshot> docs) {
    List<QueryDocumentSnapshot> filtered = docs;

    // Location filter
    if (_filterCity != 'All') {
      filtered = filtered.where((d) {
        String loc = (d['location'] ?? '').toString().toLowerCase();
        return loc.contains(_filterCity.toLowerCase());
      }).toList();
    }

    // Search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((d) {
        String name = (d['name'] ?? '').toString().toLowerCase();
        return name.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Sort
    if (_sortBy == 'price_low') {
      filtered.sort((a, b) {
        int pa = int.tryParse(a['price'].toString()) ?? 0;
        int pb = int.tryParse(b['price'].toString()) ?? 0;
        return pa.compareTo(pb);
      });
    } else if (_sortBy == 'price_high') {
      filtered.sort((a, b) {
        int pa = int.tryParse(a['price'].toString()) ?? 0;
        int pb = int.tryParse(b['price'].toString()) ?? 0;
        return pb.compareTo(pa);
      });
    }
    // 'newest' is default from Firestore orderBy

    return filtered;
  }

  Future<void> callFarmer(String phone) async {
    if (phone.isEmpty) return;
    final Uri url = Uri.parse("tel:$phone");
    if (await canLaunchUrl(url)) await launchUrl(url);
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      backgroundColor: AppTheme.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: AppTheme.textLight.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(4))),
              ),
              const SizedBox(height: 20),
              const Text('Filter & Sort',
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                      color: AppTheme.textDark)),
              const SizedBox(height: 20),
              const Text('Sort By',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMid,
                      fontFamily: 'Poppins')),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  _FilterChip(
                      label: 'Newest',
                      value: 'newest',
                      group: _sortBy,
                      onTap: (v) {
                        setSheetState(() => _sortBy = v);
                        setState(() => _sortBy = v);
                      }),
                  _FilterChip(
                      label: 'Price: Low→High',
                      value: 'price_low',
                      group: _sortBy,
                      onTap: (v) {
                        setSheetState(() => _sortBy = v);
                        setState(() => _sortBy = v);
                      }),
                  _FilterChip(
                      label: 'Price: High→Low',
                      value: 'price_high',
                      group: _sortBy,
                      onTap: (v) {
                        setSheetState(() => _sortBy = v);
                        setState(() => _sortBy = v);
                      }),
                ],
              ),
              const SizedBox(height: 20),
              const Text('Location',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMid,
                      fontFamily: 'Poppins')),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: _cities
                    .map((city) => _FilterChip(
                          label: city,
                          value: city,
                          group: _filterCity,
                          onTap: (v) {
                            setSheetState(() => _filterCity = v);
                            setState(() => _filterCity = v);
                          },
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Browse Products'),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.tune_rounded),
                onPressed: _showFilterSheet,
              ),
              if (_filterCity != 'All' || _sortBy != 'newest')
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                        color: AppTheme.accent, shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search, color: AppTheme.primary),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon:
                            const Icon(Icons.clear, color: AppTheme.textLight),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Active Filters
          if (_filterCity != 'All' || _sortBy != 'newest')
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  if (_filterCity != 'All')
                    _ActiveFilterTag(
                        label: '📍 $_filterCity',
                        onRemove: () => setState(() => _filterCity = 'All')),
                  if (_filterCity != 'All') const SizedBox(width: 8),
                  if (_sortBy != 'newest')
                    _ActiveFilterTag(
                      label: _sortBy == 'price_low' ? '↑ Price' : '↓ Price',
                      onRemove: () => setState(() => _sortBy = 'newest'),
                    ),
                ],
              ),
            ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("products")
                  .orderBy("createdAt", descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child:
                          CircularProgressIndicator(color: AppTheme.primary));
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return _EmptyState(message: 'No products available yet');
                }
                final products = _applyFilters(snapshot.data!.docs);
                if (products.isEmpty) {
                  return _EmptyState(message: 'No products match your filters');
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    return _ProductCard(
                      product: products[index],
                      onCall: () => callFarmer(products[index]['phone'] ?? ''),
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

class _ProductCard extends StatelessWidget {
  final QueryDocumentSnapshot product;
  final VoidCallback onCall;

  const _ProductCard({required this.product, required this.onCall});

  @override
  Widget build(BuildContext context) {
    String imagePath = product['image'] ?? '';
    double avgRating = (product['avgRating'] ?? 0.0).toDouble();
    int ratingCount = (product['ratingCount'] ?? 0);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product Image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: (imagePath.isNotEmpty && File(imagePath).existsSync())
                ? Image.file(File(imagePath),
                    height: 160, width: double.infinity, fit: BoxFit.cover)
                : Container(
                    height: 120,
                    color: AppTheme.primary.withOpacity(0.08),
                    child: const Center(
                        child: Text('🌾', style: TextStyle(fontSize: 48))),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name & Category
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product['name'] ?? '',
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                            fontFamily: 'Poppins'),
                      ),
                    ),
                    if ((product['category'] ?? '').isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          product['category'] ?? '',
                          style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.primary,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),

                // Rating
                if (ratingCount > 0)
                  Row(
                    children: [
                      ...List.generate(
                          5,
                          (i) => Icon(
                                i < avgRating.round()
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: 14,
                                color: AppTheme.accent,
                              )),
                      const SizedBox(width: 4),
                      Text(
                        '${avgRating.toStringAsFixed(1)} ($ratingCount)',
                        style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textLight,
                            fontFamily: 'Poppins'),
                      ),
                    ],
                  ),
                const SizedBox(height: 10),

                // Price & Quantity Row
                Row(
                  children: [
                    _InfoChip(
                        icon: Icons.currency_rupee,
                        label: '${product['price']}',
                        color: AppTheme.success),
                    const SizedBox(width: 8),
                    _InfoChip(
                        icon: Icons.scale_outlined,
                        label: '${product['quantity']}',
                        color: AppTheme.primary),
                    const SizedBox(width: 8),
                    _InfoChip(
                        icon: Icons.location_on_outlined,
                        label: '${product['location']}',
                        color: AppTheme.accent),
                  ],
                ),
                const SizedBox(height: 14),

                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onCall,
                        icon: const Icon(Icons.phone_outlined, size: 16),
                        label: const Text('Call'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          textStyle: const TextStyle(
                              fontSize: 13,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OrderScreen(product: product),
                          ),
                        ),
                        icon: const Icon(Icons.shopping_bag_outlined, size: 16),
                        label: const Text('Place Order'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          textStyle: const TextStyle(
                              fontSize: 13,
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _InfoChip(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 3),
          Text(label,
              style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label, value, group;
  final Function(String) onTap;
  const _FilterChip(
      {required this.label,
      required this.value,
      required this.group,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    bool selected = value == group;
    return GestureDetector(
      onTap: () => onTap(value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color:
              selected ? AppTheme.primary : AppTheme.primary.withOpacity(0.07),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : AppTheme.primary,
          ),
        ),
      ),
    );
  }
}

class _ActiveFilterTag extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;
  const _ActiveFilterTag({required this.label, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.primary,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w600)),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 14, color: AppTheme.primary),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;
  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🔍', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(message,
              style: const TextStyle(
                  color: AppTheme.textLight,
                  fontFamily: 'Poppins',
                  fontSize: 15)),
        ],
      ),
    );
  }
}
