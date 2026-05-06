import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../farmer/farmer_dashboard.dart';
import '../customer/customer_dashboard.dart';
import '../../app_theme.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? _selectedRole;
  bool _isLoading = false;

  Future<void> saveRole(String role) async {
    setState(() {
      _selectedRole = role;
      _isLoading = true;
    });

    try {
      User? user = FirebaseAuth.instance.currentUser;
      await FirebaseFirestore.instance.collection("users").doc(user!.uid).set({
        "email": user.email,
        "role": role,
        "createdAt": Timestamp.now(),
      });

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => role == "farmer"
              ? const FarmerDashboard()
              : const CustomerDashboard(),
        ),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text('🌾', style: TextStyle(fontSize: 36)),
              ),
              const SizedBox(height: 24),
              const Text(
                'What best\ndescribes you?',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textDark,
                  fontFamily: 'Poppins',
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Choose your role to personalize your experience',
                style: TextStyle(
                  fontSize: 14,
                  color: AppTheme.textLight,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 40),
              _RoleCard(
                emoji: '👨‍🌾',
                title: 'I\'m a Farmer',
                subtitle: 'List and sell your fresh produce directly to buyers',
                color: AppTheme.primary,
                selected: _selectedRole == 'farmer',
                onTap: _isLoading ? null : () => saveRole('farmer'),
              ),
              const SizedBox(height: 16),
              _RoleCard(
                emoji: '🛒',
                title: 'I\'m a Customer',
                subtitle: 'Browse and buy fresh produce straight from farmers',
                color: AppTheme.accent,
                selected: _selectedRole == 'customer',
                onTap: _isLoading ? null : () => saveRole('customer'),
              ),
              if (_isLoading) ...[
                const SizedBox(height: 32),
                const Center(
                    child: CircularProgressIndicator(color: AppTheme.primary)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  const _RoleCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selected ? color : AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? color : const Color(0xFFE2E8F0),
            width: selected ? 2 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? color.withOpacity(0.25)
                  : Colors.black.withOpacity(0.05),
              blurRadius: selected ? 12 : 6,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(22),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withOpacity(0.2)
                    : color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 28)),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                      color: selected ? Colors.white : AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontFamily: 'Poppins',
                      color: selected
                          ? Colors.white.withOpacity(0.85)
                          : AppTheme.textLight,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.arrow_forward_ios,
              color: selected ? Colors.white : AppTheme.textLight,
              size: selected ? 24 : 16,
            ),
          ],
        ),
      ),
    );
  }
}
