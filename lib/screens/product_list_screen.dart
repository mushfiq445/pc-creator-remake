import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/order_item.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../widgets/product_card.dart';
import 'add_product_screen.dart';
import 'product_detail_screen.dart';
import 'order_screen.dart';
import 'dashboard_screen.dart';
import 'customers_list_screen.dart';
import 'qr_scanner_screen.dart';
import 'payment_history_screen.dart';
import 'all_orders_screen.dart';

enum _MoreMenuAction { paymentHistory, customers, allOrders, refresh }

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _firestore = FirestoreService();
  final _auth = AuthService();
  final _searchCtrl = TextEditingController();
  String _query = '';

  // In-memory cart shared with the Order screen. Two staff members on
  // separate devices each keep their own local cart; the underlying
  // product/customer/order data all stays in sync through Firestore.
  final List<OrderItem> _cart = [];

  // Created once rather than inline in build(): the search field below
  // calls setState() on every keystroke, and re-evaluating
  // _firestore.streamProducts()/streamLowStockProducts() inside build()
  // would create a brand-new Stream (and resubscribe to Firestore) on
  // every single keystroke, causing the product list to flicker back to
  // a loading state while typing.
  late final Stream<List<Product>> _productsStream =
      _firestore.streamProducts();
  late final Stream<List<Product>> _lowStockStream =
      _firestore.streamLowStockProducts();

  void _addToCart(Product product) {
    final existing = _cart.indexWhere((i) => i.product.id == product.id);
    setState(() {
      if (existing >= 0) {
        _cart[existing].quantity++;
      } else {
        _cart.add(OrderItem(product: product));
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('${product.name} অর্ডারে যোগ হয়েছে'),
          duration: const Duration(seconds: 1)),
    );
  }

  void _handleMoreMenuAction(_MoreMenuAction action) {
    switch (action) {
      case _MoreMenuAction.paymentHistory:
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const PaymentHistoryScreen()));
        break;
      case _MoreMenuAction.customers:
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const CustomersListScreen()));
        break;
      case _MoreMenuAction.allOrders:
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const AllOrdersScreen()));
        break;
      case _MoreMenuAction.refresh:
        // Product/order streams are already realtime, so there's nothing
        // stale to re-fetch - this just forces an immediate rebuild
        // (e.g. after reconnecting) and gives clear feedback that the
        // action was received.
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('তথ্য রিফ্রেশ করা হয়েছে।'),
            duration: Duration(seconds: 1)));
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NAZAH · পণ্যসমূহ'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'স্ক্যান করুন',
            onPressed: () async {
              final product = await Navigator.push<Product?>(
                context,
                MaterialPageRoute(builder: (_) => const QrScannerScreen()),
              );
              if (product != null) _addToCart(product);
            },
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'ড্যাশবোর্ড',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DashboardScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.people_outline),
            tooltip: 'গ্রাহকগণ',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CustomersListScreen()),
            ),
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.receipt_long),
                tooltip: 'অর্ডার/রসিদে যান',
                onPressed: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => OrderScreen(cart: _cart)),
                  );
                  setState(() {}); // refresh cart badge after returning
                },
              ),
              if (_cart.isNotEmpty)
                Positioned(
                  right: 6,
                  top: 6,
                  child: CircleAvatar(
                    radius: 8,
                    backgroundColor: Colors.red,
                    child: Text('${_cart.length}',
                        style:
                            const TextStyle(fontSize: 10, color: Colors.white)),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'লগ আউট',
            onPressed: () => _auth.signOut(),
          ),
          PopupMenuButton<_MoreMenuAction>(
            tooltip: 'আরও',
            icon: const Icon(Icons.more_vert),
            onSelected: _handleMoreMenuAction,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _MoreMenuAction.paymentHistory,
                child: ListTile(
                  leading: Icon(Icons.receipt_long_outlined),
                  title: Text('Payment History / বাকি খাতা'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: _MoreMenuAction.customers,
                child: ListTile(
                  leading: Icon(Icons.people_alt_outlined),
                  title: Text('Customers List'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: _MoreMenuAction.allOrders,
                child: ListTile(
                  leading: Icon(Icons.list_alt_outlined),
                  title: Text('All Orders'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: _MoreMenuAction.refresh,
                child: ListTile(
                  leading: Icon(Icons.refresh),
                  title: Text('Refresh Data'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddProductScreen()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('পণ্য যোগ করুন'),
      ),
      body: Column(
        children: [
          StreamBuilder<List<Product>>(
            stream: _lowStockStream,
            builder: (context, snapshot) {
              final lowStock = snapshot.data ?? [];
              if (lowStock.isEmpty) return const SizedBox.shrink();
              return Container(
                width: double.infinity,
                color: Colors.red.shade50,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: Colors.red.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${lowStock.length}টি পণ্যের স্টক কম আছে: '
                        '${lowStock.take(3).map((p) => p.name).join(', ')}'
                        '${lowStock.length > 3 ? '...' : ''}',
                        style:
                            TextStyle(color: Colors.red.shade900, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'নাম বা পণ্য কোড দিয়ে খুঁজুন...',
                prefixIcon: const Icon(Icons.search),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Product>>(
              stream: _productsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('ত্রুটি: ${snapshot.error}'));
                }
                final all = snapshot.data ?? [];
                final filtered = _firestore.filterProducts(all, _query);

                if (filtered.isEmpty) {
                  return const Center(child: Text('কোনো পণ্য পাওয়া যায়নি।'));
                }

                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final product = filtered[index];
                    return ProductCard(
                      product: product,
                      onAddToOrder: () => _addToCart(product),
                      onDelete: () => _firestore.deleteProduct(product.id),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(product: product),
                        ),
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
