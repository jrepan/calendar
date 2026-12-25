class Subscription {
  const Subscription({
    required this.id,
    required this.name,
    required this.url,
    required this.color,
  });

  factory Subscription.fromJson(Map<String, dynamic> json) => Subscription(
        id: json['id'] as String,
        name: json['name'] as String,
        url: json['url'] as String,
        color: json['color'] as int,
      );

  final String id;
  final String name;

  // May be a secret address, so it is only kept in encrypted storage.
  final String url;
  final int color;

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'url': url, 'color': color};
}

Uri? parseCalendarLinkOrNull(String url) {
  final uri = Uri.tryParse(
      url.trim().replaceFirst(RegExp('^webcal://', caseSensitive: false),
          'https://'));
  if (uri == null || uri.host.isEmpty) return null;
  return uri.scheme == 'https' || uri.scheme == 'http' ? uri : null;
}
