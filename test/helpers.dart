import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:steppe_trails/models/tour.dart';
import 'package:steppe_trails/services/tour_service.dart';
import 'package:steppe_trails/services/weather_service.dart';

Map<String, dynamic> tourJson(
  int id, {
  String category = 'lakes',
  num price = 10000,
  double rating = 4.5,
  int reviews = 100,
  int days = 1,
  String? title,
}) => {
  'id': id,
  'title': title ?? 'Tour $id',
  'region': 'Almaty Region',
  'category': category,
  'days': days,
  'price': price,
  'rating': rating,
  'reviews': reviews,
  'difficulty': 'Easy',
  'lat': 43.0,
  'lon': 77.0,
  'weekdays': [6, 7],
  'groupSize': 12,
  'description': 'Description $id',
  'highlights': ['A', 'B'],
  'includes': ['Guide'],
};

Tour tour(int id, {String category = 'lakes', num price = 10000}) =>
    Tour.fromJson(tourJson(id, category: category, price: price));

/// A fake server: [body] for the catalog, a fixed answer for the weather.
http.Client fakeClient({
  Object? body,
  int status = 200,
  bool offline = false,
  List<Uri>? requests,
}) {
  return MockClient((request) async {
    requests?.add(request.url);
    if (offline) throw http.ClientException('Failed host lookup');
    if (request.url.host == 'api.open-meteo.com') {
      return http.Response(
        jsonEncode({
          'current': {
            'temperature_2m': 12.4,
            'weather_code': 1,
            'wind_speed_10m': 9,
          },
          'daily': {
            'time': ['2027-01-01', '2027-01-02', '2027-01-03'],
            'weather_code': [1, 3, 61],
            'temperature_2m_max': [14, 11, 9],
            'temperature_2m_min': [2, 1, -1],
          },
        }),
        200,
      );
    }
    return http.Response.bytes(
      utf8.encode(
        jsonEncode(body ?? [for (var i = 1; i <= 4; i++) tourJson(i)]),
      ),
      status,
      headers: {'content-type': 'application/json'},
    );
  });
}

TourService fakeTourService(http.Client client) =>
    TourService(client: client, baseUrl: 'https://example.test/tours.json');

WeatherService fakeWeatherService(http.Client client) =>
    WeatherService(client: client);
