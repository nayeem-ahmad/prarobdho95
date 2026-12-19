import 'package:cloud_firestore/cloud_firestore.dart';

enum MediaType { image, video }

class GalleryMedia {
  final String id;
  final String galleryId;
  final MediaType type;
  final String url;
  final String? thumbnailUrl;
  final String caption;
  final String overallComment;
  final String uploadedByUid;
  final String uploadedByName;
  final DateTime uploadedAt;
  final int likes;
  final List<String> likedBy;

  GalleryMedia({
    required this.id,
    required this.galleryId,
    required this.type,
    required this.url,
    this.thumbnailUrl,
    this.caption = '',
    this.overallComment = '',
    required this.uploadedByUid,
    required this.uploadedByName,
    required this.uploadedAt,
    this.likes = 0,
    this.likedBy = const [],
  });

  static DateTime _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  factory GalleryMedia.fromMap(String id, Map<String, dynamic>? data) {
    final map = data ?? {};
    return GalleryMedia(
      id: id,
      galleryId: map['galleryId'] ?? '',
      type: map['type'] == 'video' ? MediaType.video : MediaType.image,
      url: map['url'] ?? '',
      thumbnailUrl: map['thumbnailUrl'],
      caption: map['caption'] ?? '',
      overallComment: map['overallComment'] ?? '',
      uploadedByUid: map['uploadedByUid'] ?? '',
      uploadedByName: map['uploadedByName'] ?? '',
      uploadedAt: _readDate(map['uploadedAt']),
      likes: map['likes'] ?? 0,
      likedBy: List<String>.from(map['likedBy'] ?? []),
    );
  }

  factory GalleryMedia.fromFirestore(DocumentSnapshot doc) {
    return GalleryMedia.fromMap(doc.id, doc.data() as Map<String, dynamic>?);
  }

  Map<String, dynamic> toFirestore() {
    return {
      'galleryId': galleryId,
      'type': type == MediaType.video ? 'video' : 'image',
      'url': url,
      'thumbnailUrl': thumbnailUrl,
      'caption': caption,
      'overallComment': overallComment,
      'uploadedByUid': uploadedByUid,
      'uploadedByName': uploadedByName,
      'uploadedAt': Timestamp.fromDate(uploadedAt),
      'likes': likes,
      'likedBy': likedBy,
    };
  }

  GalleryMedia copyWith({
    String? id,
    String? galleryId,
    MediaType? type,
    String? url,
    String? thumbnailUrl,
    String? caption,
    String? overallComment,
    String? uploadedByUid,
    String? uploadedByName,
    DateTime? uploadedAt,
    int? likes,
    List<String>? likedBy,
  }) {
    return GalleryMedia(
      id: id ?? this.id,
      galleryId: galleryId ?? this.galleryId,
      type: type ?? this.type,
      url: url ?? this.url,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      caption: caption ?? this.caption,
      overallComment: overallComment ?? this.overallComment,
      uploadedByUid: uploadedByUid ?? this.uploadedByUid,
      uploadedByName: uploadedByName ?? this.uploadedByName,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      likes: likes ?? this.likes,
      likedBy: likedBy ?? this.likedBy,
    );
  }

  bool isLikedBy(String uid) {
    return likedBy.contains(uid);
  }
}
