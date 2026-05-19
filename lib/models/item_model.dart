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
  final String locationAddress; // new
  final double latitude; // new
  final double longitude; // new
  final DateTime? meetupTime;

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
    required this.locationAddress, // new
    required this.latitude, // new
    required this.longitude, // new
    this.meetupTime,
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
      'locationAddress': locationAddress, // new
      'latitude': latitude, // new
      'longitude': longitude, // new
      'meetupTime': meetupTime?.toIso8601String(),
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
      locationAddress: map['locationAddress'] ?? '', // new
      latitude: (map['latitude'] ?? 0.0).toDouble(), // new
      longitude: (map['longitude'] ?? 0.0).toDouble(), // new
      meetupTime: map['meetupTime'] != null
          ? DateTime.parse(map['meetupTime'])
          : null,
    );
  }
}
