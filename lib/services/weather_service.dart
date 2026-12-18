import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather.dart';
import 'api_exception.dart';

/// Current weather and a 3-day forecast from Open-Meteo (free, no API key).
/// Everything is sent as query parameters:
/// `/v1/forecast?latitude=43.05&longitude=76.98&current=...`.
class WeatherService {
  final http.Client _client;

  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  Uri buildUri(double lat, double lon) =>
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': lat.toStringAsFixed(3),
        'longitude': lon.toStringAsFixed(3),
        'current': 'temperature_2m,weather_code,wind_speed_10m',
        'daily': 'weather_code,temperature_2m_max,temperature_2m_min',
        'forecast_days': '3',
        'timezone': 'auto',
      });

  Future<Weather> fetch(double lat, double lon) async {
    try {
      final response = await _client
          .get(buildUri(lat, lon))
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) {
        throw ApiException('Weather server error (${response.statusCode})');
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return Weather.fromJson(json);
    } on TimeoutException {
      throw const ApiException('Weather is not available right now');
    } on http.ClientException {
      throw const ApiException('No internet: weather is not available');
    } on FormatException {
      throw const ApiException('Weather data could not be read');
    }
  }
}
