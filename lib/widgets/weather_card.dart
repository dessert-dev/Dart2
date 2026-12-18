import 'package:material_ui/material_ui.dart';

import '../models/weather.dart';
import '../services/weather_service.dart';
import '../utils/format.dart';

/// Weather at the meeting point, loaded from the second endpoint
/// (Open-Meteo). It has its own small loading / error states: a failed
/// weather call must not break the tour screen.
class WeatherCard extends StatefulWidget {
  final double lat;
  final double lon;
  final WeatherService service;

  const WeatherCard({
    super.key,
    required this.lat,
    required this.lon,
    required this.service,
  });

  @override
  State<WeatherCard> createState() => _WeatherCardState();
}

class _WeatherCardState extends State<WeatherCard> {
  late Future<Weather> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.service.fetch(widget.lat, widget.lon);
  }

  void _retry() =>
      setState(() => _future = widget.service.fetch(widget.lat, widget.lon));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: FutureBuilder<Weather>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 64,
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              );
            }
            if (snapshot.hasError) {
              return Row(
                children: [
                  Icon(Icons.cloud_off_rounded, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${snapshot.error}')),
                  TextButton(onPressed: _retry, child: const Text('Retry')),
                ],
              );
            }
            final w = snapshot.data!;
            final now = describeWeather(w.code);
            return Row(
              children: [
                Icon(now.icon, size: 40, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${w.temperature.round()}°C',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${now.label}\nwind ${w.windSpeed.round()} km/h',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                for (final d in w.days.skip(1).take(2))
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Column(
                      children: [
                        Text(
                          formatDay(d.date).split(',').first,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Icon(describeWeather(d.code).icon, size: 20),
                        Text(
                          '${d.max.round()}° / ${d.min.round()}°',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
