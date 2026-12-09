import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/settings.dart';
import '../models/weather.dart';
import 'foreground.dart';

class WeatherOverlay extends StatefulWidget {
  const WeatherOverlay({super.key, required this.weather, required this.settings});
  final WeatherData? weather;
  final Settings settings;
  @override
  State<WeatherOverlay> createState() => _WeatherOverlayState();
}

class _WeatherOverlayState extends State<WeatherOverlay>
    with WidgetsBindingObserver, ForegroundAware<WeatherOverlay> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _scheduleTick();
  }

  void _scheduleTick() {
    _timer?.cancel();
    _timer = null;
    if (!foreground) return;
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day, now.hour, now.minute)
        .add(const Duration(minutes: 1));
    _timer = Timer(next.difference(now) + const Duration(milliseconds: 50), () {
      if (!mounted) return;
      setState(() {});
      _scheduleTick();
    });
  }

  @override
  void onForegroundChanged(bool foreground) => _scheduleTick();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _time {
    final fmt = widget.settings.hourFormat == ClockFormat.h12
        ? DateFormat.jm()
        : DateFormat.Hm();
    return fmt.format(DateTime.now());
  }

  String _formatTemp(double celsius) {
    final val = widget.settings.unit == TemperatureUnit.fahrenheit
        ? (celsius * 9 / 5) + 32
        : celsius;
    return '${val.round()}°';
  }

  Widget _buildForecastSlot(String label, String iconFile, String tempText, List<Shadow> shadows) {
    return Padding(
      padding: const EdgeInsets.only(left: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 15,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.8,
              shadows: shadows,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Image.asset(
                'assets/weather_icons/$iconFile',
                width: 34,
                height: 34,
                errorBuilder: (_, __, ___) => const Icon(Icons.wb_sunny, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 8),
              Text(
                tempText,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w400,
                  height: 1.0,
                  shadows: shadows,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.weather;
    const shadows = [
      Shadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 2)),
    ];

    final List<Widget> slots = [];
    if (w != null) {
      final isNight = w.dayPart == DayPart.night;
      slots.add(_buildForecastSlot(
        'NOW',
        wmoToGoogleIcon(w.weatherCode, isNight: isNight),
        _formatTemp(w.temperatureC),
        shadows,
      ));

      for (int i = 1; i < w.daily.length && i <= 2; i++) {
        final d = w.daily[i];
        final dayLabel = DateFormat('EEE').format(d.date).toUpperCase();
        slots.add(_buildForecastSlot(
          dayLabel,
          wmoToGoogleIcon(d.weatherCode, isNight: false),
          _formatTemp(d.tempMaxC),
          shadows,
        ));
      }
    }

    return Positioned(
      left: 36,
      bottom: 32,
      child: IgnorePointer(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _time,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 72,
                fontWeight: FontWeight.w300,
                height: 0.95,
                letterSpacing: -1.5,
                shadows: shadows,
              ),
            ),
            const SizedBox(width: 12),
            ...slots,
          ],
        ),
      ),
    );
  }
}
