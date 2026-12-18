import 'package:material_ui/material_ui.dart';

/// Weather at the tour's meeting point (Open-Meteo, second endpoint).
class Weather {
  final double temperature;
  final double windSpeed;
  final int code;
  final List<DayForecast> days;

  const Weather({
    required this.temperature,
    required this.windSpeed,
    required this.code,
    required this.days,
  });

  factory Weather.fromJson(Map<String, dynamic> json) {
    final current = (json['current'] as Map?)?.cast<String, dynamic>() ?? {};
    final daily = (json['daily'] as Map?)?.cast<String, dynamic>() ?? {};
    List<dynamic> list(String key) => daily[key] as List? ?? const [];
    final dates = list('time');
    final max = list('temperature_2m_max');
    final min = list('temperature_2m_min');
    final codes = list('weather_code');
    double num0(Object? v) => v is num ? v.toDouble() : 0;

    return Weather(
      temperature: num0(current['temperature_2m']),
      windSpeed: num0(current['wind_speed_10m']),
      code: (current['weather_code'] as num?)?.toInt() ?? 0,
      days: [
        for (var i = 0; i < dates.length; i++)
          DayForecast(
            date: DateTime.tryParse('${dates[i]}') ?? DateTime.now(),
            max: i < max.length ? num0(max[i]) : 0,
            min: i < min.length ? num0(min[i]) : 0,
            code: i < codes.length ? (codes[i] as num?)?.toInt() ?? 0 : 0,
          ),
      ],
    );
  }
}

class DayForecast {
  final DateTime date;
  final double max;
  final double min;
  final int code;

  const DayForecast({
    required this.date,
    required this.max,
    required this.min,
    required this.code,
  });
}

/// WMO weather codes used by Open-Meteo, grouped into a few labels.
({String label, IconData icon}) describeWeather(int code) {
  if (code == 0) return (label: 'Clear', icon: Icons.wb_sunny_rounded);
  if (code <= 3) return (label: 'Partly cloudy', icon: Icons.wb_cloudy_rounded);
  if (code <= 48) return (label: 'Fog', icon: Icons.foggy);
  if (code <= 67) return (label: 'Rain', icon: Icons.water_drop_rounded);
  if (code <= 77) return (label: 'Snow', icon: Icons.ac_unit_rounded);
  if (code <= 82) return (label: 'Showers', icon: Icons.grain_rounded);
  if (code <= 86) return (label: 'Snow showers', icon: Icons.ac_unit_rounded);
  return (label: 'Thunderstorm', icon: Icons.thunderstorm_rounded);
}
