import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/constants/env.dart';
import '../../core/constants/urls.dart';
import '../../core/constants/trailers.dart';
import '../../models/person.dart';
import '../../models/show.dart';

class OmdbApi {
  String? _ensureKeyOrNull() {
    return omdbApiKey.isNotEmpty ? omdbApiKey : null;
  }

  Future<List<Show>> searchWithDetails(String query, {int page = 1}) async {
    final key = _ensureKeyOrNull();
    if (key == null) {
      return _demoShows(query);
    }
    try {
      final url = Uri.parse('$omdbBase?apikey=$key&s=${Uri.encodeQueryComponent(query)}&type=movie&page=$page');
      final res = await http.get(url);
      if (res.statusCode != 200) {
        return _demoShows(query);
      }
      final data = json.decode(res.body) as Map<String, dynamic>;
      if (data['Response'] == 'False') {
        return _demoShows(query);
      }
      final List list = data['Search'] as List;
      final ids = list.map((e) => e['imdbID'] as String).take(12).toList();
      final details = await Future.wait(ids.map((id) => getDetails(id)));
      return details;
    } catch (_) {
      return _demoShows(query);
    }
  }

  Future<Show> getDetails(String imdbId) async {
    final key = _ensureKeyOrNull();
    final url = Uri.parse('$omdbBase?apikey=$key&i=$imdbId&plot=short');
    final res = await http.get(url);
    if (res.statusCode != 200) throw OmdbException('HTTP ${res.statusCode}');
    final j = json.decode(res.body) as Map<String, dynamic>;
    if (j['Response'] == 'False') throw OmdbException(j['Error'] ?? 'Error');
    // Prefer OMDb's Poster field; fallback to img.omdbapi.com for higher resolution.
    final posterField = j['Poster'] as String?;
    final poster = (posterField != null && posterField != 'N/A')
        ? posterField
        : Uri.parse('$omdbPosterBase?apikey=$key&i=$imdbId&h=600').toString();
    final runtimeStr = j['Runtime'] as String?; // "148 min"
    final runtime = runtimeStr != null ? _parseRuntime(runtimeStr) : null;
    final genres = (j['Genre'] as String? ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final released = _parseOmdbDate(j['Released'] as String?);
    final rating = (j['imdbRating'] as String?) != null
        ? double.tryParse(j['imdbRating'] as String)
        : null;
    final actors = (j['Actors'] as String? ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final cast = actors
        .map((name) => Person(
              name,
              'https://ui-avatars.com/api/?name=${Uri.encodeComponent(name)}&background=random',
            ))
        .toList();

    return Show(
      id: imdbId,
      title: j['Title'] as String? ?? 'Untitled',
      posterUrl: poster,
      imdbRating: rating,
      runtime: runtime,
      year: j['Year'] as String?,
      type: j['Type'] as String?,
      genres: genres,
      plot: j['Plot'] as String?,
      director: j['Director'] as String?,
      released: released,
      cast: cast,
    );
  }

  List<Show> _demoShows(String query) {
    // Genera una lista simple de películas usando los trailers como base.
    // No depende de clave ni red; suficiente para mostrar la UI.
    final base = kTrailerItems;
    return base.map((t) {
      return Show(
        id: 'demo-${t.title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '-')}',
        title: t.title,
        posterUrl: null, // usará el fallback de Unsplash en la UI
        imdbRating: 8.0,
        runtime: null,
        year: '2023',
        type: 'Movie',
        genres: const ['Drama', 'Action'],
        plot: 'Preview demo sin conexión a OMDb.',
        director: null,
        released: null,
        cast: const [
          Person('Actor', 'https://ui-avatars.com/api/?name=Actor&background=random'),
          Person('Actriz', 'https://ui-avatars.com/api/?name=Actriz&background=random'),
        ],
      );
    }).toList();
  }

  int? _parseRuntime(String s) {
    final m = RegExp(r'^(\\d+)').firstMatch(s);
    return m != null ? int.tryParse(m.group(1)!) : null;
  }

  DateTime? _parseOmdbDate(String? s) {
    if (s == null || s.isEmpty || s == 'N/A') return null;
    final parts = s.split(' '); // ej: 01 Jan 2000
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = _monthFromAbbr(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    return DateTime(year, month, day);
  }

  int? _monthFromAbbr(String abbr) {
    const m = {
      'Jan': 1,
      'Feb': 2,
      'Mar': 3,
      'Apr': 4,
      'May': 5,
      'Jun': 6,
      'Jul': 7,
      'Aug': 8,
      'Sep': 9,
      'Oct': 10,
      'Nov': 11,
      'Dec': 12,
    };
    return m[abbr];
  }
}

class OmdbException implements Exception {
  final String message;
  OmdbException(this.message);
  @override
  String toString() => 'OmdbException: $message';
}