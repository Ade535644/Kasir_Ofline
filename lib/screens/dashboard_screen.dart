import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/transaction_model.dart';
import '../utils/format_currency.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, dynamic>> _dashboardData;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  void _refreshData() {
    setState(() {
      _dashboardData = _loadData();
    });
  }

  Future<Map<String, dynamic>> _loadData() async {
    final db = DatabaseHelper.instance;
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    final productCount = await db.countProducts();
    final todayTransCount = await db.getTodayTransactionCount(today);
    final todayRevenue = await db.getTodayRevenue(today);
    final recentTransactions = await db.readAllTransactions(); 
    // Just taking top 5 in UI or modifying query strictly if list is huge. 
    // readAllTransactions orders by DESC date so it works for "Recent".
    
    return {
      'productCount': productCount,
      'todayTransCount': todayTransCount,
      'todayRevenue': todayRevenue,
      'recentTransactions': recentTransactions.take(5).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dashboardData,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: Text('Tidak ada data'));
          }

          final data = snapshot.data!;
          final productCount = data['productCount'] as int;
          final todayTransCount = data['todayTransCount'] as int;
          final todayRevenue = data['todayRevenue'] as double;
          final recentTransactions = data['recentTransactions'] as List<TransactionModel>;

          return RefreshIndicator(
            onRefresh: () async => _refreshData(),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryCard('Total Pendapatan Hari Ini', formatCurrency(todayRevenue), Colors.green),
                  Row(
                    children: [
                      Expanded(child: _buildSummaryCard('Transaksi Hari Ini', '$todayTransCount', Colors.blue)),
                      Expanded(child: _buildSummaryCard('Total Produk', '$productCount', Colors.orange)),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('Transaksi Terbaru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (recentTransactions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Center(child: Text('Belum ada transaksi')),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: recentTransactions.length,
                      itemBuilder: (context, index) {
                        final trans = recentTransactions[index];
                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.receipt_long),
                            title: Text('ID: ${trans.id}'),
                            subtitle: Text(trans.tanggal),
                            trailing: Text(formatCurrency(trans.totalHarga),
                                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCard(String title, String value, Color color) {
    return Card(
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: color, width: 4)),
          borderRadius: BorderRadius.circular(4), // Match Default Card?
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
