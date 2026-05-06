import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../app_theme.dart';

// NOTE: Sort logic is built into ViewProductsScreen for seamless UX.
// This standalone screen is available for deep-linking.

class SortScreen extends StatefulWidget {
  const SortScreen({super.key});

  @override
  State<SortScreen> createState() => _SortScreenState();
}

class _SortScreenState extends State<SortScreen> {
  String _sortMode = 'newest';

  final List<Map<String, dynamic>> _sortOptions = [
    {
      'value': 'newest',
      'label': 'Newest First',
      'icon': Icons.schedule_outlined,
      'desc': 'Most recently added products'
    },
    {
      'value': 'price_low',
      'label': 'Price: Low to High',
      'icon': Icons.trending_up_rounded,
      'desc': 'Budget-friendly options first'
    },
    {
      'value': 'price_high',
      'label': 'Price: High to Low',
      'icon': Icons.trending_down_rounded,
      'desc': 'Premium products first'
    },
  ];

  List<QueryDocumentSnapshot> _sort(List<QueryDocumentSnapshot> docs) {
    final list = List<QueryDocumentSnapshot>.from(docs);
    if (_sortMode == 'price_low') {
      list.sort((a, b) {
        int pa = int.tryParse(a['price'].toString()) ?? 0;
        int pb = int.tryParse(b['price'].toString()) ?? 0;
        return pa.compareTo(pb);
      });
    } else if (_sortMode == 'price_high') {
      list.sort((a, b) {
        int pa = int.tryParse(a['price'].toString()) ?? 0;
        int pb = int.tryParse(b['price'].toString()) ?? 0;
        return pb.compareTo(pa);
      });
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Sort Products')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Sort By',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                        color: AppTheme.textDark)),
                const SizedBox(height: 12),
                ..._sortOptions.map((opt) => _SortOption(
                      icon: opt['icon'] as IconData,
                      label: opt['label'] as String,
                      desc: opt['desc'] as String,
                      selected: _sortMode == opt['value'],
                      onTap: () =>
                          setState(() => _sortMode = opt['value'] as String),
                    )),
              ],
            ),
          ),
          const Divider(height: 1),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Results',
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Poppins',
                    color: AppTheme.textDark)),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('products')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(
                      child:
                          CircularProgressIndicator(color: AppTheme.primary));
                }
                if (!snap.hasData || snap.data!.docs.isEmpty) {
                  return const Center(
                      child: Text('No products',
                          style: TextStyle(
                              color: AppTheme.textLight,
                              fontFamily: 'Poppins')));
                }
                final sorted = _sort(snap.data!.docs);
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: sorted.length,
                  itemBuilder: (ctx, i) {
                    final p = sorted[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 6,
                              offset: const Offset(0, 2))
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                              color: AppTheme.success.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10)),
                          child: Text(
                            '₹${p['price']}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.success,
                                fontFamily: 'Poppins',
                                fontSize: 13),
                          ),
                        ),
                        title: Text(p['name'] ?? '',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Poppins',
                                fontSize: 14)),
                        subtitle: Text('${p['quantity']} • ${p['location']}',
                            style: const TextStyle(
                                color: AppTheme.textLight,
                                fontSize: 12,
                                fontFamily: 'Poppins')),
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

class _SortOption extends StatelessWidget {
  final IconData icon;
  final String label, desc;
  final bool selected;
  final VoidCallback onTap;
  const _SortOption(
      {required this.icon,
      required this.label,
      required this.desc,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color:
              selected ? AppTheme.primary.withOpacity(0.06) : AppTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: selected ? AppTheme.primary : const Color(0xFFE2E8F0),
              width: selected ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Icon(icon,
                color: selected ? AppTheme.primary : AppTheme.textLight,
                size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color:
                              selected ? AppTheme.primary : AppTheme.textDark,
                          fontFamily: 'Poppins',
                          fontSize: 14)),
                  Text(desc,
                      style: const TextStyle(
                          color: AppTheme.textLight,
                          fontSize: 11,
                          fontFamily: 'Poppins')),
                ],
              ),
            ),
            Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? AppTheme.primary : AppTheme.textLight),
          ],
        ),
      ),
    );
  }
}
