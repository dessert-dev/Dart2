import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/tour.dart';
import 'api_exception.dart';

/// Loads the tour catalog over HTTP (LW10).
///
/// The catalog is `api/tours.json` of this repository, served by GitHub.
/// Another server can be used with
/// `--dart-define=TOURS_URL=https://.../tours.json`.
class TourService {
  static const defaultUrl = String.fromEnvironment(
    'TOURS_URL',
    defaultValue:
        'https://raw.githubusercontent.com/dessert-dev/Dart2/main/api/tours.json',
  );

  final http.Client _client;
  final String baseUrl;
  final Duration timeout;

  TourService({
    http.Client? client,
    this.baseUrl = defaultUrl,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client ?? http.Client();

  /// Builds `.../tours.json?category=lakes`. A real backend filters by the
  /// query parameter; a static file host ignores it, so the result is also
  /// filtered here. Either way the screen gets only the asked category.
  Uri buildUri({TourCategory? category}) {
    final uri = Uri.parse(baseUrl);
    if (category == null) return uri;
    return uri.replace(
      queryParameters: {...uri.queryParameters, 'category': category.key},
    );
  }

  Future<List<Tour>> fetchTours({TourCategory? category}) async {
    final http.Response response;
    try {
      response = await _client
          .get(
            buildUri(category: category),
            headers: const {'Accept': 'application/json'},
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const ApiException('The server is taking too long. Try again.');
    } on http.ClientException {
      // No internet, DNS failure, connection refused (SocketException is
      // wrapped in ClientException by package:http).
      throw const ApiException('No internet connection. Check it and retry.');
    } on Exception {
      throw const ApiException('Could not reach the server. Try again.');
    }

    if (response.statusCode != 200) {
      throw ApiException('Server error (${response.statusCode}). Try again.');
    }

    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final list = data is List
          ? data
          : (data is Map ? data['tours'] as List? : null) ?? const [];
      final tours = list
          .whereType<Map>()
          .map((m) => Tour.fromJson(m.cast<String, dynamic>()))
          .where((t) => t.id > 0)
          .toList();
      return category == null
          ? tours
          : tours.where((t) => t.category == category).toList();
    } on FormatException {
      throw const ApiException('The server sent data the app cannot read.');
    }
  }
}
