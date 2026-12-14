import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SimpleRentApp(),
    ));

class SimpleRentApp extends StatefulWidget {
  const SimpleRentApp({super.key});
  @override
  State<SimpleRentApp> createState() => _SimpleRentAppState();
}

class _SimpleRentAppState extends State<SimpleRentApp> {
  static const int rate = 8; // Electricity rate: ₹8 per unit
  static const int defaultRent = 5000; // Default monthly rent in ₹

  // Customize your 20 room numbers here:
  static const List<String> roomNumbers = [
    '101', '102', '103', '104', '105', '106', '107', '108', '109', '110',
    '201', '202', '203', '204', '205', '206', '207', '208', '209', '210',
  ];

  List> rooms = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('simple_rooms_v1');
    if (raw != null) {
      setState(() => rooms = List>.from(jsonDecode(raw)));
    } else {
      setState(() {
        rooms = roomNumbers
            .map((no) => {'room': no, 'name': '', 'rent': defaultRent, 'prev': 0, 'curr': 0, 'paid': 0})
            .toList();
      });
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('simple_rooms_v1', jsonEncode(rooms));
  }

  int _due(Map r) => r['name'].toString().isEmpty
      ? 0
      : (r['rent'] as int) + (((r['curr'] as int) - (r['prev'] as int)).clamp(0, 99999) * rate);

  void _newMonth() {
    setState(() {
      for (var r in rooms) {
        r['prev'] = r['curr'];
        r['paid'] = 0;
      }
    });
    _save();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('New month started: Meters carried forward, Paid reset to ₹0')),
    );
  }

  void _editRoom(int idx) {
    final r = rooms[idx];
    final name = TextEditingController(text: r['name']);
    final rent = TextEditingController(text: '${r['rent']}');
    final prev = TextEditingController(text: '${r['prev']}');
    final curr = TextEditingController(text: '${r['curr']}');
    final paid = TextEditingController(text: '${r['paid']}');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Room ${r['room']}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Tenant Name (blank = Vacant)')),
              TextField(controller: rent, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly Rent (₹)')),
              TextField(controller: prev, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Previous Meter')),
              TextField(controller: curr, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Current Meter')),
              TextField(controller: paid, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Paid Amount (₹)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                r['name'] = name.text.trim();
                r['rent'] = int.tryParse(rent.text) ?? 0;
                r['prev'] = int.tryParse(prev.text) ?? 0;
                r['curr'] = int.tryParse(curr.text) ?? 0;
                r['paid'] = r['name'].isEmpty ? 0 : (int.tryParse(paid.text) ?? 0);
              });
              _save();
              Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    int totalDue = 0, totalPaid = 0;
    for (var r in rooms) {
      totalDue += _due(r);
      totalPaid += (r['paid'] as int);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Rent Book  •  Due: ₹${totalDue - totalPaid}'),
        actions: [
          TextButton(
            onPressed: _newMonth,
            child: const Text('New Month', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: ListView.separated(
        itemCount: rooms.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (ctx, i) {
          final r = rooms[i];
          final vacant = r['name'].toString().isEmpty;
          final due = _due(r);
          final bal = due - (r['paid'] as int);

          return ListTile(
            onTap: () => _editRoom(i),
            leading: CircleAvatar(child: Text(r['room'], style: const TextStyle(fontSize: 12))),
            title: Text(vacant ? 'Vacant' : r['name'],
                style: TextStyle(fontWeight: FontWeight.bold, color: vacant ? Colors.grey : Colors.black)),
            subtitle: vacant
                ? Text('Rent: ₹${r['rent']}')
                : Text('Rent ₹${r['rent']} + ${(r['curr'] - r['prev']).clamp(0, 99999)}u  |  Total: ₹$due'),
            trailing: vacant
                ? null
                : Text(
                    bal > 0 ? 'Due ₹$bal' : 'Paid',
                    style: TextStyle(fontWeight: FontWeight.bold, color: bal > 0 ? Colors.red : Colors.green),
                  ),
          );
        },
      ),
    );
  }
}
