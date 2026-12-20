import 'package:equatable/equatable.dart';

class ComicModel extends Equatable {
  final int id;
  final String name;
  final String description;
  final String imageUrl;
  final String detailUrl;
  final String viewCount;
  final int followCount;
  final int commentCount;
  final String statusText;
  final List<Map<String, String>> chapters;

  const ComicModel({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.detailUrl,
    required this.chapters,
    this.viewCount = '',
    this.followCount = 0,
    this.commentCount = 0,
    this.statusText = '',
  });

  factory ComicModel.fromJson(Map<String, dynamic> json) {
    final rawChapters = json['chapters'];
    final parsedChapters = <Map<String, String>>[];
    if (rawChapters is List) {
      for (final item in rawChapters) {
        if (item is Map) {
          parsedChapters.add({
            'id': (item['id'] ?? '').toString(),
            'title': (item['title'] ?? '').toString(),
            'time': (item['time'] ?? '').toString(),
          });
        }
      }
    }

    return ComicModel(
      id: (json['id'] is num) ? (json['id'] as num).toInt() : int.tryParse('${json['id']}') ?? 0,
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? 'Mô tả đang được cập nhật').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      detailUrl: (json['detail_url'] ?? '').toString(),
      viewCount: (json['viewCount'] ?? '').toString(),
      followCount: (json['followCount'] is num) ? (json['followCount'] as num).toInt() : 0,
      commentCount: (json['commentCount'] is num) ? (json['commentCount'] as num).toInt() : 0,
      statusText: (json['status_t'] ?? json['status'] ?? '').toString(),
      chapters: parsedChapters,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'imageUrl': imageUrl,
        'detail_url': detailUrl,
        'viewCount': viewCount,
        'followCount': followCount,
        'commentCount': commentCount,
        'status_t': statusText,
        'chapters': chapters,
      };

  String get latestChapterTitle => chapters.isNotEmpty ? (chapters.first['title'] ?? '') : '';

  @override
  List<Object?> get props => [id, name, description, imageUrl, detailUrl, viewCount, followCount, commentCount, statusText, chapters];
}
