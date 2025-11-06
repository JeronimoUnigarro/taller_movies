import '../models/person.dart';

class Show {
  final String id; // imdbID
  final String title;
  final String? posterUrl; // img.omdbapi.com
  final double? imdbRating; // 0..10
  final int? runtime; // minutes
  final String? year;
  final String? type; // movie/series
  final List<String> genres;
  final String? plot;
  final String? director;
  final DateTime? released;
  final List<Person> cast;

  Show({
    required this.id,
    required this.title,
    required this.posterUrl,
    required this.imdbRating,
    required this.runtime,
    required this.year,
    required this.type,
    required this.genres,
    required this.plot,
    required this.director,
    required this.released,
    required this.cast,
  });

  int get starsRating => ((imdbRating ?? 6) / 2).round().clamp(0, 5);
}