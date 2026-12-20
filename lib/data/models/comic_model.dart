import 'package:equatable/equatable.dart';

class ComicModel extends Equatable {
  final int id;
  final String name;
  final String description;
  final String imageUrl;
  final String detailUrl;
  final List<Map<String, String>> chapters;

  const ComicModel({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.detailUrl,
    required this.chapters,
  });

  factory ComicModel.fromJson(Map<String, dynamic> json) {
    final rawChapters = json['chapters'];
    final parsedChapters = <Map<String, String>>[];
    if (rawChapters is List) {
      for (final item in rawChapters) {
        if (item is Map) {
          parsedChapters.add({
            'title': (item['title'] ?? '').toString(),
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
      chapters: parsedChapters,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'imageUrl': imageUrl,
        'detail_url': detailUrl,
        'chapters': chapters,
      };

  String get latestChapterTitle => chapters.isNotEmpty ? (chapters.first['title'] ?? '') : '';

  @override
  List<Object?> get props => [id, name, description, imageUrl, detailUrl, chapters];
}
