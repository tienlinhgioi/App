import 'package:equatable/equatable.dart';
import 'genre_model.dart';

class ChapterSummaryModel extends Equatable {
  final int id;
  final String title;
  final String time;
  final String url;

  const ChapterSummaryModel({
    required this.id,
    required this.title,
    required this.time,
    required this.url,
  });

  factory ChapterSummaryModel.fromJson(Map<String, dynamic> json) {
    return ChapterSummaryModel(
      id: (json['id'] is num) ? (json['id'] as num).toInt() : int.tryParse('${json['id']}') ?? 0,
      title: (json['title'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
      url: (json['url'] ?? '').toString(),
    );
  }

  /// FIX bug ban goc: toJson dung cung key voi fromJson de round-trip cache khong mat du lieu.
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'time': time,
        'url': url,
      };

  @override
  List<Object?> get props => [id, title, time, url];
}

class DetailComicModel extends Equatable {
  final String name;
  final String imageUrl;
  final List<GenreModel> genres;
  final String description;
  final List<ChapterSummaryModel> chapters;

  const DetailComicModel({
    required this.name,
    required this.imageUrl,
    required this.genres,
    required this.description,
    required this.chapters,
  });

  factory DetailComicModel.fromJson(Map<String, dynamic> json) {
    final rawGenres = json['genres'];
    final rawChapters = json['chapters'];

    return DetailComicModel(
      name: (json['name'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      genres: rawGenres is List
          ? rawGenres.whereType<Map<String, dynamic>>().map(GenreModel.fromJson).toList()
          : const [],
      description: (json['description'] ?? 'Mô tả đang được cập nhật').toString(),
      chapters: rawChapters is List
          ? rawChapters.whereType<Map<String, dynamic>>().map(ChapterSummaryModel.fromJson).toList()
          : const [],
    );
  }

  /// FIX bug ban goc: dong bo key voi fromJson (ban goc ghi title/thumbnail/genre/desc).
  Map<String, dynamic> toJson() => {
        'name': name,
        'imageUrl': imageUrl,
        'genres': genres.map((g) => g.toJson()).toList(),
        'description': description,
        'chapters': chapters.map((c) => c.toJson()).toList(),
      };

  @override
  List<Object?> get props => [name, imageUrl, genres, description, chapters];
}
