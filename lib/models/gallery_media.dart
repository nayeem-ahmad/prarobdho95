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
  final String uploadedByStudentId;
  final String uploadedByDepartment;
  final DateTime uploadedAt;
  final int likes;
  final List<String> likedBy;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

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
    this.uploadedByStudentId = '',
    this.uploadedByDepartment = '',
    required this.uploadedAt,
    this.likes = 0,
    this.likedBy = const [],
  });

  String get contributorLabel {
    final parts = <String>[
      uploadedByName.trim(),
      uploadedByStudentId.trim(),
      uploadedByDepartment.trim(),
    ].where((part) => part.isNotEmpty);
    return parts.join(' · ');
  }

  String get uploadedAtLabel {
    if (uploadedAt.millisecondsSinceEpoch == 0) return '';
    final hour24 = uploadedAt.hour;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = uploadedAt.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    return '${uploadedAt.day} ${_months[uploadedAt.month - 1]} ${uploadedAt.year}, $hour12:$minute $period';
  }

  GalleryMedia withContributorProfile(Map<String, dynamic>? profile) {
    if (profile == null) return this;
    String read(String key) => (profile[key] as String?)?.trim() ?? '';
    final studentId = uploadedByStudentId.trim().isNotEmpty
        ? uploadedByStudentId
        : read('studentId');
    final department = uploadedByDepartment.trim().isNotEmpty
        ? uploadedByDepartment
        : (read('department').isNotEmpty
            ? read('department')
            : read('graduationSubject'));
    final name = uploadedByName.trim().isNotEmpty
        ? uploadedByName
        : read('displayName');
    if (studentId == uploadedByStudentId &&
        department == uploadedByDepartment &&
        name == uploadedByName) {
      return this;
    }
    return copyWith(
      uploadedByName: name,
      uploadedByStudentId: studentId,
      uploadedByDepartment: department,
    );
  }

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
      uploadedByStudentId: (map['uploadedByStudentId'] as String?) ?? '',
      uploadedByDepartment: (map['uploadedByDepartment'] as String?) ?? '',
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
      'uploadedByStudentId': uploadedByStudentId,
      'uploadedByDepartment': uploadedByDepartment,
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
    String? uploadedByStudentId,
    String? uploadedByDepartment,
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
      uploadedByStudentId: uploadedByStudentId ?? this.uploadedByStudentId,
      uploadedByDepartment:
          uploadedByDepartment ?? this.uploadedByDepartment,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      likes: likes ?? this.likes,
      likedBy: likedBy ?? this.likedBy,
    );
  }

  bool isLikedBy(String uid) {
    return likedBy.contains(uid);
  }

  bool canDelete({required String uid, required bool isAdmin}) {
    if (isAdmin) return true;
    return uid.isNotEmpty && uid == uploadedByUid;
  }
}
