import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product_model.dart';
import '../models/transaction_model.dart';
import '../database/database_helper.dart';
import '../utils/format_currency.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  List<Product> _products = [];
  List<Product> _filteredProducts = [];
  final Map<int, int> _cart = {}; // productId -> qty
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final list = await DatabaseHelper.instance.readAllProducts();
    setState(() {
      _products = list;
      _filteredProducts = list;
    });
  }

  void _filterProducts(String query) {
    setState(() {
      _filteredProducts = _products
          .where((p) => p.namaProduk.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  void _addToCart(Product product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom + 20, left: 20, right: 20, top: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(product.namaProduk, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Masukkan Jumlah:'),
            TextField(
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: '1'),
              onSubmitted: (val) {
                final qty = int.tryParse(val) ?? 1;
                if (qty > 0) {
                  setState(() {
                    _cart[product.id!] = (_cart[product.id!] ?? 0) + qty;
                  });
                  Navigator.pop(ctx);
                }
              },
            ),
             const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  double get _totalPrice {
    double total = 0;
    _cart.forEach((id, qty) {
      final product = _products.firstWhere((p) => p.id == id);
      total += product.harga * qty;
    });
    return total;
  }

  void _showCart() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return SizedBox(
            height: MediaQuery.of(context).size.height * 0.8,
            child: Column(
              children: [
                AppBar(
                  title: const Text('Keranjang'),
                  automaticallyImplyLeading: false,
                  actions: [
                    IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context))
                  ],
                ),
                Expanded(
                  child: _cart.isEmpty
                      ? const Center(child: Text('Keranjang Kosong'))
                      : ListView.builder(
                          itemCount: _cart.length,
                          itemBuilder: (ctx, index) {
                            final id = _cart.keys.elementAt(index);
                            final qty = _cart[id]!;
                            final product = _products.firstWhere((p) => p.id == id);
                            return ListTile(
                              title: Text(product.namaProduk),
                              subtitle: Text('${formatCurrency(product.harga)} x $qty'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(formatCurrency(product.harga * qty), style: const TextStyle(fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle_outline),
                                    onPressed: () {
                                      setState(() {
                                        if (qty > 1) {
                                          _cart[id] = qty - 1;
                                        } else {
                                          _cart.remove(id);
                                        }
                                      });
                                      setModalState((){});
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -2))],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          Text(formatCurrency(_totalPrice), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _cart.isEmpty ? null : () {
                            Navigator.pop(context);
                            _processTransaction();
                          },
                          child: const Text('Bayar / Simpan'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
      ),
    );
  }

  Future<void> _processTransaction() async {
    // Save to DB
    final date = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
    final total = _totalPrice;

    final transaction = TransactionModel(
      tanggal: date,
      totalHarga: total,
    );

    List<TransactionDetail> details = [];
    _cart.forEach((id, qty) {
      final product = _products.firstWhere((p) => p.id == id);
      details.add(TransactionDetail(
        produkId: id,
        qty: qty,
        subtotal: product.harga * qty,
      ));
    });

    await DatabaseHelper.instance.createTransaction(transaction, details);

    setState(() {
      _cart.clear();
      _loadProducts(); // Reload mainly to update stocks if we were tracking them visually
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaksi Berhasil Disimpan!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Cari Produk...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: _filterProducts,
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredProducts.length,
              itemBuilder: (context, index) {
                final product = _filteredProducts[index];
                return ListTile(
                  title: Text(product.namaProduk),
                  subtitle: Text('Stok: ${product.stok}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(formatCurrency(product.harga)),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: product.stok > 0 ? () => _addToCart(product) : null,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          minimumSize: Size.zero, 
                        ),
                        child: const Text('Pilih'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -2))],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_cart.length} Item', style: const TextStyle(color: Colors.grey)),
                Text(formatCurrency(_totalPrice), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            ElevatedButton.icon(
              onPressed: _cart.isEmpty ? null : _showCart,
              icon: const Icon(Icons.shopping_cart),
              label: const Text('Keranjang'),
            ),
          ],
        ),
      ),
    );
  }
}
