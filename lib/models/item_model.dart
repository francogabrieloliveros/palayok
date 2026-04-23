class ItemModel {
  final String id;
  final String ownerId;
  final String productName;
  final String description;
  final String imageUrl;
  final DateTime expirationDate;
  final DateTime postedAt;
  final String status;
  final String? claimerId;
  final List<String> tags;

  ItemModel({
    required this.id,
    required this.ownerId,
    required this.productName,
    required this.description,
    required this.imageUrl,
    required this.expirationDate,
    required this.postedAt,
    this.status = 'available',
    this.claimerId,
    this.tags = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'productName': productName,
      'description': description,
      'imageUrl': imageUrl,
      'expirationDate': expirationDate.toIso8601String(),
      'postedAt': postedAt.toIso8601String(),
      'status': status,
      'claimerId': claimerId,
      'tags': tags,
    };
  }

  factory ItemModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ItemModel(
      id: documentId,
      ownerId: map['ownerId'] ?? '',
      productName: map['productName'] ?? '',
      description: map['description'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      expirationDate: DateTime.parse(map['expirationDate']),
      postedAt: DateTime.parse(map['postedAt']),
      status: map['status'] ?? 'available',
      claimerId: map['claimerId'],
      tags: List<String>.from(map['tags'] ?? []),
    );
  }
}
