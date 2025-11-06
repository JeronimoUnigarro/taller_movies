class TrailerItem {
  final String title;
  final String thumbUrl;
  final String videoUrl;
  const TrailerItem({required this.title, required this.thumbUrl, required this.videoUrl});
}

const List<TrailerItem> kTrailerItems = [
  TrailerItem(
    title: 'Dune: Part Two',
    thumbUrl: 'https://img.youtube.com/vi/_1M-0H6zHfM/hqdefault.jpg',
    videoUrl: 'https://www.youtube.com/watch?v=_1M-0H6zHfM',
  ),
  TrailerItem(
    title: 'Oppenheimer',
    thumbUrl: 'https://img.youtube.com/vi/bK6ldnjE1CI/hqdefault.jpg',
    videoUrl: 'https://www.youtube.com/watch?v=bK6ldnjE1CI',
  ),
  TrailerItem(
    title: 'Barbie',
    thumbUrl: 'https://img.youtube.com/vi/GRyt3Oh5ykI/hqdefault.jpg',
    videoUrl: 'https://www.youtube.com/watch?v=GRyt3Oh5ykI',
  ),
];