class ItemModel {
  final String id;
  final String ownerId; // Your: UserId
  final String productName; // Your: ProductName
  final String description; // Added parameter
  final String imageUrl; // Your: URL (Cloudinary)
  final DateTime expirationDate; // Your: ExpirationDate
  final DateTime postedAt; // Added to chronologically sort the feed
  final String status; // Alternative to your "Reserved: Boolean"
  final String? claimerId; // Added to know "who" claimed it
  final List<String> tags; // Your: Tags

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
