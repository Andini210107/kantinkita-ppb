class Stall {
  final String id;
  String name;
  String description;
  String location;
  String imageUrl;
  String qrisUrl;
  bool isOpen;
  final String ownerId;
  double rating;
  int reviewCount;
  String prepTime;
  String whatsapp;
  String openHours;
  String _statusTag;

  Stall({
    required this.id,
    required this.name,
    this.description = '',
    this.location = '',
    this.imageUrl = '',
    this.qrisUrl = '',
    this.isOpen = true,
    this.ownerId = '',
    this.rating = 0,
    this.reviewCount = 0,
    this.prepTime = '15-20 mnt',
    this.whatsapp = '',
    this.openHours = '07.00 - 17.00 WIB',
    String statusTag = '',
  }) : _statusTag = statusTag;

  String get statusTag {
    return _statusTag.isNotEmpty
        ? _statusTag
        : (isOpen ? 'Buka' : 'Tutup');
  }

  set statusTag(String value) {
    _statusTag = value;
  }

  factory Stall.fromMap(Map<String, dynamic> map) {
    return Stall(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      location: (map['location'] ?? '').toString(),
      imageUrl: (map['image_url'] ?? map['imageUrl'] ?? '').toString(),
      qrisUrl: (map['qris_url'] ?? map['qrisUrl'] ?? '').toString(),
      isOpen: map['is_open'] as bool? ??
          map['isOpen'] as bool? ??
          true,
      ownerId: (map['owner_id'] ?? map['ownerId'] ?? '').toString(),
      rating: (map['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (map['review_count'] as num?)?.toInt() ??
          (map['reviewCount'] as num?)?.toInt() ??
          0,
      prepTime:
          (map['prep_time'] ?? map['prepTime'] ?? '15-20 mnt').toString(),
      whatsapp: (map['whatsapp'] ?? '').toString(),
      openHours:
          (map['open_hours'] ?? map['openHours'] ?? '07.00 - 17.00 WIB')
              .toString(),
      statusTag:
          (map['status_tag'] ?? map['statusTag'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'location': location,
      'image_url': imageUrl,
      'qris_url': qrisUrl,
      'is_open': isOpen,
      'owner_id': ownerId,
      'rating': rating,
      'review_count': reviewCount,
      'prep_time': prepTime,
      'whatsapp': whatsapp,
      'open_hours': openHours,
      'status_tag': statusTag,
    };
  }
}