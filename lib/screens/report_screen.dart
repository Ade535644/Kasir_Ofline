import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/transaction_model.dart';
import '../utils/format_currency.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  DateTime _selectedDate = DateTime.now();
  late Future<List<TransactionModel>> _transactionsFuture;
  late Future<double> _revenueFuture;
  late Future<int> _countFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    setState(() {
      _transactionsFuture = DatabaseHelper.instance.readTransactionsByDate(dateStr);
      _revenueFuture = DatabaseHelper.instance.getTodayRevenue(dateStr);
      _countFuture = DatabaseHelper.instance.getTodayTransactionCount(dateStr);
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _loadData();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Penjualan'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: _pickDate,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue.shade50,
            width: double.infinity,
            child: Column(
              children: [
                Text(dateStr, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FutureBuilder<int>(
                        future: _countFuture,
                        builder: (context, snapshot) {
                          return _buildStatItem('Total Transaksi', '${snapshot.data ?? 0}');
                        },
                      ),
                    ),
                    Expanded(
                      child: FutureBuilder<double>(
                        future: _revenueFuture,
                        builder: (context, snapshot) {
                          return _buildStatItem('Total Pendapatan', formatCurrency(snapshot.data ?? 0));
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<TransactionModel>>(
              future: _transactionsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('Tidak ada transaksi pada tanggal ini'));
                }

                final transactions = snapshot.data!;
                return ListView.separated(
                  itemCount: transactions.length,
                  separatorBuilder: (ctx, i) => const Divider(),
                  itemBuilder: (context, index) {
                    final trans = transactions[index];
                    return ListTile(
                      leading: const Icon(Icons.receipt),
                      title: Text('ID: ${trans.id}'),
                      subtitle: Text(trans.tanggal.split(' ')[1]), // Show time only
                      trailing: Text(formatCurrency(trans.totalHarga),
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                      onTap: () {
                         _showTransactionDetail(trans);
                      },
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

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ],
    );
  }

  void _showTransactionDetail(TransactionModel transaction) async {
      final details = await DatabaseHelper.instance.readTransactionDetails(transaction.id!);
      
      showModalBottomSheet(
        context: context,
        builder: (ctx) => Column(
          children: [
            AppBar(
              title: Text('Detail Transaksi #${transaction.id}'),
              automaticallyImplyLeading: false,
              actions: [IconButton(icon: const Icon(Icons.close), onPressed: ()=> Navigator.pop(ctx))],
            ),
            Expanded(
              child: ListView.builder(
                itemCount: details.length,
                itemBuilder: (context, index) {
                  final item = details[index];
                  return ListTile(
                    title: Text(item.productName ?? 'Produk dihapus'),
                    subtitle: Text('${item.qty} x'),
                    trailing: Text(formatCurrency(item.subtotal)),
                  );
                },
              ),
            ),
            Padding(
               padding: const EdgeInsets.all(16.0),
               child: Row(
                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
                 children: [
                   const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                   Text(formatCurrency(transaction.totalHarga), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                 ],
               ),
            )
          ],
        )
      );
  }
}
