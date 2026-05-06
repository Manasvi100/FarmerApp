import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../app_theme.dart';

class OrderScreen extends StatefulWidget {
  final QueryDocumentSnapshot product;
  const OrderScreen({super.key, required this.product});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final quantityController = TextEditingController();
  final noteController = TextEditingController();
  bool _isLoading = false;

  Future<void> placeOrder() async {
    if (quantityController.text.trim().isEmpty) {
      _showSnack('Please enter quantity');
      return;
    }
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final product = widget.product;

      await FirebaseFirestore.instance.collection('orders').add({
        'productId': product.id,
        'productName': product['name'],
        'productPrice': product['price'],
        'buyerId': user!.uid,
        'buyerEmail': user.email,
        'farmerId': product['farmerId'],
        'quantity': quantityController.text.trim(),
        'note': noteController.text.trim(),
        'status': 'pending',
        'createdAt': Timestamp.now(),
      });

      if (!mounted) return;
      _showSuccessDialog();
    } catch (e) {
      _showSnack('Failed to place order. Try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.success.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded,
                  color: AppTheme.success, size: 48),
            ),
            const SizedBox(height: 16),
            const Text(
              'Order Placed! 🎉',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Poppins',
                  color: AppTheme.textDark),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your order has been sent to the farmer. They will contact you soon.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textLight,
                  fontFamily: 'Poppins'),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pop(context);
                },
                child: const Text('Great, thanks!'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    String imagePath = product['image'] ?? '';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Place Order')),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Summary Card
            Container(
              margin: const EdgeInsets.all(16),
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
                  // Image
                  ClipRRect(
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(18)),
                    child: (imagePath.isNotEmpty &&
                            File(imagePath).existsSync())
                        ? Image.file(File(imagePath),
                            height: 150,
                            width: double.infinity,
                            fit: BoxFit.cover)
                        : Container(
                            height: 100,
                            color: AppTheme.primary.withOpacity(0.08),
                            child: const Center(
                                child:
                                    Text('🌾', style: TextStyle(fontSize: 40))),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product['name'] ?? '',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              fontFamily: 'Poppins',
                              color: AppTheme.textDark),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _DetailChip(
                                icon: Icons.currency_rupee,
                                label: 'Price',
                                value: '₹${product['price']}',
                                color: AppTheme.success),
                            const SizedBox(width: 12),
                            _DetailChip(
                                icon: Icons.location_on_outlined,
                                label: 'From',
                                value: '${product['location']}',
                                color: AppTheme.primary),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _DetailChip(
                            icon: Icons.scale_outlined,
                            label: 'Available',
                            value: '${product['quantity']}',
                            color: AppTheme.accent),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Order Form
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Order Details',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                        color: AppTheme.textDark),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: quantityController,
                    decoration: const InputDecoration(
                      labelText: 'Quantity required *',
                      hintText: 'e.g. 5kg, 2 boxes',
                      prefixIcon:
                          Icon(Icons.scale_outlined, color: AppTheme.primary),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: noteController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Note to farmer (optional)',
                      hintText: 'Any special instructions...',
                      prefixIcon:
                          Icon(Icons.notes_outlined, color: AppTheme.primary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppTheme.accent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: AppTheme.accent.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline,
                            color: AppTheme.accent, size: 18),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'The farmer will contact you to confirm your order and arrange delivery.',
                            style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textMid,
                                fontFamily: 'Poppins'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : placeOrder,
                      icon: _isLoading
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.shopping_bag_outlined),
                      label: Text(
                          _isLoading ? 'Placing Order...' : 'Confirm Order'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(
                            fontSize: 16,
                            fontFamily: 'Poppins',
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  const _DetailChip(
      {required this.icon,
      required this.label,
      required this.value,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text('$label: ',
            style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textLight,
                fontFamily: 'Poppins')),
        Text(value,
            style: TextStyle(
                fontSize: 13,
                color: color,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}
