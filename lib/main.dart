import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;

class PrayerTimes {
  final String city;
  final String hijriDate;
  final Map<String, String> times;

  PrayerTimes({
    required this.city,
    required this.hijriDate,
    required this.times,
  });

  static const names = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  static const arabic = {
    'Fajr': 'الفجر',
    'Sunrise': 'الشروق',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };
}

class PrayerApiException implements Exception {
  final String message;
  PrayerApiException(this.message);

  @override
  String toString() => message;
}

Future<PrayerTimes> fetchPrayerTimes({
  required String city,
  required String country,
}) async {
  final uri = Uri.https('api.aladhan.com', '/v1/timingsByCity', {
    'city': city,
    'country': country,
    'method': '5',
  });

  final res = await http.get(uri).timeout(const Duration(seconds: 10));

  if (res.statusCode != 200) {
    throw PrayerApiException('السيرفر رد بكود ${res.statusCode}');
  }

  final data = jsonDecode(res.body) as Map<String, dynamic>;
  final body = data['data'] as Map<String, dynamic>;
  final timings = body['timings'] as Map<String, dynamic>;
  final hijri = (body['date'] as Map<String, dynamic>)['hijri']
      as Map<String, dynamic>;

  return PrayerTimes(
    city: city,
    hijriDate: '${hijri['day']} ${hijri['month']['ar']} ${hijri['year']}',
    times: {
      for (final n in PrayerTimes.names)
        n: (timings[n] as String).split(' ').first,
    },
  );
}
void main() => runApp(const PrayerApp());

class PrayerApp extends StatelessWidget {
  const PrayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مواقيت الصلاة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
      ),
      home: const PrayerHomePage(),
    );
  }
}
class PrayerHomePage extends StatefulWidget {
  const PrayerHomePage({super.key});

  @override
  State<PrayerHomePage> createState() => _PrayerHomePageState();
}

class _PrayerHomePageState extends State<PrayerHomePage> {
  final _city = TextEditingController(text: 'Cairo');
  final _country = TextEditingController(text: 'Egypt');
  late Future<PrayerTimes> _future;

  @override
  void initState() {
    super.initState();
    _future = fetchPrayerTimes(city: _city.text, country: _country.text);
  }

  @override
  void dispose() {
    _city.dispose();
    _country.dispose();
    super.dispose();
  }

  void _load() {
    setState(() {
      _future = fetchPrayerTimes(
        city: _city.text.trim(),
        country: _country.text.trim(),
      );
    });
  }
   @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مواقيت الصلاة')),
      body: FutureBuilder<PrayerTimes>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off, size: 48),
                    const SizedBox(height: 12),
                    Text('مش قادر أجيب المواقيت: ${snap.error}',
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _load,
                      child: const Text('جرّب تاني'),
                    ),
                  ],
                ),
              ),
            );
          }
          final p = snap.data!;
          return RefreshIndicator(
            onRefresh: () async => _load(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _city,
                        decoration:
                            const InputDecoration(labelText: 'المدينة'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _country,
                        decoration:
                            const InputDecoration(labelText: 'الدولة'),
                      ),
                    ),
                    IconButton(
                      onPressed: _load,
                      icon: const Icon(Icons.search),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(p.hijriDate,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Text(p.city),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...PrayerTimes.names.map((n) => Card(
                      child: ListTile(
                        title: Text(PrayerTimes.arabic[n] ?? n),
                        trailing: Text(
                          p.times[n] ?? '',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                      ),
                    )),
              ],
            ),
          );
        },
      ),
    );
  }
}