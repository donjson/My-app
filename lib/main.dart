import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const kYellow = Color(0xFFFFC107);
const kCard = Color(0xFF1E1E1E);
const kAdd = '__add__';

const defaultCities = [
  'الدار البيضاء', 'الرباط', 'فاس', 'مراكش', 'طنجة', 'أكادير', 'مكناس', 'وجدة',
  'القاهرة', 'الإسكندرية', 'الجزائر', 'وهران', 'تونس', 'طرابلس',
  'الرياض', 'جدة', 'دبي', 'أبوظبي', 'الدوحة', 'الكويت', 'عمّان', 'بغداد',
  'بيروت', 'دمشق', 'باريس', 'مدريد', 'بروكسل', 'إسطنبول',
];

const defaultJobs = [
  'نجار', 'سباك', 'كهربائي', 'صباغ', 'بنّاء', 'حدّاد', 'ميكانيكي',
  'فني تكييف', 'بلاط', 'جبص', 'نقّاش', 'سائق', 'بستاني', 'خياط',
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
        scaffoldBackgroundColor: Colors.black,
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

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  List<Map<String, dynamic>> workers = [];
  List<Map<String, dynamic>> customers = [];
  List<String> cities = [...defaultCities];
  List<String> jobs = [...defaultJobs];

  @override
  void initState() {
    super.initState();
    _load();
  }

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
      customers = _decodeList(p.getString('customers_v2'));
      cities = _decodeStrings(p.getString('cities_v2'), cities);
      jobs = _decodeStrings(p.getString('jobs_v2'), jobs);
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('workers_v2', jsonEncode(workers));
    await p.setString('customers_v2', jsonEncode(customers));
    await p.setString('cities_v2', jsonEncode(cities));
    await p.setString('jobs_v2', jsonEncode(jobs));
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        centerTitle: true,
        title: const Text('MY APP',
            style: TextStyle(
                color: kYellow, fontWeight: FontWeight.bold, fontSize: 26)),
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: kYellow,
          labelColor: kYellow,
          unselectedLabelColor: Colors.white,
          tabs: const [Tab(text: 'عامل'), Tab(text: 'زبون')],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          PersonTab(
            isWorker: true,
            items: workers,
            cities: cities,
            jobs: jobs,
            onAdd: (m) {
              setState(() => workers.insert(0, m));
              _save();
            },
            onDelete: (i) {
              setState(() => workers.removeAt(i));
              _save();
            },
            onNewCity: (c) {
              setState(() => cities.add(c));
              _save();
            },
            onNewJob: (j) {
              setState(() => jobs.add(j));
              _save();
            },
          ),
          CustomerTab(workers: workers, cities: cities, jobs: jobs),
        ],
      ),
    );
  }
}

class PersonTab extends StatefulWidget {
  final bool isWorker;
  final List<Map<String, dynamic>> items;
  final List<String> cities;
  final List<String> jobs;
  final void Function(Map<String, dynamic>) onAdd;
  final void Function(int) onDelete;
  final void Function(String) onNewCity;
  final void Function(String) onNewJob;

  const PersonTab({
    super.key,
    required this.isWorker,
    required this.items,
    required this.cities,
    required this.jobs,
    required this.onAdd,
    required this.onDelete,
    required this.onNewCity,
    required this.onNewJob,
  });

  @override
  State<PersonTab> createState() => _PersonTabState();
}

class _PersonTabState extends State<PersonTab>
    with AutomaticKeepAliveClientMixin {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String? _city;
  String? _job;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.white)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kYellow)),
      );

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

  Widget _dropdown({
    required String label,
    required List<String> options,
    required String? value,
    required String addLabel,
    required void Function(String) onPicked,
    required void Function(String) onCreated,
  }) {
    return InputDecorator(
      decoration: _dec(label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: options.contains(value) ? value : null,
          isExpanded: true,
          dropdownColor: kCard,
          hint: const Text(''),
          items: [
            ...options.map((o) => DropdownMenuItem(value: o, child: Text(o))),
            DropdownMenuItem(
              value: kAdd,
              child: Text('+ $addLabel',
                  style: const TextStyle(color: kYellow)),
            ),
          ],
          onChanged: (v) async {
            if (v == null) return;
            if (v == kAdd) {
              final n = await _askNew(addLabel);
              if (n != null) {
                if (!options.contains(n)) onCreated(n);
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

  void _submit() {
    final name = _name.text.trim();
    final phone = _phone.text.trim();
    if (name.isEmpty ||
        phone.isEmpty ||
        _city == null ||
        (widget.isWorker && _job == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('عمّر كل الخانات من فضلك')));
      return;
    }
    widget.onAdd({
      'name': name,
      'phone': phone,
      'city': _city,
      if (widget.isWorker) 'job': _job,
    });
    _name.clear();
    _phone.clear();
    setState(() {
      _city = null;
      _job = null;
    });
    FocusScope.of(context).unfocus();
  }

  Future<void> _call(String phone) async {
    await launchUrl(Uri(scheme: 'tel', path: phone));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(controller: _name, decoration: _dec('الاسم')),
        const SizedBox(height: 12),
        TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: _dec('رقم الهاتف')),
        const SizedBox(height: 12),
        _dropdown(
          label: 'المدينة',
          options: widget.cities,
          value: _city,
          addLabel: 'إضافة مدينة',
          onPicked: (v) => setState(() => _city = v),
          onCreated: widget.onNewCity,
        ),
        if (widget.isWorker) ...[
          const SizedBox(height: 12),
          _dropdown(
            label: 'المهنة',
            options: widget.jobs,
            value: _job,
            addLabel: 'إضافة مهنة',
            onPicked: (v) => setState(() => _job = v),
            onCreated: widget.onNewJob,
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kYellow,
              foregroundColor: Colors.black,
              shape: const StadiumBorder(),
            ),
            onPressed: _submit,
            child: const Text('تسجيل',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 20),
        ...List.generate(widget.items.length, (i) {
          final it = widget.items[i];
          final sub = widget.isWorker
              ? '${it['job']} - ${it['city']} - ${it['phone']}'
              : '${it['city']} - ${it['phone']}';
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: kCard, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${it['name']}',
                          style: const TextStyle(
                              color: kYellow,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(sub),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.call, color: Colors.green),
                  onPressed: () => _call('${it['phone']}'),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => widget.onDelete(i),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class CustomerTab extends StatefulWidget {
  final List<Map<String, dynamic>> workers;
  final List<String> cities;
  final List<String> jobs;

  const CustomerTab({
    super.key,
    required this.workers,
    required this.cities,
    required this.jobs,
  });

  @override
  State<CustomerTab> createState() => _CustomerTabState();
}

class _CustomerTabState extends State<CustomerTab> {
  static const all = '__all__';
  String _city = all;
  String _job = all;

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Colors.white)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: kYellow)),
      );

  Widget _filter(String label, List<String> options, String value,
      void Function(String) onPick) {
    return InputDecorator(
      decoration: _dec(label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: (value == all || options.contains(value)) ? value : all,
          isExpanded: true,
          dropdownColor: kCard,
          items: [
            const DropdownMenuItem(value: all, child: Text('الكل')),
            ...options.map((o) => DropdownMenuItem(value: o, child: Text(o))),
          ],
          onChanged: (v) {
            if (v != null) onPick(v);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.workers.where((w) {
      final okCity = _city == all || w['city'] == _city;
      final okJob = _job == all || w['job'] == _job;
      return okCity && okJob;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _filter('المدينة', widget.cities, _city,
            (v) => setState(() => _city = v)),
        const SizedBox(height: 12),
        _filter('المهنة', widget.jobs, _job, (v) => setState(() => _job = v)),
        const SizedBox(height: 20),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 40),
            child: Center(child: Text('لا يوجد عمال مطابقون')),
          ),
        ...list.map((it) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: kCard, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${it['name']}',
                            style: const TextStyle(
                                color: kYellow,
                                fontSize: 18,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('${it['job']} - ${it['city']} - ${it['phone']}'),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.call, color: Colors.green),
                    onPressed: () =>
                        launchUrl(Uri(scheme: 'tel', path: '${it['phone']}')),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}
