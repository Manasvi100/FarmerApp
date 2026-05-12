// ============================================================
// FILE: farmer_dashboard.dart
// WHAT IT DOES: This is the HOME SCREEN for the farmer.
// After logging in, the farmer lands here.
// It shows: stats (products/orders/pending), quick action
// buttons, and a scrollable list of their own products.
// ============================================================

import 'dart:io'; // Needed to load images from the device's local storage using File()

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // For getting the logged-in farmer's info
import 'package:cloud_firestore/cloud_firestore.dart'; // For reading/deleting data from Firestore database
import 'add_product_screen.dart'; // The screen to add a new product
import '../auth/login_screen.dart'; // The login screen (used after logout)
import '../features/my_orders.dart'; // Screen to view orders
import '../../app_theme.dart'; // Custom colors and styles for the app
import '../../widgets/language_selector.dart'; // Widget in AppBar to switch language
import '../../l10n/app_localizations.dart'; // Provides translated strings (multi-language support)

// ============================================================
// MAIN CLASS: FarmerDashboard
// TYPE: StatelessWidget
// WHY StatelessWidget? Because this screen does NOT manage
// any local state itself. All live data (products, orders)
// is fetched using StreamBuilder which handles its own
// rebuilding whenever Firestore data changes.
// ============================================================
class FarmerDashboard extends StatelessWidget {
  const FarmerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    // Get the currently logged-in farmer from Firebase Authentication
    // This gives us uid (unique ID) and email of the farmer
    final user = FirebaseAuth.instance.currentUser;

    // Get the localization object — used to show text in the correct language
    // The '!' means we're asserting it won't be null (it's always set up in main.dart)
    final appLocalizations = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor:
          AppTheme.background, // Light background color from app theme

      // ── APP BAR ────────────────────────────────────────────
      appBar: AppBar(
        title: Text(appLocalizations.farmerDashboard), // Localized title text
        automaticallyImplyLeading:
            false, // Hides the back arrow (this is a root screen)
        actions: [
          // Language switch dropdown in the top-right
          const LanguageSelector(),

          // Logout button (icon looks like a door with arrow)
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              // Step 1: Sign out from Firebase Authentication
              await FirebaseAuth.instance.signOut();

              // Step 2: Safety check — if the widget is no longer
              // in the widget tree (e.g., user navigated away), stop here
              if (!context.mounted) return;

              // Step 3: Navigate to LoginScreen and remove ALL previous
              // screens from the navigation stack (so back button doesn't
              // bring the farmer back to dashboard)
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false, // false means remove every route in the stack
              );
            },
          ),
        ],
      ),

      // ── BODY ───────────────────────────────────────────────
      // SingleChildScrollView allows the whole page to scroll vertically
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── SECTION 1: GREEN HEADER BANNER ─────────────
            // A decorative banner at the top showing the farmer's
            // profile emoji and their name (extracted from email)
            Container(
              width: double.infinity, // Stretches full screen width
              decoration: const BoxDecoration(
                color: AppTheme.primary, // Green background color
                borderRadius: BorderRadius.only(
                  // Only bottom corners are rounded (top corners stay square
                  // because they touch the AppBar)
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
                      // Circular avatar container with a semi-transparent white background
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white
                              .withOpacity(0.15), // 15% white = subtle circle
                          shape: BoxShape.circle,
                        ),
                        child: const Text('👨‍🌾',
                            style: TextStyle(fontSize: 28)), // Farmer emoji
                      ),
                      const SizedBox(width: 16), // Horizontal spacing

                      // Farmer name and welcome text
                      Expanded(
                        // Expanded prevents overflow if email is long
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // "Welcome Back, Farmer!" subtitle in muted white
                            Text(
                              appLocalizations.welcomeBackFarmer,
                              style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  fontFamily: 'Poppins'),
                            ),
                            // Display farmer's username: take email, split at '@',
                            // and show only the part before '@'
                            // e.g. "ravi@gmail.com" → shows "ravi"
                            // If email is null, show "Farmer" as fallback
                            Text(
                              user?.email?.split('@')[0] ?? 'Farmer',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Poppins',
                              ),
                              overflow: TextOverflow
                                  .ellipsis, // Shows "..." if name is too long
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── SECTION 2: STATS ROW ────────────────────────
            // Shows 3 stat cards: Total Products | Total Orders | Pending Orders
            // Uses TWO nested StreamBuilders to listen to Firestore in real-time
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: StreamBuilder<QuerySnapshot>(
                // OUTER StreamBuilder: listens to 'products' collection in Firestore
                // Filters only products belonging to this farmer using their uid
                stream: FirebaseFirestore.instance
                    .collection('products')
                    .where('farmerId',
                        isEqualTo: user?.uid) // Only THIS farmer's products
                    .snapshots(), // .snapshots() returns a live stream (updates automatically)
                builder: (ctx, prodSnap) {
                  return StreamBuilder<QuerySnapshot>(
                    // INNER StreamBuilder: listens to 'orders' collection
                    // Again filtered by the farmer's uid
                    stream: FirebaseFirestore.instance
                        .collection('orders')
                        .where('farmerId', isEqualTo: user?.uid)
                        .snapshots(),
                    builder: (ctx, orderSnap) {
                      // Count total products (0 if data not yet loaded)
                      int products = prodSnap.data?.docs.length ?? 0;

                      // Count total orders (0 if data not yet loaded)
                      int orders = orderSnap.data?.docs.length ?? 0;

                      // Count only orders where status field equals 'pending'
                      // Uses .where() on the list to filter, then counts
                      int pending = orderSnap.data?.docs
                              .where((d) => d['status'] == 'pending')
                              .length ??
                          0;

                      // Display 3 stat cards in a horizontal row
                      return Row(
                        children: [
                          // Products stat card (green)
                          _StatCard(
                              label: appLocalizations.products,
                              value: '$products',
                              icon: Icons.inventory_2_outlined,
                              color: AppTheme.primary),
                          const SizedBox(width: 12),
                          // Orders stat card (accent color)
                          _StatCard(
                              label: appLocalizations.orders,
                              value: '$orders',
                              icon: Icons.shopping_bag_outlined,
                              color: AppTheme.accent),
                          const SizedBox(width: 12),
                          // Pending stat card (red/error color)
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

            // ── SECTION 3: QUICK ACTIONS ────────────────────
            // Section heading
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

            // Two action buttons side by side using a Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  // Action 1: Add Product — navigates to AddProductScreen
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
                  // Action 2: View Orders — navigates to MyOrdersScreen
                  // Passes role: 'farmer' so the orders screen knows whose perspective to show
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
            // ── SECTION 4: MY PRODUCTS LIST ─────────────────
            // Section heading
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

            // StreamBuilder listens to this farmer's products from Firestore in real-time
            StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('products')
                    .where('farmerId',
                        isEqualTo: user?.uid) // Filter by this farmer
                    .snapshots(),
                builder: (ctx, snapshot) {
                  // CASE 1: Something went wrong with Firestore
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  // CASE 2: Data is still loading — show a spinner
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    );
                  }

                  // Extract the list of product documents
                  final products = snapshot.data!.docs;

                  // CASE 3: No products found yet
                  if (products.isEmpty) {
                    return Center(
                      child: Text(appLocalizations.noProductsYet),
                    );
                  }

                  // CASE 4: Products exist — build a scrollable list
                  // shrinkWrap: true is needed because ListView is inside a Column
                  // NeverScrollableScrollPhysics prevents inner scroll conflict
                  // (the outer SingleChildScrollView handles all scrolling)
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length,
                    itemBuilder: (ctx, i) {
                      // Build one _FarmerProductTile per product document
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

      // ── FLOATING ACTION BUTTON ──────────────────────────
      // Fixed green button at the bottom-right for quick product addition
      // Same action as the "Add Product" quick action card above
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddProductScreen()),
        ),
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(appLocalizations.addProduct,
            style: const TextStyle(
                color: Colors.white,
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600)),
      ),
    );
  }
}

// ============================================================
// HELPER WIDGET: _StatCard
// PURPOSE: Displays a single statistics card (icon + number + label)
// Used 3 times in the stats row for Products, Orders, Pending
// The leading underscore (_) means it's PRIVATE to this file
// ============================================================
class _StatCard extends StatelessWidget {
  final String label; // Text below the number e.g. "Products"
  final String value; // The number to display e.g. "5"
  final IconData icon; // The icon shown above the number
  final Color color; // Color for icon and number text

  const _StatCard(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      // Takes equal share of the Row width (all 3 cards share space equally)
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface, // White/light card background
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            // Subtle shadow to make the card "float" above background
            BoxShadow(
                color:
                    Colors.black.withOpacity(0.05), // Very light black shadow
                blurRadius: 8,
                offset: const Offset(0, 2)) // Shadow goes 2px downward
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22), // Colored icon at top
            const SizedBox(height: 6),
            // Big bold number in the card's color
            Text(value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontFamily: 'Poppins')),
            // Small muted label below the number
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

// ============================================================
// HELPER WIDGET: _ActionCard
// PURPOSE: A tappable action card with icon + label
// Used for "Add Product" and "View Orders" quick action buttons
// Uses GestureDetector (not a Button) for full-area tap detection
// ============================================================
class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback
      onTap; // VoidCallback = a function that takes no args and returns nothing

  const _ActionCard(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap, // Calls the provided callback function when tapped
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          // Background is the card's color at 8% opacity (very light tint)
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          // Border is the card's color at 20% opacity (slightly visible outline)
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30), // Large icon in card color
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

// ============================================================
// HELPER WIDGET: _FarmerProductTile
// PURPOSE: Displays one product row in the "My Products" list
// Shows: product image | name | price/quantity/location | delete button
// Receives a Firestore document (QueryDocumentSnapshot) as data source
// ============================================================
class _FarmerProductTile extends StatelessWidget {
  final QueryDocumentSnapshot product; // One Firestore document = one product
  final AppLocalizations
      appLocalizations; // For localized text in the delete dialog

  const _FarmerProductTile({
    required this.product,
    required this.appLocalizations,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12), // Space between cards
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

        // LEFT SIDE: Product image thumbnail
        leading: ClipRRect(
          borderRadius:
              BorderRadius.circular(10), // Rounded corners on the image
          child: (product['image'] != null && product['image'] != '')
              // If an image path is saved in Firestore, load it from device storage
              // product['image'] holds a local file path like "/data/user/.../abc.jpg"
              ? Image.file(
                  File(product['image']), // Load from local file system
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover, // Crop/fill the 48x48 square
                )
              // If no image: show a grey placeholder box with an image icon
              : Container(
                  width: 48,
                  height: 48,
                  color: Colors.grey[200],
                  child: const Icon(Icons.image, size: 20),
                ),
        ),

        // MIDDLE: Product name (title) and price/quantity/location (subtitle)
        title: Text(
          product['name'] ??
              '', // Safely get 'name' field, fallback to empty string
          style: const TextStyle(
              fontWeight: FontWeight.w600, fontFamily: 'Poppins', fontSize: 15),
        ),
        subtitle: Text(
          // Combines price, quantity, and location in one line with bullet separators
          '₹${product['price']} • ${product['quantity']} • ${product['location']}',
          style: const TextStyle(
              color: AppTheme.textLight, fontFamily: 'Poppins', fontSize: 12),
        ),

        // RIGHT SIDE: Delete button
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline,
              color: AppTheme.error), // Red trash icon
          onPressed: () async {
            // Show a confirmation dialog before deleting
            // showDialog returns whatever value was passed to Navigator.pop()
            // We expect true (confirmed) or false (cancelled)
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                title: Text(appLocalizations.deleteProduct,
                    style: const TextStyle(fontFamily: 'Poppins')),
                content: Text(appLocalizations.deleteProductConfirm,
                    style: const TextStyle(fontFamily: 'Poppins')),
                actions: [
                  // Cancel button → closes dialog, returns false
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: Text(appLocalizations.cancel)),
                  // Delete button → closes dialog, returns true
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(
                      appLocalizations.delete,
                      style: const TextStyle(color: AppTheme.error), // Red text
                    ),
                  ),
                ],
              ),
            );

            // Only delete if the farmer confirmed (tapped "Delete")
            if (confirm == true) {
              // Delete this specific document from the 'products' collection
              // product.id is the Firestore auto-generated document ID
              await FirebaseFirestore.instance
                  .collection('products')
                  .doc(product.id)
                  .delete();
              // No need to manually update the UI — the StreamBuilder
              // automatically detects the deletion and rebuilds the list
            }
          },
        ),
      ),
    );
  }
}
