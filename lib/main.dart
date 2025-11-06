import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
// Imports sólo web para incrustar un iframe de YouTube
import 'dart:ui' as ui;
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'core/constants/strings.dart';
import 'core/constants/trailers.dart';
import 'core/services/omdb_api.dart';
import 'models/show.dart';
import 'models/person.dart';

void main() {
  runApp(const MoviesApp());
}

class MoviesApp extends StatelessWidget {
  const MoviesApp({super.key});

  static const Color pinkBg = Color(0xFFF7D8E3);
  static const Color primaryPink = Color(0xFFFF4C6A);
  static const Color chipBg = Color(0xFFF0F1F5);
  static const Color textDark = Color(0xFF1D1D1F);
  static const Color textLight = Color(0xFF8E8E93);

  @override
  Widget build(BuildContext context) {
    final baseTextTheme = GoogleFonts.poppinsTextTheme();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Movies',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: pinkBg,
        textTheme: baseTextTheme,
        colorScheme: ColorScheme.fromSeed(seedColor: primaryPink),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _api = OmdbApi();
  final _searchCtrl = TextEditingController();
  String _query = 'star';
  List<Show> _shows = [];
  bool _loading = true;
  String? _error;
  late List<DateTime> _days;
  int _selectedDayIndex = 0;
  String? _selectedTrailerId;

  @override
  void initState() {
    super.initState();
    _days = _buildNextDays(7);
    _loadShows();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadShows({String? query}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final q = query ?? _query;
      final shows = await _api.searchWithDetails(q, page: 1);
      setState(() {
        _shows = shows.take(12).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        if (e is OmdbException) {
          _error = e.message == 'API key missing'
              ? AppStrings.errorInvalidKey
              : e.message;
        } else {
          _error = AppStrings.errorLoading;
        }
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final phoneWidth = size.width < 460 ? size.width : 420.0;
    final selectedDayName = _fullDayName(_days[_selectedDayIndex].weekday);
    final filteredShows = _shows.where((s) {
      if (s.released == null) return true;
      return _fullDayName(s.released!.weekday) == selectedDayName;
    }).toList();
    return Scaffold(
      body: Center(
        child: Container(
          width: phoneWidth,
          margin: const EdgeInsets.symmetric(vertical: 24),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 24,
                offset: Offset(0, 12),
              )
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                _SearchBar(controller: _searchCtrl, onSubmit: _onSearchSubmit),
                const SizedBox(height: 24),
                Text(
                  'Explore',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: MoviesApp.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppStrings.appTitle,
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: MoviesApp.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 60,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _days.length,
                    itemBuilder: (context, i) {
                      final d = _days[i];
                      return DateChip(
                        dayLabel: _abbrDay(d.weekday),
                        dayNum: d.day.toString(),
                        selected: i == _selectedDayIndex,
                        onTap: () => setState(() => _selectedDayIndex = i),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                if (_loading)
                  const Center(child: CircularProgressIndicator())
                else if (_error != null)
                  Center(
                    child: Text(
                      _error!,
                      style: GoogleFonts.poppins(color: Colors.red),
                    ),
                  )
                else
                  SizedBox(
                    height: 190,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: filteredShows.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 16),
                      itemBuilder: (context, index) {
                        final s = filteredShows[index];
                        return MovieCard(
                          title: s.title,
                          image: s.posterUrl ??
                              'https://images.unsplash.com/photo-1524985069026-dd778a71c7b4?w=600&q=60',
                          onTap: () => _openShowDetails(context, s),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 22),
                Text(
                  AppStrings.trailersTitle,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: MoviesApp.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: (size.width < 460) ? 110 : 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: kTrailerItems.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final t = kTrailerItems[i];
                      return GestureDetector(
                        onTap: () => _showTrailerInline(t.videoUrl),
                        child: TrailerThumb(image: t.thumbUrl, title: t.title),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                if (_selectedTrailerId != null)
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child:
                        YouTubeInlinePlayer(videoId: _selectedTrailerId!),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openShowDetails(BuildContext context, Show show) async {
    final md = MovieDetails(
      title: show.title,
      rating: show.starsRating,
      year: show.year ?? '----',
      type: show.type ?? 'Movie',
      runtime: show.runtime != null ? '${show.runtime}m' : '---',
      director: show.director ?? 'Unknown',
      plot: show.plot ?? 'No summary',
      genres: show.genres,
      cast: show.cast,
      backdropUrl: show.posterUrl ??
          'https://images.unsplash.com/photo-1524985069026-dd778a71c7b4?w=1200&q=60',
    );

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailsScreen(details: md)),
    );
  }

  void _onSearchSubmit(String value) {
    final q = value.trim();
    if (q.isEmpty) return;
    setState(() => _query = q);
    _loadShows(query: q);
  }

  Future<void> _openTrailer(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _showTrailerInline(String url) {
    final id = _extractYouTubeId(url);
    if (id == null) {
      _openTrailer(url);
      return;
    }
    setState(() {
      _selectedTrailerId = id;
    });
  }

  String? _extractYouTubeId(String url) {
    try {
      final uri = Uri.parse(url);
      if (uri.host.contains('youtu.be')) {
        return uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      }
      if (uri.host.contains('youtube.com')) {
        if (uri.queryParameters['v'] != null) return uri.queryParameters['v'];
        if (uri.pathSegments.length >= 2 && uri.pathSegments.first == 'embed') {
          return uri.pathSegments[1];
        }
      }
    } catch (_) {}
    return null;
  }

}
class YouTubeInlinePlayer extends StatelessWidget {
  final String videoId;
  YouTubeInlinePlayer({super.key, required this.videoId});
  @override
  Widget build(BuildContext context) {
    final viewType = 'youtube-iframe-$videoId';
    try {
      ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
        final iframe = html.IFrameElement()
          ..src = 'https://www.youtube.com/embed/$videoId?enablejsapi=1'
          ..style.border = 'none';
        return iframe;
      });
    } catch (_) {}
    return HtmlElementView(viewType: viewType);
  }
}

List<DateTime> _buildNextDays(int count) {
  final now = DateTime.now();
  return List.generate(count, (i) => DateTime(now.year, now.month, now.day + i));
}

String _abbrDay(int weekday) {
  const abbr = {
    1: 'Mon',
    2: 'Tue',
    3: 'Wed',
    4: 'Thu',
    5: 'Fri',
    6: 'Sat',
    7: 'Sun',
  };
  return abbr[weekday] ?? 'Day';
}

String _fullDayName(int weekday) {
  const full = {
    1: 'Monday',
    2: 'Tuesday',
    3: 'Wednesday',
    4: 'Thursday',
    5: 'Friday',
    6: 'Saturday',
    7: 'Sunday',
  };
  return full[weekday] ?? 'Monday';
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onSubmit;
  const _SearchBar({super.key, required this.controller, required this.onSubmit});
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: MoviesApp.chipBg,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Icon(Icons.search, color: MoviesApp.textLight),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: onSubmit,
              decoration: const InputDecoration(
                hintText: AppStrings.searchHint,
                border: InputBorder.none,
                isDense: true,
              ),
              style: GoogleFonts.poppins(
                color: MoviesApp.textDark,
                fontSize: 14,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.search, color: MoviesApp.textLight),
            onPressed: () => onSubmit(controller.text),
          ),
        ],
      ),
    );
  }
}

class DateChip extends StatelessWidget {
  final String dayLabel;
  final String dayNum;
  final bool selected;
  final VoidCallback? onTap;
  const DateChip({
    super.key,
    required this.dayLabel,
    required this.dayNum,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected ? MoviesApp.primaryPink : MoviesApp.chipBg;
    final fg = selected ? Colors.white : MoviesApp.textDark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(dayLabel,
                style: GoogleFonts.poppins(
                    fontSize: 12, color: fg, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(dayNum,
                style: GoogleFonts.poppins(
                    fontSize: 14, color: fg, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class MovieCard extends StatelessWidget {
  final String title;
  final String image;
  final VoidCallback onTap;
  const MovieCard({
    super.key,
    required this.title,
    required this.image,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.network(
              image,
              width: 140,
              height: 160,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 140,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: MoviesApp.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TrailerThumb extends StatelessWidget {
  final String image;
  final String? title;
  const TrailerThumb({super.key, required this.image, this.title});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 460;
    final double w = isCompact ? 160 : 240;
    final double h = isCompact ? 100 : 150;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          Image.network(
            image,
            width: w,
            height: h,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                width: w,
                height: h,
                color: MoviesApp.chipBg,
                alignment: Alignment.center,
                child: Icon(
                  Icons.play_circle_fill,
                  size: isCompact ? 36 : 48,
                  color: MoviesApp.textLight,
                ),
              );
            },
          ),
          if (title != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                color: Colors.black.withOpacity(0.45),
                child: Text(
                  title!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: isCompact ? 11 : 13,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class DetailsScreen extends StatelessWidget {
  final MovieDetails details;
  const DetailsScreen({super.key, required this.details});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isCompact = size.width < 460;
    final containerWidth = isCompact ? size.width : (size.width * 0.92).clamp(0, 820);
    final backdropHeight = isCompact ? 280.0 : 360.0;
    final infoTop = backdropHeight - (isCompact ? 60.0 : 80.0);
    final contentTop = infoTop + (isCompact ? 160.0 : 180.0);
    return Scaffold(
      body: Center(
        child: Container(
          width: containerWidth.toDouble(),
          margin: const EdgeInsets.symmetric(vertical: 24),
          constraints: BoxConstraints(
            // Hacemos la tarjeta más larga verticalmente para mostrar los detalles.
            minHeight: size.height * (isCompact ? 0.92 : 0.84),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 24,
                offset: Offset(0, 12),
              )
            ],
          ),
          child: Stack(
            children: [
              _Backdrop(imageUrl: details.backdropUrl, height: backdropHeight),
              Positioned(
                top: 12,
                left: 12,
                child: IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.9),
                    shadowColor: const Color(0x14000000),
                    elevation: 2,
                  ),
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: infoTop,
                child: _InfoCard(details: details, isCompact: isCompact),
              ),
              Positioned.fill(
                top: contentTop,
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Plot Summary',
                        style: GoogleFonts.poppins(
                          fontSize: isCompact ? 16 : 18,
                          fontWeight: FontWeight.w700,
                          color: MoviesApp.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        details.plot,
                        style: GoogleFonts.poppins(
                          fontSize: isCompact ? 13 : 15,
                          color: MoviesApp.textLight,
                          height: 1.6,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: details.genres
                            .map((g) => _GenreChip(label: g))
                            .toList(),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Cast',
                        style: GoogleFonts.poppins(
                          fontSize: isCompact ? 16 : 18,
                          fontWeight: FontWeight.w700,
                          color: MoviesApp.textDark,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: isCompact ? 120 : 150,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: details.cast.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final p = details.cast[index];
                            return Column(
                              children: [
                                CircleAvatar(
                                  radius: isCompact ? 32 : 38,
                                  backgroundImage: NetworkImage(p.avatarUrl),
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  width: isCompact ? 84 : 100,
                                  child: Text(
                                    p.name,
                                    maxLines: 2,
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: isCompact ? 12 : 14,
                                      color: MoviesApp.textDark,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Backdrop extends StatelessWidget {
  final String imageUrl;
  final double height;
  const _Backdrop({required this.imageUrl, required this.height});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(32),
        topRight: Radius.circular(32),
      ),
      child: Stack(
        children: [
          Image.network(
            imageUrl,
            height: height,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.0),
                    Colors.black.withOpacity(0.15),
                    Colors.black.withOpacity(0.25),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final MovieDetails details;
  final bool isCompact;
  const _InfoCard({required this.details, required this.isCompact});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  details.title,
                  style: GoogleFonts.poppins(
                    fontSize: isCompact ? 22 : 26,
                    fontWeight: FontWeight.w800,
                    color: MoviesApp.textDark,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD34C),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'IMDb',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w800,
                    color: Colors.black,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _Stars(rating: details.rating),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _InfoTile(title: 'Year', value: details.year),
              _InfoTile(title: 'Type', value: details.type),
              _InfoTile(title: 'Hour', value: details.runtime),
              _InfoTile(title: 'Director', value: details.director),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  final int rating; // 0..5
  const _Stars({required this.rating});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (i) {
        final filled = i < rating;
        return Padding(
          padding: const EdgeInsets.only(right: 4),
          child: Icon(
            filled ? Icons.star : Icons.star_border,
            size: 20,
            color: const Color(0xFFFFC107),
          ),
        );
      }),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String title;
  final String value;
  const _InfoTile({required this.title, required this.value});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 10,
              offset: Offset(0, 6),
            ),
          ],
          border: Border.all(color: MoviesApp.chipBg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: MoviesApp.textLight,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: MoviesApp.textDark,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _GenreChip extends StatelessWidget {
  final String label;
  const _GenreChip({required this.label});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: MoviesApp.chipBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 13,
          color: MoviesApp.textDark,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// Show, Person y OmdbApi extraídos a archivos dedicados en core/services y models.

class MovieDetails {
  final String title;
  final int rating; // 0..5
  final String year;
  final String type;
  final String runtime;
  final String director;
  final String plot;
  final List<String> genres;
  final List<Person> cast;
  final String backdropUrl;
  MovieDetails({
    required this.title,
    required this.rating,
    required this.year,
    required this.type,
    required this.runtime,
    required this.director,
    required this.plot,
    required this.genres,
    required this.cast,
    required this.backdropUrl,
  });
}

// Datos demo eliminados para evitar literales innecesarios.