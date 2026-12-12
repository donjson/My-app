import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const MyApp());

const kYellow = Color(0xFFFFC107);

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MY APP',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(primary: kYellow),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.black,
          centerTitle: true,
          title: const Text('MY APP',
              style: TextStyle(color: kYellow, fontWeight: FontWeight.bold)),
          bottom: const TabBar(
            indicatorColor: kYellow,
            labelColor: kYellow,
            tabs: [Tab(text: 'عامل'), Tab(text: 'زبون')],
          ),
        ),
        body: const TabBarView(children: [
          PeoplePage(storageKey: 'workers', isWorker: true),
          PeoplePage(storageKey: 'customers', isWorker: false),
        ]),
      ),
    );
  }
}

class PeoplePage extends StatefulWidget {
  final String storageKey;
  final bool isWorker;
  const PeoplePage(
      {super.key, required this.storageKey, required this.isWorker});
  @override
  State<PeoplePage> createState() => _PeoplePageState();
}

class _PeoplePageState extends State<PeoplePage> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final city = TextEditingController();
  final job = TextEditingController();
  List<Map<String, dynamic>> items = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(widget.storageKey);
    if (s != null) {
      items = (jsonDecode(s) as List)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      setState(() {});
    }
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(widget.storageKey, jsonEncode(items));
  }

  void add() {
    if (name.text.trim().isEmpty || phone.text.trim().isEmpty) return;
    setState(() {
      items.add({
        'name': name.text.trim(),
        'phone': phone.text.trim(),
        'city': city.text.trim(),
        'job': job.text.trim(),
      });
    });
    save();
    name.clear();
    phone.clear();
    city.clear();
    job.clear();
  }

  Widget field(TextEditingController c, String label, {TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TextField(
        controller: c,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          focusedBorder: const OutlineInputBorder(
              borderSide: BorderSide(color: kYellow)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(12), children: [
      field(name, 'الاسم'),
      field(phone, 'رقم الهاتف', type: TextInputType.phone),
      field(city, 'المدينة'),
      if (widget.isWorker) field(job, 'المهنة'),
      SizedBox(
        height: 48,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: kYellow, foregroundColor: Colors.black),
          onPressed: add,
          child: const Text('تسجيل',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
      ),
      const SizedBox(height: 12),
      for (var i = 0; i < items.length; i++)
        Card(
          color: const Color(0xFF1E1E1E),
          child: ListTile(
            title: Text(items[i]['name'],
                style: const TextStyle(color: kYellow)),
            subtitle: Text([items[i]['job'], items[i]['city'], items[i]['phone']]
                .where((e) => e != null && e.toString().isNotEmpty)
                .join(' - ')),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                icon: const Icon(Icons.call, color: Colors.green),
                onPressed: () =>
                    launchUrl(Uri.parse('tel:${items[i]['phone']}')),
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () {
                  setState(() => items.removeAt(i));
                  save();
                },
              ),
            ]),
          ),
        ),
    ]);
  }
}
