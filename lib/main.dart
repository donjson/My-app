import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'images.dart';

void main() => runApp(const MyApp());

Uint8List? decodeB64(String s) {
  try {
    var t = s.trim();
    final i = t.indexOf(',');
    if (t.startsWith('data:') && i != -1) t = t.substring(i + 1);
    return base64Decode(t.replaceAll(RegExp(r'\s'), ''));
  } catch (_) {
    return null;
  }
}

final Uint8List? logoBytes = decodeB64(logoB64);
final Uint8List? cityBytes = decodeB64(cityB64);
final Uint8List? workerBytes = decodeB64(workerB64);
final List<Uint8List?> avatars = [
  decodeB64(avatar1B64),
  decodeB64(avatar2B64),
  decodeB64(avatar3B64),
];

const kBg = Color(0xFF0D1017);
const kCard = Color(0xFF1A1D26);
const kField = Color(0xFF1F232D);
const kIconBox = Color(0xFF2A2E3A);
const kBorder = Color(0xFF3A3F4D);
const kYellow = Color(0xFFFFC107);
const kOrange = Color(0xFFF59E0B);

const cities = [
  'فاس', 'الرباط', 'الدار البيضاء', 'مراكش', 'طنجة', 'مكناس', 'وجدة', 'أكادير', 'دبي'
];

const jobIcons = <String, IconData>{
  'نجارة': Icons.carpenter,
  'سباكة': Icons.plumbing,
  'كهرباء': Icons.electrical_services,
  'نقش': Icons.brush,
  'بناء': Icons.construction,
  'صباغة': Icons.format_paint,
  'تبليط': Icons.grid_on,
  'حدادة': Icons.hardware,
};

class Person {
  final String name, phone, city, job;
  Person(this.name, this.phone, this.city, [this.job = '']);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MY APP',
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: kBg),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool isWorker = true;
  final nameCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  String city = cities.first;
  String job = jobIcons.keys.first;
  String query = '';

  final List<Person> workers = [
    Person('أحمد العلوي', '0612345678', 'فاس', 'نجارة'),
    Person('محمد الزهراوي', '0678901234', 'فاس', 'سباكة'),
  ];
  final List<Person> customers = [];

  List<Person> get current => isWorker ? workers : customers;

  void toast(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 2)));
  }

  void register() {
    final name = nameCtrl.text.trim();
    final phone = phoneCtrl.text.trim();
    if (name.isEmpty || phone.isEmpty) {
      toast('الرجاء إدخال الاسم ورقم الهاتف');
      return;
    }
    setState(() {
      current.add(Person(name, phone, city, isWorker ? job : ''));
      nameCtrl.clear();
      phoneCtrl.clear();
    });
    toast(isWorker ? 'تم تسجيل العامل' : 'تم تسجيل الزبون');
  }

  void searchDialog() {
    final c = TextEditingController(text: query);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kCard,
        title: const Text('بحث'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'اسم، مدينة أو مهنة'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => query = '');
              Navigator.pop(context);
            },
            child: const Text('مسح'),
          ),
          TextButton(
            onPressed: () {
              setState(() => query = c.text.trim());
              Navigator.pop(context);
            },
            child: const Text('بحث'),
          ),
        ],
      ),
    );
  }

  // ---------- Widgets ----------

  Widget banner() {
    if (logoBytes == null || cityBytes == null || workerBytes == null) {
      return SizedBox(height: 200, width: double.infinity, child: fallbackBanner());
    }
    final w = MediaQuery.of(context).size.width;
    return Container(
      height: 210,
      width: double.infinity,
      color: const Color(0xFF0B0E15),
      child: Stack(
        children: [
          // city photo on the right, fading to the left
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: w * 0.46,
            child: ShaderMask(
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.centerRight,
                end: Alignment.centerLeft,
                colors: [Colors.black, Colors.transparent],
              ).createShader(r),
              blendMode: BlendMode.dstIn,
              child: Image.memory(cityBytes!, fit: BoxFit.cover),
            ),
          ),
          // worker on the left
          Positioned(
            left: 6,
            bottom: 0,
            height: 195,
            child: Image.memory(workerBytes!, fit: BoxFit.contain),
          ),
          // logo + title in the middle
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(left: w * 0.27, right: w * 0.12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.memory(logoBytes!, height: 84),
                  const Text('MY APP',
                      style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          color: kYellow,
                          height: 1.1)),
                  const SizedBox(height: 2),
                  const Text('تسجيل العمال و الزبائن',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget fallbackBanner() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF111522), Color(0xFF1B2A44)]),
      ),
      child: Row(
        children: [
          const Expanded(
              flex: 3, child: Icon(Icons.engineering, size: 100, color: kYellow)),
          Expanded(
            flex: 5,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.home_repair_service, size: 44, color: kYellow),
                Text('MY APP',
                    style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        fontStyle: FontStyle.italic,
                        color: kYellow)),
                SizedBox(height: 4),
                Text('تسجيل العمال و الزبائن',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
          ),
          const Expanded(
              flex: 3,
              child: Icon(Icons.location_city, size: 90, color: Color(0xFF8FA3BF))),
        ],
      ),
    );
  }

  Widget tab(String label, IconData icon, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 56,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(colors: [kYellow, kOrange])
                : null,
            color: selected ? null : kCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? kYellow : kBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: selected ? Colors.black : Colors.white, size: 28),
              const SizedBox(width: 10),
              Text(label,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.black : Colors.white)),
            ],
          ),
        ),
      ),
    );
  }

  // rectangular field with an icon block (on the left in RTL)
  Widget box(IconData icon, Widget child) {
    return Container(
      height: 52,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: kField,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: kBorder, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: child,
              ),
            ),
            Container(
              width: 56,
              height: double.infinity,
              color: kIconBox,
              child: Icon(icon, color: Colors.white, size: 26),
            ),
          ],
        ),
      ),
    );
  }

  Widget textField(IconData icon, String hint, TextEditingController c,
      {bool phone = false}) {
    return box(
      icon,
      TextField(
        controller: c,
        keyboardType: phone ? TextInputType.phone : TextInputType.text,
        inputFormatters:
            phone ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9+]'))] : null,
        style: const TextStyle(fontSize: 17),
        decoration: InputDecoration(
          border: InputBorder.none,
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38),
        ),
      ),
    );
  }

  Widget dropdown(IconData icon, String label, String value, List<String> items,
      ValueChanged<String> onChanged) {
    return box(
      icon,
      Row(
        children: [
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                dropdownColor: kCard,
                style: const TextStyle(
                    fontSize: 17, fontWeight: FontWeight.bold, color: Colors.white),
                items: items
                    .map((e) => DropdownMenuItem<String>(value: e, child: Text(e)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) onChanged(v);
                },
              ),
            ),
          ),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 15)),
          const SizedBox(width: 6),
        ],
      ),
    );
  }

  Widget formCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: kYellow.withOpacity(0.6), width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(child: Divider(color: kYellow, thickness: 2)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(isWorker ? 'تسجيل عامل جديد' : 'تسجيل زبون جديد',
                    style: const TextStyle(
                        color: kYellow, fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              const Expanded(child: Divider(color: kYellow, thickness: 2)),
            ],
          ),
          const SizedBox(height: 12),
          textField(Icons.person, isWorker ? 'اسم العامل' : 'اسم الزبون', nameCtrl),
          textField(Icons.call, 'رقم الهاتف', phoneCtrl, phone: true),
          dropdown(Icons.location_city, 'المدينة', city, cities,
              (v) => setState(() => city = v)),
          if (isWorker)
            dropdown(Icons.work, 'المهنة', job, jobIcons.keys.toList(),
                (v) => setState(() => job = v)),
          const SizedBox(height: 2),
          GestureDetector(
            onTap: register,
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kYellow, kOrange]),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.save, color: Colors.black, size: 28),
                  SizedBox(width: 10),
                  Text('تسجيل',
                      style: TextStyle(
                          color: Colors.black,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget tile(IconData icon, String title, String sub, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 92,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30),
              const SizedBox(height: 4),
              Text(title,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              Text(sub, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget quickButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          tile(Icons.info, 'معلومات', 'حول التطبيق',
              () => toast('MY APP - تسجيل العمال والزبائن')),
          tile(Icons.settings, 'إعدادات', 'التطبيق', () => toast('قريباً')),
          tile(Icons.description, 'عرض', isWorker ? 'العمال' : 'الزبائن',
              () => setState(() => query = '')),
          tile(Icons.search, 'بحث', isWorker ? 'عن العمال' : 'عن الزبائن', searchDialog),
        ],
      ),
    );
  }

  Widget personRow(Person p) {
    final icon = isWorker ? (jobIcons[p.job] ?? Icons.person) : Icons.person;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: kBorder)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: kIconBox,
              borderRadius: BorderRadius.circular(12),
            ),
            child: (isWorker && avatars[p.name.length % 3] != null)
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      avatars[p.name.length % 3]!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Icon(icon, color: kYellow, size: 32),
                    ),
                  )
                : Icon(icon, color: kYellow, size: 32),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Text(isWorker ? '${p.city} - ${p.job}' : p.city,
                    style: const TextStyle(color: Colors.white60, fontSize: 14)),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {
              Clipboard.setData(ClipboardData(text: p.phone));
              toast('تم نسخ الرقم');
            },
            child: Row(
              children: [
                const Icon(Icons.call, color: Colors.green),
                const SizedBox(width: 6),
                Text(p.phone, style: const TextStyle(fontSize: 16)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => setState(() => current.remove(p)),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFE53935),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.delete, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget listCard() {
    final q = query.toLowerCase();
    final shown = current
        .where((p) =>
            q.isEmpty ||
            p.name.toLowerCase().contains(q) ||
            p.city.contains(q) ||
            p.job.contains(q))
        .toList();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 52,
            color: kYellow,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                const Icon(Icons.groups, color: Colors.black),
                Expanded(
                  child: Center(
                    child: Text(
                      isWorker ? 'قائمة العمال المسجلين' : 'قائمة الزبائن المسجلين',
                      style: const TextStyle(
                          color: Colors.black,
                          fontSize: 19,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(width: 24),
              ],
            ),
          ),
          if (shown.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('لا توجد نتائج', style: TextStyle(color: Colors.white54)),
            ),
          ...shown.map(personRow),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            banner(),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  tab('عامل', Icons.engineering, isWorker,
                      () => setState(() => isWorker = true)),
                  tab('زبون', Icons.groups, !isWorker,
                      () => setState(() => isWorker = false)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            formCard(),
            const SizedBox(height: 12),
            quickButtons(),
            const SizedBox(height: 12),
            listCard(),
          ],
        ),
      ),
    );
  }
}
