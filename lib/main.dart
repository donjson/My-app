import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'images.dart';

const kYellow = Color(0xFFFFC107);
const kYellowDark = Color(0xFFF59E0B);
const kBg = Color(0xFF0B0C0F);
const kCard = Color(0xFF16181D);
const kField = Color(0xFF1C1E24);
const kAdd = '__add__';
const kAll = '__all__';

final Uint8List headerBytes = base64Decode(headerB64);
final Uint8List avatarBytes = base64Decode(avatarB64);

const defaultCities = [
  'الدار البيضاء', 'الرباط', 'فاس', 'مراكش', 'طنجة', 'أكادير', 'مكناس', 'وجدة',
  'القاهرة', 'الإسكندرية', 'الجزائر', 'وهران', 'تونس', 'طرابلس',
  'الرياض', 'جدة', 'دبي', 'أبوظبي', 'الدوحة', 'الكويت', 'عمّان', 'بغداد',
  'بيروت', 'دمشق', 'باريس', 'مدريد', 'بروكسل', 'إسطنبول',
];

const defaultJobs = [
  'نجارة', 'سباكة', 'كهرباء', 'صباغة', 'بناء', 'حدادة', 'ميكانيك',
  'تكييف', 'تبليط', 'جبس', 'نقش', 'سياقة', 'بستنة', 'خياطة',
];

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MY APP',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBg,
        colorScheme: const ColorScheme.dark(primary: kYellow),
        useMaterial3: true,
      ),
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
  final _scroll = ScrollController();
  final _listKey = GlobalKey();
  final _name = TextEditingController();
  final _phone = TextEditingController();

  int _tab = 0; // 0 = عامل, 1 = زبون
  String? _city;
  String? _job;
  String _fCity = kAll;
  String _fJob = kAll;

  List<Map<String, dynamic>> workers = [];
  List<String> cities = [...defaultCities];
  List<String> jobs = [...defaultJobs];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  // ---------- storage ----------
  List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  List<String> _decodeStrings(String? raw, List<String> fallback) {
    if (raw == null) return fallback;
    try {
      return (jsonDecode(raw) as List).map((e) => e.toString()).toList();
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      workers = _decodeList(p.getString('workers_v2'));
      cities = _decodeStrings(p.getString('cities_v2'), cities);
      jobs = _decodeStrings(p.getString('jobs_v2'), jobs);
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('workers_v2', jsonEncode(workers));
    await p.setString('cities_v2', jsonEncode(cities));
    await p.setString('jobs_v2', jsonEncode(jobs));
  }

  // ---------- actions ----------
  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _submit() {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (name.isEmpty || phone.isEmpty || _city == null || _job == null) {
      _snack('عمّر كل الخانات من فضلك');
      return;
    }
    setState(() {
      workers.insert(0, {
        'name': name,
        'phone': phone,
        'city': _city,
        'job': _job,
      });
      _name.clear();
      _phone.clear();
      _city = null;
      _job = null;
    });
    _save();
    FocusScope.of(context).unfocus();
  }

  Future<void> _confirmDelete(int index) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: kCard,
          title: const Text('حذف العامل'),
          content: Text('هل تريد حذف ${workers[index]['name']}؟'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حذف',
                    style: TextStyle(color: Colors.redAccent))),
          ],
        ),
      ),
    );
    if (ok == true) {
      setState(() => workers.removeAt(index));
      _save();
    }
  }

  Future<void> _call(String phone) async {
    await launchUrl(Uri(scheme: 'tel', path: phone));
  }

  Future<String?> _askNew(String title) async {
    final c = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: kCard,
          title: Text(title),
          content: TextField(controller: c, autofocus: true),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, c.text.trim()),
                child: const Text('إضافة')),
          ],
        ),
      ),
    );
    c.dispose();
    if (res == null || res.isEmpty) return null;
    return res;
  }

  void _scrollToList() {
    final ctx = _listKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    }
  }

  void _showInfo() {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: kCard,
          title: const Text('MY APP',
              style: TextStyle(color: kYellow, fontWeight: FontWeight.bold)),
          content: const Text(
              'تطبيق لتسجيل العمال والزبائن حسب المدينة والمهنة.\n'
              'سجّل كعامل، أو ابحث كزبون عن عامل قريب منك واتصل به مباشرة.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('حسنا')),
          ],
        ),
      ),
    );
  }

  void _showSettings() {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: kCard,
          title: const Text('إعدادات التطبيق'),
          content: const Text('يمكنك مسح كل العمال المسجلين من هذا الهاتف.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إغلاق')),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => workers.clear());
                _save();
                _snack('تم مسح كل العمال');
              },
              child: const Text('مسح كل العمال',
                  style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- UI pieces ----------
  InputDecoration _dec(String hint, IconData icon) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white54),
        filled: true,
        fillColor: kField,
        suffixIcon: Icon(icon, color: Colors.white),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: Colors.white24, width: 1.5)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: Colors.white24, width: 1.5)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: kYellow, width: 1.5)),
      );

  Widget _dropdown({
    required String label,
    required IconData icon,
    required List<String> options,
    required String? value,
    String? addLabel,
    String? allLabel,
    required void Function(String) onPicked,
  }) {
    final items = <DropdownMenuItem<String>>[
      if (allLabel != null)
        DropdownMenuItem(value: kAll, child: Text(allLabel)),
      ...options.map((o) => DropdownMenuItem(value: o, child: Text(o))),
      if (addLabel != null)
        DropdownMenuItem(
          value: kAdd,
          child: Text('+ $addLabel', style: const TextStyle(color: kYellow)),
        ),
    ];
    final valid = value != null &&
        (options.contains(value) || (allLabel != null && value == kAll));
    return InputDecorator(
      decoration: _dec('', icon).copyWith(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: valid ? value : null,
          isExpanded: true,
          dropdownColor: kCard,
          hint: Text(label, style: const TextStyle(color: Colors.white54)),
          items: items,
          onChanged: (v) async {
            if (v == null) return;
            if (v == kAdd) {
              final n = await _askNew(addLabel ?? '');
              if (n != null) {
                if (!options.contains(n)) {
                  setState(() {
                    if (identical(options, cities)) {
                      cities.add(n);
                    } else {
                      jobs.add(n);
                    }
                  });
                  _save();
                }
                onPicked(n);
              }
            } else {
              onPicked(v);
            }
          },
        ),
      ),
    );
  }

  Widget _header() {
    return Image.memory(headerBytes,
        width: double.infinity, fit: BoxFit.fitWidth, gaplessPlayback: true);
  }

  Widget _tabButton(String text, IconData icon, int index) {
    final selected = _tab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: selected
                ? const LinearGradient(colors: [kYellow, kYellowDark])
                : null,
            color: selected ? null : kCard,
            border: Border.all(color: selected ? kYellow : Colors.white12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: selected ? Colors.black : Colors.white70),
              const SizedBox(width: 10),
              Text(text,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.black : Colors.white)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            _tabButton('عامل', Icons.engineering, 0),
            const SizedBox(width: 10),
            _tabButton('زبون', Icons.groups, 1),
          ],
        ),
      ),
    );
  }

  Widget _formCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: kYellow.withOpacity(0.55), width: 1.5),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(child: Divider(color: kYellow, thickness: 1.5)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text('تسجيل عامل جديد',
                    style: TextStyle(
                        color: kYellow,
                        fontSize: 20,
                        fontWeight: FontWeight.bold)),
              ),
              const Expanded(child: Divider(color: kYellow, thickness: 1.5)),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
              controller: _name, decoration: _dec('اسم العامل', Icons.person)),
          const SizedBox(height: 10),
          TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: _dec('رقم الهاتف', Icons.call)),
          const SizedBox(height: 10),
          _dropdown(
            label: 'المدينة',
            icon: Icons.apartment,
            options: cities,
            value: _city,
            addLabel: 'إضافة مدينة',
            onPicked: (v) => setState(() => _city = v),
          ),
          const SizedBox(height: 10),
          _dropdown(
            label: 'المهنة',
            icon: Icons.work,
            options: jobs,
            value: _job,
            addLabel: 'إضافة مهنة',
            onPicked: (v) => setState(() => _job = v),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _submit,
            child: Container(
              height: 54,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient:
                    const LinearGradient(colors: [kYellow, kYellowDark]),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.save, color: Colors.black),
                  SizedBox(width: 10),
                  Text('تسجيل',
                      style: TextStyle(
                          color: Colors.black,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(
      IconData icon, String title, String sub, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white24),
          ),
          child: Column(
            children: [
              Icon(icon, size: 30, color: Colors.white),
              const SizedBox(height: 6),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13)),
              Text(sub,
                  style:
                      const TextStyle(color: Colors.white60, fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionsRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            _actionButton(Icons.search, 'بحث', 'عن العمال',
                () => setState(() => _tab = 1)),
            const SizedBox(width: 8),
            _actionButton(Icons.description, 'عرض', 'العمال', _scrollToList),
            const SizedBox(width: 8),
            _actionButton(
                Icons.settings, 'إعدادات', 'التطبيق', _showSettings),
            const SizedBox(width: 8),
            _actionButton(Icons.info, 'معلومات', 'حول التطبيق', _showInfo),
          ],
        ),
      ),
    );
  }

  Widget _listHeader() {
    return Container(
      key: _listKey,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: const BoxDecoration(
        color: kYellow,
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(Icons.groups, color: Colors.black),
          Text('قائمة العمال المسجلين',
              style: TextStyle(
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          SizedBox(width: 24),
        ],
      ),
    );
  }

  Widget _workerRow(Map<String, dynamic> w, {int? index}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const BoxDecoration(
        color: kCard,
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(avatarBytes,
                  width: 58, height: 52, fit: BoxFit.cover),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                children: [
                  Text('${w['name']}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text('${w['city']} - ${w['job']}',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white60, fontSize: 13)),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _call('${w['phone']}'),
              child: Row(
                children: [
                  const Icon(Icons.call, color: Colors.green, size: 22),
                  const SizedBox(width: 4),
                  Text('${w['phone']}', style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
            if (index != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _confirmDelete(index),
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.delete, color: Colors.white),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _listFooter() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      height: 14,
      decoration: const BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
      ),
    );
  }

  Widget _emptyRow(String text) {
    return Container(
      padding: const EdgeInsets.all(24),
      color: kCard,
      alignment: Alignment.center,
      child: Text(text, style: const TextStyle(color: Colors.white60)),
    );
  }

  List<Widget> _workerTab() {
    return [
      _formCard(),
      _actionsRow(),
      _listHeader(),
      if (workers.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _emptyRow('لا يوجد عمال مسجلون بعد'),
        ),
      ...List.generate(
        workers.length,
        (i) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _workerRow(workers[i], index: i),
        ),
      ),
      _listFooter(),
      const SizedBox(height: 24),
    ];
  }

  List<Widget> _customerTab() {
    final list = workers.where((w) {
      final okCity = _fCity == kAll || w['city'] == _fCity;
      final okJob = _fJob == kAll || w['job'] == _fJob;
      return okCity && okJob;
    }).toList();

    return [
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kYellow.withOpacity(0.55), width: 1.5),
        ),
        child: Column(
          children: [
            const Text('ابحث عن عامل',
                style: TextStyle(
                    color: kYellow,
                    fontSize: 20,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _dropdown(
              label: 'المدينة',
              icon: Icons.apartment,
              options: cities,
              value: _fCity,
              allLabel: 'كل المدن',
              onPicked: (v) => setState(() => _fCity = v),
            ),
            const SizedBox(height: 10),
            _dropdown(
              label: 'المهنة',
              icon: Icons.work,
              options: jobs,
              value: _fJob,
              allLabel: 'كل المهن',
              onPicked: (v) => setState(() => _fJob = v),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _listHeader(),
      if (list.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: _emptyRow('لا يوجد عمال مطابقون'),
        ),
      ...list.map((w) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: _workerRow(w),
          )),
      _listFooter(),
      const SizedBox(height: 24),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: ListView(
          controller: _scroll,
          padding: EdgeInsets.zero,
          children: [
            _header(),
            _tabs(),
            ..._tab == 0 ? _workerTab() : _customerTab(),
          ],
        ),
      ),
    );
  }
}
