import 'package:flutter/material.dart';

class Dhikr {
  final String text;
  final int repeat;
  const Dhikr(this.text, this.repeat);
}

class AdhkarCategory {
  final String title;
  final IconData icon;
  final List<Dhikr> items;
  const AdhkarCategory(this.title, this.icon, this.items);
}

const kAdhkar = <AdhkarCategory>[
  AdhkarCategory('أذكار الصباح', Icons.wb_sunny_outlined, [
    Dhikr('أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.', 1),
    Dhikr('اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ النُّشُورُ.', 1),
    Dhikr('سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.', 100),
    Dhikr('أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ.', 100),
  ]),
  AdhkarCategory('أذكار المساء', Icons.nights_stay_outlined, [
    Dhikr('أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لَا إِلَهَ إِلَّا اللَّهُ وَحْدَهُ لَا شَرِيكَ لَهُ.', 1),
    Dhikr('اللَّهُمَّ بِكَ أَمْسَيْنَا، وَبِكَ أَصْبَحْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ، وَإِلَيْكَ الْمَصِيرُ.', 1),
    Dhikr('أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.', 3),
  ]),
  AdhkarCategory('أذكار النوم', Icons.bedtime_outlined, [
    Dhikr('بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا.', 1),
    Dhikr('اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ.', 3),
    Dhikr('سُبْحَانَ اللَّهِ.', 33),
    Dhikr('الْحَمْدُ لِلَّهِ.', 33),
    Dhikr('اللَّهُ أَكْبَرُ.', 34),
  ]),
  AdhkarCategory('بعد الصلاة', Icons.mosque_outlined, [
    Dhikr('أَسْتَغْفِرُ اللَّهَ.', 3),
    Dhikr('اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ، تَبَارَكْتَ يَا ذَا الْجَلَالِ وَالْإِكْرَامِ.', 1),
    Dhikr('سُبْحَانَ اللَّهِ.', 33),
    Dhikr('الْحَمْدُ لِلَّهِ.', 33),
    Dhikr('اللَّهُ أَكْبَرُ.', 33),
  ]),
];

class AdhkarPage extends StatelessWidget {
  const AdhkarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: kAdhkar
          .map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    leading: Icon(c.icon, color: const Color(0xFF0F766E)),
                    title: Text(c.title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${c.items.length} أذكار'),
                    trailing: const Icon(Icons.chevron_left),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdhkarDetailPage(category: c),
                      ),
                    ),
                  ),
                ),
              ))
          .toList(),
    );
  }
}

class AdhkarDetailPage extends StatefulWidget {
  final AdhkarCategory category;
  const AdhkarDetailPage({super.key, required this.category});

  @override
  State<AdhkarDetailPage> createState() => _AdhkarDetailPageState();
}

class _AdhkarDetailPageState extends State<AdhkarDetailPage> {
  late List<int> _left;

  @override
  void initState() {
    super.initState();
    _left = widget.category.items.map((e) => e.repeat).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.category.items;
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.title)),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final done = _left[i] == 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Card(
              color: done ? const Color(0xFFD1FAE5) : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(items[i].text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 18, height: 1.8)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (items[i].repeat > 1)
                          Text('التكرار: ${items[i].repeat}',
                              style: const TextStyle(color: Colors.grey)),
                        const SizedBox(width: 16),
                        FilledButton(
                          onPressed: done
                              ? null
                              : () => setState(() {
                                    if (_left[i] > 0) _left[i]--;
                                  }),
                          child: Text(done ? 'تم ✓' : 'اضغط (${_left[i]})'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
