class TransactionModel {
  final int? id;
  final String tanggal;
  final double totalHarga;
  final List<TransactionDetail>? details;

  TransactionModel({
    this.id,
    required this.tanggal,
    required this.totalHarga,
    this.details,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tanggal': tanggal,
      'total_harga': totalHarga,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'],
      tanggal: map['tanggal'],
      totalHarga: map['total_harga'],
    );
  }
}

class TransactionDetail {
  final int? id;
  final int? transaksiId;
  final int produkId;
  final int qty;
  final double subtotal;
  
  // Optional: For display purposes
  final String? productName;
  final double? productPrice;

  TransactionDetail({
    this.id,
    this.transaksiId,
    required this.produkId,
    required this.qty,
    required this.subtotal,
    this.productName,
    this.productPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaksi_id': transaksiId,
      'produk_id': produkId,
      'qty': qty,
      'subtotal': subtotal,
    };
  }

  factory TransactionDetail.fromMap(Map<String, dynamic> map) {
    return TransactionDetail(
      id: map['id'],
      transaksiId: map['transaksi_id'],
      produkId: map['produk_id'],
      qty: map['qty'],
      subtotal: map['subtotal'],
      productName: map['product_name'], // If joined query
    );
  }
}
