import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'adhkar.dart';
import 'firebase_options.dart';

const kCities = {
  'Cairo': 'القاهرة',
  'Alexandria': 'الإسكندرية',
  'Giza': 'الجيزة',
  'Zagazig': 'الزقازيق',
  'Mansoura': 'المنصورة',
  'Tanta': 'طنطا',
  'Port Said': 'بورسعيد',
  'Suez': 'السويس',
  'Aswan': 'أسوان',
  'Luxor': 'الأقصر',
};

const kMethods = {5: 'الهيئة المصرية', 3: 'رابطة العالم الإسلامي', 4: 'أم القرى'};

class AppSettings {
  final String city;
  final int method;
  final int school;
  final bool dark;
  final bool notify;
  const AppSettings({
    this.city = 'Cairo',
    this.method = 5,
    this.school = 0,
    this.dark = false,
    this.notify = false,
  });
  AppSettings copyWith(
      {String? city, int? method, int? school, bool? dark, bool? notify}) {
    return AppSettings(
      city: city ?? this.city,
      method: method ?? this.method,
      school: school ?? this.school,
      dark: dark ?? this.dark,
      notify: notify ?? this.notify,
    );
  }

  Map<String, dynamic> toMap() => {
        'city': city,
        'method': method,
        'school': school,
        'dark': dark,
        'notify': notify,
      };

  static AppSettings fromMap(Map<String, dynamic> m) => AppSettings(
        city: (m['city'] as String?) ?? 'Cairo',
        method: (m['method'] as int?) ?? 5,
        school: (m['school'] as int?) ?? 0,
        dark: (m['dark'] as bool?) ?? false,
        notify: (m['notify'] as bool?) ?? false,
      );
}

final settings = ValueNotifier<AppSettings>(const AppSettings());

Future<void> loadSettings() async {
  final p = await SharedPreferences.getInstance();
  settings.value = AppSettings(
    city: p.getString('city') ?? 'Cairo',
    method: p.getInt('method') ?? 5,
    school: p.getInt('school') ?? 0,
    dark: p.getBool('dark') ?? false,
    notify: p.getBool('notify') ?? false,
  );
}

Future<void> pullFromCloud() async {
  final u = FirebaseAuth.instance.currentUser;
  if (u == null) return;
  try {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(u.uid)
        .get();
    if (doc.exists && doc.data() != null) {
      settings.value = AppSettings.fromMap(doc.data()!);
    }
  } catch (_) {}
}

Future<void> saveSettings() async {
  final s = settings.value;
  final p = await SharedPreferences.getInstance();
  await p.setString('city', s.city);
  await p.setInt('method', s.method);
  await p.setInt('school', s.school);
  await p.setBool('dark', s.dark);
  await p.setBool('notify', s.notify);
  final u = FirebaseAuth.instance.currentUser;
  if (u != null) {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(u.uid)
          .set(s.toMap(), SetOptions(merge: true));
    } catch (_) {}
  }
}

class PrayerTimes {
  final String hijri;
  final String greg;
  final Map<String, String> times;
  PrayerTimes({required this.hijri, required this.greg, required this.times});

  static const names = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  static const ar = {
    'Fajr': 'الفجر',
    'Sunrise': 'الشروق',
    'Dhuhr': 'الظهر',
    'Asr': 'العصر',
    'Maghrib': 'المغرب',
    'Isha': 'العشاء',
  };
  static const icons = {
    'Fajr': Icons.nightlight_round,
    'Sunrise': Icons.wb_twilight,
    'Dhuhr': Icons.wb_sunny,
    'Asr': Icons.wb_sunny_outlined,
    'Maghrib': Icons.wb_twilight,
    'Isha': Icons.nights_stay,
  };
}

Future<PrayerTimes> fetchPrayerTimes(AppSettings s) async {
  final uri = Uri.https('api.aladhan.com', '/v1/timingsByCity', {
    'city': s.city,
    'country': 'Egypt',
    'method': '${s.method}',
    'school': '${s.school}',
  });
  final res = await http.get(uri).timeout(const Duration(seconds: 10));
  if (res.statusCode != 200) {
    throw Exception('السيرفر رد بكود ${res.statusCode}');
  }
  final data = (jsonDecode(res.body) as Map<String, dynamic>)['data']
      as Map<String, dynamic>;
  final t = data['timings'] as Map<String, dynamic>;
  final d = data['date'] as Map<String, dynamic>;
  final h = d['hijri'] as Map<String, dynamic>;
  final g = d['gregorian'] as Map<String, dynamic>;
  return PrayerTimes(
    hijri: '${h['day']} ${h['month']['ar']} ${h['year']}',
    greg: '${g['day']} ${g['month']['en']} ${g['year']}',
    times: {
      for (final n in PrayerTimes.names) n: (t[n] as String).split(' ').first,
    },
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await loadSettings();
  runApp(const PrayerApp());
}

class PrayerApp extends StatelessWidget {
  const PrayerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppSettings>(
      valueListenable: settings,
      builder: (context, s, _) => MaterialApp(
        title: 'مواقيت الصلاة',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF0F766E),
            brightness: Brightness.dark,
          ),
        ),
        themeMode: s.dark ? ThemeMode.dark : ThemeMode.light,
        home: const AuthGate(),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snap.data == null) return const AuthPage();
        return const RootPage();
      },
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _signup = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  String _msg(String code) {
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
        return 'الإيميل أو الباسورد غلط';
      case 'email-already-in-use':
        return 'الإيميل ده متسجل قبل كده، جرّب تدخل';
      case 'weak-password':
        return 'الباسورد لازم 6 حروف أو أكتر';
      case 'invalid-email':
        return 'الإيميل مش صحيح';
      case 'network-request-failed':
        return 'في مشكلة في النت';
      default:
        return 'حصل خطأ، جرّب تاني';
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_signup) {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _email.text.trim(),
          password: _pass.text,
        );
        await saveSettings();
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _pass.text,
        );
      }
      await pullFromCloud();
    } on FirebaseAuthException catch (e) {
      setState(() => _error = _msg(e.code));
    } catch (_) {
      setState(() => _error = 'حصل خطأ، جرّب تاني');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.mosque, size: 64, color: Color(0xFF0F766E)),
                  const SizedBox(height: 12),
                  const Text('مواقيت الصلاة',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(_signup ? 'اعمل حساب جديد' : 'ادخل على حسابك',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'الإيميل',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pass,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'الباسورد',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.red)),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: _busy
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_signup ? 'إنشاء الحساب' : 'دخول'),
                    ),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                              _signup = !_signup;
                              _error = null;
                            }),
                    child: Text(_signup
                        ? 'عندك حساب؟ ادخل'
                        : 'معندكش حساب؟ اعمل واحد'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RootPage extends StatefulWidget {
  const RootPage({super.key});

  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    pullFromCloud();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: const [PrayerPage(), AdhkarPage(), SettingsPage()],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.mosque_outlined),
              selectedIcon: Icon(Icons.mosque),
              label: 'المواقيت'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'أذكار'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'إعدادات'),
        ],
      ),
    );
  }
}

class PrayerPage extends StatefulWidget {
  const PrayerPage({super.key});

  @override
  State<PrayerPage> createState() => _PrayerPageState();
}

class _PrayerPageState extends State<PrayerPage> {
  PrayerTimes? _data;
  String? _error;
  bool _loading = true;
  Timer? _ticker;
  Duration _left = Duration.zero;
  String _next = 'الفجر';
  final _alerted = <String>{};

  @override
  void initState() {
    super.initState();
    settings.addListener(_load);
    _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    settings.removeListener(_load);
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await fetchPrayerTimes(settings.value);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
      _tick();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _tick() {
    final data = _data;
    if (data == null) return;
    _checkAlerts(data);
    final now = DateTime.now();
    for (final n in PrayerTimes.names) {
      if (n == 'Sunrise') continue;
      final raw = data.times[n];
      if (raw == null) continue;
      final p = raw.split(':');
      final dt = DateTime(
          now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
      if (dt.isAfter(now)) {
        setState(() {
          _left = dt.difference(now);
          _next = PrayerTimes.ar[n] ?? n;
        });
        return;
      }
    }
    final raw = data.times['Fajr'];
    if (raw == null) return;
    final p = raw.split(':');
    final dt = DateTime(
        now.year, now.month, now.day + 1, int.parse(p[0]), int.parse(p[1]));
    setState(() {
      _left = dt.difference(now);
      _next = 'الفجر';
    });
  }

  void _checkAlerts(PrayerTimes data) {
    if (!settings.value.notify) return;
    final now = DateTime.now();
    for (final n in PrayerTimes.names) {
      if (n == 'Sunrise') continue;
      final raw = data.times[n];
      if (raw == null) continue;
      final p = raw.split(':');
      final dt = DateTime(
          now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
      final left = dt.difference(now);
      final key = '$n-${dt.day}';
      if (left.inMinutes >= 0 &&
          left.inMinutes < 15 &&
          !_alerted.contains(key)) {
        _alerted.add(key);
        _showAlert(PrayerTimes.ar[n] ?? n, raw);
      }
    }
  }

  void _showAlert(String name, String time) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.notifications_active, color: Color(0xFF0F766E)),
        title: Text('اقترب أذان $name'),
        content: Text('$name الساعة $time', textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('تمام'),
          ),
        ],
      ),
    );
  }

  String get _countdown {
    final h = _left.inHours.toString().padLeft(2, '0');
    final m = _left.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = _left.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _header(),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _errorCard()
          else if (_data != null)
            ..._prayerList(_data!),
        ],
      ),
    );
  }

  Widget _header() {
    final s = settings.value;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF134E4A)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.location_on, color: Colors.white70),
              const SizedBox(width: 4),
              Text(kCities[s.city] ?? s.city,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          Text(_data?.hijri ?? '',
              style: const TextStyle(color: Colors.white, fontSize: 16)),
          const SizedBox(height: 4),
          Text(_data?.greg ?? '',
              style: const TextStyle(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 18),
          Text(_countdown,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2)),
          const SizedBox(height: 4),
          Text('باقي على $_next',
              style: const TextStyle(color: Colors.white70, fontSize: 15)),
        ],
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.wifi_off, size: 44),
            const SizedBox(height: 12),
            Text('مش قادر أجيب المواقيت\n$_error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: _load, child: const Text('جرّب تاني')),
          ],
        ),
      ),
    );
  }

  List<Widget> _prayerList(PrayerTimes p) {
    return PrayerTimes.names.map((n) {
      final isNext = PrayerTimes.ar[n] == _next && n != 'Sunrise';
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card(
          color: isNext ? const Color(0xFFCCFBF1) : null,
          child: ListTile(
            leading: Icon(PrayerTimes.icons[n],
                color: isNext ? const Color(0xFF0F766E) : Colors.grey),
            title: Text(PrayerTimes.ar[n] ?? n,
                style: TextStyle(
                  fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
                  color: isNext ? const Color(0xFF134E4A) : null,
                )),
            trailing: Text(p.times[n] ?? '',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: isNext ? FontWeight.w800 : FontWeight.w600,
                  color: isNext ? const Color(0xFF0F766E) : null,
                )),
          ),
        ),
      );
    }).toList();
  }
}

Future<T?> pickSheet<T>(BuildContext context, Map<T, String> items, T current) {
  return showModalBottomSheet<T>(
    context: context,
    builder: (c) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: items.entries
            .map((e) => ListTile(
                  title: Text(e.value),
                  trailing: e.key == current
                      ? const Icon(Icons.check, color: Color(0xFF0F766E))
                      : null,
                  onTap: () => Navigator.pop(c, e.key),
                ))
            .toList(),
      ),
    ),
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return ValueListenableBuilder<AppSettings>(
      valueListenable: settings,
      builder: (context, s, _) {
        Future<void> save(AppSettings next) async {
          settings.value = next;
          await saveSettings();
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('الإعدادات',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(user?.email ?? ''),
                subtitle: const Text('الحساب'),
                trailing: TextButton(
                  onPressed: () => FirebaseAuth.instance.signOut(),
                  child: const Text('خروج'),
                ),
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.location_city),
                title: const Text('المدينة'),
                subtitle: Text(kCities[s.city] ?? s.city),
                trailing: const Icon(Icons.chevron_left),
                onTap: () async {
                  final c = await pickSheet(context, kCities, s.city);
                  if (c != null) save(s.copyWith(city: c));
                },
              ),
            ),
            Card(
              child: ListTile(
                leading: const Icon(Icons.calculate_outlined),
                title: const Text('طريقة الحساب'),
                subtitle: Text(kMethods[s.method] ?? ''),
                trailing: const Icon(Icons.chevron_left),
                onTap: () async {
                  final m = await pickSheet(context, kMethods, s.method);
                  if (m != null) save(s.copyWith(method: m));
                },
              ),
            ),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.wb_sunny_outlined),
                title: const Text('مذهب العصر'),
                subtitle: Text(s.school == 0 ? 'الشافعي (الجمهور)' : 'الحنفي'),
                value: s.school == 1,
                onChanged: (v) => save(s.copyWith(school: v ? 1 : 0)),
              ),
            ),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.dark_mode_outlined),
                title: const Text('الوضع الليلي'),
                value: s.dark,
                onChanged: (v) => save(s.copyWith(dark: v)),
              ),
            ),
            Card(
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications_none),
                title: const Text('تنبيه قبل الأذان'),
                subtitle: const Text('بيشتغل والتطبيق مفتوح'),
                value: s.notify,
                onChanged: (v) => save(s.copyWith(notify: v)),
              ),
            ),
            const SizedBox(height: 20),
            const Center(
              child: Text('المواقيت من Aladhan API',
                  style: TextStyle(color: Colors.grey, fontSize: 12)),
            ),
          ],
        );
      },
    );
  }
}
