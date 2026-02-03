class Product {
  final int? id;
  final String namaProduk;
  final String kategori;
  final double harga;
  final int stok;

  Product({
    this.id,
    required this.namaProduk,
    required this.kategori,
    required this.harga,
    required this.stok,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama_produk': namaProduk,
      'kategori': kategori,
      'harga': harga,
      'stok': stok,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      namaProduk: map['nama_produk'],
      kategori: map['kategori'],
      harga: map['harga'],
      stok: map['stok'],
    );
  }
}
