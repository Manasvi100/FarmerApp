import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../app_theme.dart';
import '../../widgets/rating_widget.dart';

class RatingScreen extends StatefulWidget {
  final QueryDocumentSnapshot product;
  const RatingScreen({super.key, required this.product});

  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  int _selectedRating = 0;
  bool _isLoading = false;
  bool _alreadyRated = false;
  double _existingRating = 0;

  @override
  void initState() {
    super.initState();
    _checkExistingRating();
  }

  Future<void> _checkExistingRating() async {
    final user = FirebaseAuth.instance.currentUser;
    final existing = await FirebaseFirestore.instance
        .collection('ratings')
        .where('productId', isEqualTo: widget.product['productId'])
        .where('userId', isEqualTo: user?.uid)
        .get();

    if (existing.docs.isNotEmpty) {
      setState(() {
        _alreadyRated = true;
        _existingRating = (existing.docs.first['rating'] as num).toDouble();
        _selectedRating = _existingRating.toInt();
      });
    }
  }

  Future<void> _submitRating() async {
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a rating')),
      );
      return;
    }
    setState(() => _isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final productRef = FirebaseFirestore.instance
          .collection('products')
          .doc(widget.product['productId']);

      // Save/update rating doc
      final existing = await FirebaseFirestore.instance
          .collection('ratings')
          .where('productId', isEqualTo: widget.product['productId'])
          .where('userId', isEqualTo: user?.uid)
          .get();

      if (existing.docs.isNotEmpty) {
        await existing.docs.first.reference.update({
          'rating': _selectedRating,
          'updatedAt': Timestamp.now(),
        });
      } else {
        await FirebaseFirestore.instance.collection('ratings').add({
          'productId': widget.product['productId'],
          'userId': user!.uid,
          'rating': _selectedRating,
          'createdAt': Timestamp.now(),
        });
      }

      // Recalculate average rating
      final allRatings = await FirebaseFirestore.instance
          .collection('ratings')
          .where('productId', isEqualTo: widget.product['productId'])
          .get();

      if (allRatings.docs.isNotEmpty) {
        double sum =
            allRatings.docs.fold(0.0, (prev, d) => prev + (d['rating'] as num));
        double avg = sum / allRatings.docs.length;
        await productRef.update({
          'avgRating': double.parse(avg.toStringAsFixed(1)),
          'ratingCount': allRatings.docs.length,
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_alreadyRated
              ? '⭐ Rating updated!'
              : '⭐ Thanks for your rating!'),
          backgroundColor: AppTheme.success,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to submit rating. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _getRatingLabel(int rating) {
    switch (rating) {
      case 1:
        return 'Poor 😞';
      case 2:
        return 'Fair 😐';
      case 3:
        return 'Good 🙂';
      case 4:
        return 'Very Good 😊';
      case 5:
        return 'Excellent 🌟';
      default:
        return 'Tap a star to rate';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Rate Product')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Product Info Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Text('🌾', style: TextStyle(fontSize: 40)),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.product['productName'] ?? '',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                        color: AppTheme.textDark),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '₹${widget.product['productPrice']}',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textLight,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Already rated notice
            if (_alreadyRated)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: AppTheme.accent, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'You rated this product ${_existingRating.toInt()} ⭐. You can update it.',
                      style: const TextStyle(
                          fontSize: 13,
                          fontFamily: 'Poppins',
                          color: AppTheme.textMid),
                    ),
                  ],
                ),
              ),

            // Rating Stars
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppTheme.surface,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3))
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    'How would you rate this?',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        fontFamily: 'Poppins',
                        color: AppTheme.textDark),
                  ),
                  const SizedBox(height: 20),
                  RatingWidget(
                    initialRating: _selectedRating,
                    size: 44,
                    onRatingChanged: (r) => setState(() => _selectedRating = r),
                  ),
                  const SizedBox(height: 14),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      _getRatingLabel(_selectedRating),
                      key: ValueKey(_selectedRating),
                      style: TextStyle(
                        fontSize: 16,
                        fontFamily: 'Poppins',
                        fontWeight: FontWeight.w600,
                        color: _selectedRating > 0
                            ? AppTheme.accent
                            : AppTheme.textLight,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _submitRating,
                icon: _isLoading
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.star_rounded),
                label: Text(_alreadyRated ? 'Update Rating' : 'Submit Rating'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(
                      fontSize: 16,
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
