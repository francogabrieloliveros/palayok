class UserModel {
  final String uid;
  final String username;
  final String email;
  final bool isVerified;
  final List<String> preferences;
  final String? profileImageUrl;
  final int sharedAmount;

  final String? locationAddress;
  final double? latitude;
  final double? longitude;
  final int range;

  final bool notifySuggestions;
  final bool notifyRequests;
  final bool notifyPickup;
  final String? fcmToken;

  UserModel({
    required this.uid,
    required this.username,
    required this.email,
    this.isVerified = false,
    this.preferences = const [],
    this.profileImageUrl,
    this.sharedAmount = 0,
    this.locationAddress,
    this.latitude,
    this.longitude,
    this.range = 10,
    this.notifySuggestions = true,
    this.notifyRequests = true,
    this.notifyPickup = true,
    this.fcmToken,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'username': username,
      'email': email,
      'isVerified': isVerified,
      'preferences': preferences,
      'profileImageUrl': profileImageUrl,
      'sharedAmount': sharedAmount,
      'locationAddress': locationAddress,
      'latitude': latitude,
      'longitude': longitude,
      'range': range,
      'notifySuggestions': notifySuggestions,
      'notifyRequests': notifyRequests,
      'notifyPickup': notifyPickup,
      'fcmToken': fcmToken,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return UserModel(
      uid: documentId,
      username: map['username'] ?? '',
      email: map['email'] ?? '',
      isVerified: map['isVerified'] ?? false,
      preferences: List<String>.from(map['preferences'] ?? []),
      profileImageUrl: map['profileImageUrl'],
      sharedAmount: map['sharedAmount'] ?? 0,
      locationAddress: map['locationAddress'],
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      range: map['range']?.toInt() ?? 10,
      notifySuggestions: map['notifySuggestions'] ?? true,
      notifyRequests: map['notifyRequests'] ?? true,
      notifyPickup: map['notifyPickup'] ?? true,
      fcmToken: map['fcmToken'],
    );
  }
}
