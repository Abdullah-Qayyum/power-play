import 'package:cloud_firestore/cloud_firestore.dart';

enum VerificationStatus {
  pending,
  approved,
  rejected,
  suspended,
}

class Venue {
  final String id;
  final String ownerId;
  final String name;
  final String address;
  final String city;
  final String gameType;
  final double price;
  final List<String> amenities;
  final List<String> timeSlots;
  final String description;
  final bool isActive;
  final bool isVerified;
  final VerificationStatus verificationStatus;
  final List<String> verificationDocuments;
  final DateTime? verificationDate;
  final String? adminNotes;
  final String? imageUrl;
  final double? rating;
  final int totalBookings;
  final String? startTime;
  final String? endTime;
  final DateTime createdAt;
  final DateTime? updatedAt;

  Venue({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.address,
    required this.city,
    required this.gameType,
    required this.price,
    required this.amenities,
    required this.timeSlots,
    required this.description,
    this.isActive = true,
    this.isVerified = false,
    this.verificationStatus = VerificationStatus.pending,
    this.verificationDocuments = const [],
    this.verificationDate,
    this.adminNotes,
    this.imageUrl,
    this.rating,
    this.totalBookings = 0,
    this.startTime,
    this.endTime,
    required this.createdAt,
    this.updatedAt,
  });

  // Create Venue from Firestore document
  factory Venue.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Venue(
      id: doc.id,
      ownerId: data['ownerId'] ?? '',
      name: data['name'] ?? '',
      address: data['address'] ?? '',
      city: data['city'] ?? '',
      gameType: data['gameType'] ?? '',
      price: (data['price'] ?? 0).toDouble(),
      amenities: List<String>.from(data['amenities'] ?? []),
      timeSlots: List<String>.from(data['timeSlots'] ?? []),
      description: data['description'] ?? '',
      isActive: data['isActive'] ?? true,
      isVerified: data['isVerified'] ?? false,
      verificationStatus: VerificationStatus.values.firstWhere(
        (e) => e.name == data['verificationStatus'],
        orElse: () => VerificationStatus.pending,
      ),
      verificationDocuments: List<String>.from(data['verificationDocuments'] ?? []),
      verificationDate: (data['verificationDate'] as Timestamp?)?.toDate(),
      adminNotes: data['adminNotes'],
      imageUrl: data['imageUrl'],
      rating: data['rating']?.toDouble(),
      startTime: data['startTime'],
      endTime: data['endTime'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  // Convert Venue to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'ownerId': ownerId,
      'name': name,
      'address': address,
      'city': city,
      'gameType': gameType,
      'price': price,
      'amenities': amenities,
      'timeSlots': timeSlots,
      'description': description,
      'isActive': isActive,
      'isVerified': isVerified,
      'verificationStatus': verificationStatus.name,
      'verificationDocuments': verificationDocuments,
      'verificationDate': verificationDate != null ? Timestamp.fromDate(verificationDate!) : null,
      'adminNotes': adminNotes,
      'imageUrl': imageUrl,
      'rating': rating,
      'startTime': startTime,
      'endTime': endTime,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  // Create a copy with modified fields
  Venue copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? address,
    String? city,
    String? gameType,
    double? price,
    List<String>? amenities,
    List<String>? timeSlots,
    String? description,
    bool? isActive,
    bool? isVerified,
    VerificationStatus? verificationStatus,
    List<String>? verificationDocuments,
    DateTime? verificationDate,
    String? adminNotes,
    String? imageUrl,
    double? rating,
    int? totalBookings,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Venue(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      address: address ?? this.address,
      city: city ?? this.city,
      gameType: gameType ?? this.gameType,
      price: price ?? this.price,
      amenities: amenities ?? this.amenities,
      timeSlots: timeSlots ?? this.timeSlots,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
      isVerified: isVerified ?? this.isVerified,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verificationDocuments: verificationDocuments ?? this.verificationDocuments,
      verificationDate: verificationDate ?? this.verificationDate,
      adminNotes: adminNotes ?? this.adminNotes,
      imageUrl: imageUrl ?? this.imageUrl,
      rating: rating ?? this.rating,
      totalBookings: totalBookings ?? this.totalBookings,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Venue && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Venue(id: $id, name: $name, gameType: $gameType, price: $price)';
  }
}
