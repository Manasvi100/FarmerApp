import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../app_theme.dart';
import '../chat_screen.dart';
import 'rating_screen.dart';

class MyOrdersScreen extends StatefulWidget {
  final String role; // 'farmer' or 'customer'
  const MyOrdersScreen({super.key, required this.role});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Stream<QuerySnapshot> _getOrdersStream(String? statusFilter) {
    final uid = user?.uid;
    final field = widget.role == 'farmer' ? 'farmerId' : 'buyerId';
    Query query = FirebaseFirestore.instance
        .collection('orders')
        .where(field, isEqualTo: uid);
    return query.snapshots();
  }

  List<QueryDocumentSnapshot> _filterByStatus(
      List<QueryDocumentSnapshot> docs, String? status) {
    if (status == null) return docs;
    return docs.where((d) => d['status'] == status).toList();
  }

  Future<void> _updateOrderStatus(String orderId, String newStatus) async {
    await FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .update({'status': newStatus});
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Order ${newStatus == 'confirmed' ? 'confirmed ✅' : 'cancelled ❌'}'),
          backgroundColor:
              newStatus == 'confirmed' ? AppTheme.success : AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(widget.role == 'farmer' ? 'Incoming Orders' : 'My Orders'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.accent,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Pending'),
            Tab(text: 'Confirmed'),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getOrdersStream(null),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: AppTheme.primary));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _EmptyOrders(role: widget.role);
          }
          final all = snapshot.data!.docs;
          final pending = _filterByStatus(all, 'pending');
          final confirmed = _filterByStatus(all, 'confirmed');

          return TabBarView(
            controller: _tabController,
            children: [
              _OrderList(
                  orders: all,
                  role: widget.role,
                  onUpdateStatus: _updateOrderStatus),
              _OrderList(
                  orders: pending,
                  role: widget.role,
                  onUpdateStatus: _updateOrderStatus),
              _OrderList(
                  orders: confirmed,
                  role: widget.role,
                  onUpdateStatus: _updateOrderStatus),
            ],
          );
        },
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<QueryDocumentSnapshot> orders;
  final String role;
  final Future<void> Function(String, String) onUpdateStatus;

  const _OrderList(
      {required this.orders, required this.role, required this.onUpdateStatus});

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('📭', style: TextStyle(fontSize: 48)),
            SizedBox(height: 12),
            Text('No orders here',
                style: TextStyle(
                    color: AppTheme.textLight,
                    fontFamily: 'Poppins',
                    fontSize: 15)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 12),
      itemCount: orders.length,
      itemBuilder: (ctx, i) {
        return _OrderCard(
          order: orders[i],
          role: role,
          onUpdateStatus: onUpdateStatus,
        );
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  final QueryDocumentSnapshot order;
  final String role;
  final Future<void> Function(String, String) onUpdateStatus;

  const _OrderCard(
      {required this.order, required this.role, required this.onUpdateStatus});

  Color _statusColor(String status) {
    switch (status) {
      case 'confirmed':
        return AppTheme.success;
      case 'cancelled':
        return AppTheme.error;
      default:
        return AppTheme.warning;
    }
  }

  IconData _statusIcon(String status) {
    switch (status) {
      case 'confirmed':
        return Icons.check_circle_rounded;
      case 'cancelled':
        return Icons.cancel_rounded;
      default:
        return Icons.pending_rounded;
    }
  }

  Future<void> _openOrderChat(BuildContext context) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null || currentUserId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Unable to determine your user account. Please sign in again.')),
      );
      return;
    }

    final farmerId =
        order['farmerId'] as String? ?? order['sellerId'] as String? ?? '';
    final customerId = role == 'customer'
        ? currentUserId
        : order['buyerId'] as String? ?? order['customerId'] as String? ?? '';

    if (farmerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Unable to find the farmer for this order.')),
      );
      return;
    }
    if (customerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Unable to find the customer for this order.')),
      );
      return;
    }

    final orderId = order.id;
    if (orderId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid order selected for chat.')),
      );
      return;
    }

    final chatId = ChatScreen.buildChatId(orderId, farmerId, customerId);
    debugPrint('Opening order chat: $chatId');

    final chatRef = FirebaseFirestore.instance.collection('chats').doc(chatId);
    final snapshot = await chatRef.get();
    if (!snapshot.exists) {
      await chatRef.set({
        'participants': [farmerId, customerId],
        'orderId': orderId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    var peerId = role == 'customer' ? farmerId : customerId;
    var peerName = role == 'customer' ? 'Farmer' : 'Customer';

    if (peerId.isNotEmpty) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(peerId)
            .get();
        final data = userDoc.data();
        if (data != null) {
          peerName = data['name'] as String? ??
              (data['email'] as String?)?.split('@')[0] ??
              peerName;
        }
      } catch (e) {
        debugPrint('Failed to load peer name for $peerId: $e');
      }
    }

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          chatId: chatId,
          orderId: orderId,
          farmerId: farmerId,
          customerId: customerId,
          peerId: peerId,
          peerName: peerName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = order['status'] ?? 'pending';
    final createdAt = (order['createdAt'] as Timestamp).toDate();
    final dateStr = '${createdAt.day}/${createdAt.month}/${createdAt.year}';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3))
        ],
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: _statusColor(status).withOpacity(0.06),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Icon(_statusIcon(status),
                    color: _statusColor(status), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order['productName'] ?? 'Product',
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        fontFamily: 'Poppins',
                        color: AppTheme.textDark),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: _statusColor(status).withOpacity(0.4)),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _statusColor(status),
                        fontFamily: 'Poppins'),
                  ),
                ),
              ],
            ),
          ),

          // Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _InfoRow(
                    icon: Icons.scale_outlined,
                    label: 'Quantity',
                    value: order['quantity'] ?? ''),
                const SizedBox(height: 8),
                _InfoRow(
                    icon: Icons.currency_rupee,
                    label: 'Price',
                    value: '₹${order['productPrice']}'),
                if (role == 'farmer') ...[
                  const SizedBox(height: 8),
                  _InfoRow(
                      icon: Icons.person_outline,
                      label: 'From',
                      value: order['buyerEmail'] ?? ''),
                ],
                if ((order['note'] ?? '').isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _InfoRow(
                      icon: Icons.notes_outlined,
                      label: 'Note',
                      value: order['note']),
                ],
                const SizedBox(height: 8),
                _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: dateStr),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _openOrderChat(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      side: const BorderSide(color: AppTheme.primary),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(
                      role == 'customer'
                          ? 'Chat with Farmer'
                          : 'Chat with Customer',
                      style: const TextStyle(
                          fontFamily: 'Poppins', fontWeight: FontWeight.w600),
                    ),
                  ),
                ),

                // Action Buttons for Farmer (only on pending orders)
                if (role == 'farmer' && status == 'pending') ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () =>
                              onUpdateStatus(order.id, 'cancelled'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.error,
                            side: const BorderSide(color: AppTheme.error),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text('Reject',
                              style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () =>
                              onUpdateStatus(order.id, 'confirmed'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.success,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                          child: const Text('Confirm Order',
                              style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                ],

                // Customer can cancel pending orders
                if (role == 'customer' && status == 'pending') ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => onUpdateStatus(order.id, 'cancelled'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.error,
                        side: const BorderSide(color: AppTheme.error),
                      ),
                      child: const Text('Cancel Order',
                          style: TextStyle(
                              fontFamily: 'Poppins',
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],

                // Customer can rate confirmed orders
                if (role == 'customer' && status == 'confirmed') ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RatingScreen(
                              product: order,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.star_rounded, color: Colors.white),
                      label: const Text(
                        'Rate Product',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppTheme.textLight),
        const SizedBox(width: 8),
        Text('$label: ',
            style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textLight,
                fontFamily: 'Poppins')),
        Expanded(
          child: Text(value,
              style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textDark,
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  final String role;
  const _EmptyOrders({required this.role});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📦', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          Text(
            role == 'farmer'
                ? 'No orders received yet'
                : 'You haven\'t placed any orders',
            style: const TextStyle(
                color: AppTheme.textLight, fontFamily: 'Poppins', fontSize: 15),
          ),
          const SizedBox(height: 8),
          Text(
            role == 'farmer'
                ? 'Orders from customers will appear here'
                : 'Browse products and place your first order!',
            style: const TextStyle(
                color: AppTheme.textLight, fontFamily: 'Poppins', fontSize: 12),
          ),
        ],
      ),
    );
  }
}
