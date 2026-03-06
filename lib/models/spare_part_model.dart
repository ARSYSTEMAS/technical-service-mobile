class SparePart {
  final int id;
  final String itemCode;
  final String itemName;
  final int stock;

  SparePart({
    required this.id,
    required this.itemCode,
    required this.itemName,
    required this.stock,
  });

  factory SparePart.fromJson(Map<String, dynamic> json) {
    return SparePart(
      id: json['id'],
      itemCode: json['item_code'],
      itemName: json['item_name'],
      stock: json['stock'],
    );
  }
}