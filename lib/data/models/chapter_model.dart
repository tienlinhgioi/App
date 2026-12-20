import 'package:equatable/equatable.dart';

class ChapterContentModel extends Equatable {
  final int comicId;
  final String comicName;
  final String name;
  final String nextId;
  final String prevId;
  final String nextName;
  final String prevName;
  final List<String> imageUrls;

  const ChapterContentModel({
    required this.comicId,
    required this.comicName,
    required this.name,
    required this.nextId,
    required this.prevId,
    required this.nextName,
    required this.prevName,
    required this.imageUrls,
  });

  bool get hasNext => nextId.isNotEmpty && nextId != '-1';
  bool get hasPrev => prevId.isNotEmpty && prevId != '-1';

  factory ChapterContentModel.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'];
    final images = <String>[];
    if (rawImages is List) {
      for (final item in rawImages) {
        if (item is Map && item['imageUrl'] != null) {
          final url = item['imageUrl'].toString().trim();
          if (url.isNotEmpty) images.add(url);
        } else if (item is String && item.trim().isNotEmpty) {
          images.add(item.trim());
        }
      }
    }

    final next = json['next'] is Map ? json['next'] as Map : null;
    final prev = json['prev'] is Map ? json['prev'] as Map : null;

    final nextId = next?['id'] != null ? next!['id'].toString() : '-1';
    final prevId = prev?['id'] != null ? prev!['id'].toString() : '-1';
    final nextName = next?['name'] != null ? 'Chapter ${next!['name']}' : '';
    final prevName = prev?['name'] != null ? 'Chapter ${prev!['name']}' : '';
    final chapterNumber = json['number'] != null ? 'Chapter ${json['number']}' : (json['name'] ?? '').toString();

    return ChapterContentModel(
      comicId: (json['comicId'] is num)
          ? (json['comicId'] as num).toInt()
          : int.tryParse('${json['comicId']}') ?? 0,
      comicName: (json['comicName'] ?? '').toString(),
      name: chapterNumber,
      nextId: nextId,
      prevId: prevId,
      nextName: nextName,
      prevName: prevName,
      imageUrls: images,
    );
  }

  Map<String, dynamic> toJson() => {
        'comicId': comicId,
        'comicName': comicName,
        'name': name,
        'next': {'id': nextId, 'name': nextName.replaceFirst('Chapter ', '')},
        'prev': {'id': prevId, 'name': prevName.replaceFirst('Chapter ', '')},
        'images': imageUrls.map((u) => {'imageUrl': u}).toList(),
      };

  @override
  List<Object?> get props => [comicId, comicName, name, nextId, prevId, nextName, prevName, imageUrls];
}
