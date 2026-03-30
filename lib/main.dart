// ============================================================
// BLOOD DONOR LOCATOR APP - main.dart (Cross-Platform + Phone)
// ============================================================
// Works on: Android, iOS, Windows, macOS, Linux, Chrome/Web
//
// REQUIRED PACKAGES (pubspec.yaml):
//
// dependencies:
//   flutter:
//     sdk: flutter
//   cupertino_icons: ^1.0.8
//   hive: ^2.2.3
//   hive_flutter: ^1.1.0
//   url_launcher: ^6.3.0       ← NEW: opens phone dialer
//
// Also add to android/app/src/main/AndroidManifest.xml
// inside <manifest> tag (for Android call support):
//   <uses-permission android:name="android.permission.CALL_PHONE"/>
//   <queries>
//     <intent>
//       <action android:name="android.intent.action.DIAL"/>
//       <data android:scheme="tel"/>
//     </intent>
//   </queries>
//
// Run: flutter pub get
// ============================================================

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';

// ─────────────────────────────────────────────
// CONSTANTS
// ─────────────────────────────────────────────
const String _usersBoxName = 'users_box';

// ─────────────────────────────────────────────
// ENTRY POINT
// ─────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox<Map>(_usersBoxName);
  await DatabaseHelper.instance.seedIfEmpty();
  runApp(const BloodDonorApp());
}

// ============================================================
// UTILITY: Launch Phone Dialer
// ============================================================
// Opens the native phone dialer with the given number pre-filled.
// Works on Android, iOS. On Windows/Web it opens the tel: URI handler.
Future<void> launchDialer(String phoneNumber) async {
  // Strip spaces/dashes for a clean tel: URI
  final cleaned = phoneNumber.replaceAll(RegExp(r'[\s\-()]'), '');
  final uri = Uri(scheme: 'tel', path: cleaned);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  }
}

// ============================================================
// DATABASE LAYER  (Hive — works on ALL platforms)
// ============================================================
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  Box<Map> get _box => Hive.box<Map>(_usersBoxName);

  // ── Seed Data (first run) ──────────────────────────────────
  Future<void> seedIfEmpty() async {
    if (_box.isNotEmpty) return;

    final now = DateTime.now();
    final dummyUsers = [
      {
        'name': 'Arjun Sharma',
        'age': 24,
        'blood_group': 'A+',
        'location': 'Raipur',
        'phone': '9876543210',                          // ← phone added
        'last_donated': now.subtract(const Duration(days: 120)).toIso8601String(),
      },
      {
        'name': 'Priya Patel',
        'age': 29,
        'blood_group': 'O+',
        'location': 'Raipur',
        'phone': '9988776655',
        'last_donated': now.subtract(const Duration(days: 45)).toIso8601String(),
      },
      {
        'name': 'Ravi Kumar',
        'age': 35,
        'blood_group': 'B+',
        'location': 'Bilaspur',
        'phone': '8765432109',
        'last_donated': null,
      },
      {
        'name': 'Sunita Verma',
        'age': 22,
        'blood_group': 'AB+',
        'location': 'Raipur',
        'phone': '7654321098',
        'last_donated': now.subtract(const Duration(days: 200)).toIso8601String(),
      },
      {
        'name': 'Mohit Singh',
        'age': 31,
        'blood_group': 'O-',
        'location': 'Durg',
        'phone': '9123456780',
        'last_donated': now.subtract(const Duration(days: 95)).toIso8601String(),
      },
      {
        'name': 'Anita Das',
        'age': 27,
        'blood_group': 'A-',
        'location': 'Raipur',
        'phone': '9000011111',
        'last_donated': null,
      },
      {
        'name': 'Kiran Yadav',
        'age': 40,
        'blood_group': 'B-',
        'location': 'Bilaspur',
        'phone': '8888877777',
        'last_donated': now.subtract(const Duration(days: 365)).toIso8601String(),
      },
    ];

    for (final user in dummyUsers) {
      await _box.add(Map<String, dynamic>.from(user));
    }
  }

  // ── CRUD: Insert ───────────────────────────────────────────
  Future<int> insertUser(Map<String, dynamic> user) async {
    return await _box.add(Map<String, dynamic>.from(user));
  }

  // ── CRUD: Fetch All ────────────────────────────────────────
  List<Map<String, dynamic>> fetchAllUsers() {
    return _box.keys.map((key) {
      final record = Map<String, dynamic>.from(_box.get(key) as Map);
      record['id'] = key;
      return record;
    }).toList();
  }

  // ── CRUD: Delete ───────────────────────────────────────────
  Future<void> deleteUser(int key) async => await _box.delete(key);

  // ── CRUD: Update Last Donation Date ───────────────────────
  Future<void> updateLastDonated(int key, String isoDate) async {
    final record = Map<String, dynamic>.from(_box.get(key) as Map);
    record['last_donated'] = isoDate;
    await _box.put(key, record);
  }

  // ── Search: by location & blood group ─────────────────────
  List<Map<String, dynamic>> searchDonors({
    required String location,
    required String bloodGroup,
  }) {
    return _box.keys.where((key) {
      final r = _box.get(key) as Map;
      return r['location'].toString().toLowerCase() == location.toLowerCase() &&
          r['blood_group'] == bloodGroup;
    }).map((key) {
      final record = Map<String, dynamic>.from(_box.get(key) as Map);
      record['id'] = key;
      return record;
    }).toList();
  }
}

// ============================================================
// DATA MODEL
// ============================================================
class UserModel {
  final int? id;
  final String name;
  final int age;
  final String bloodGroup;
  final String location;
  final String phone;           // ← NEW field
  final DateTime? lastDonated;

  UserModel({
    this.id,
    required this.name,
    required this.age,
    required this.bloodGroup,
    required this.location,
    required this.phone,
    this.lastDonated,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      age: map['age'] as int,
      bloodGroup: map['blood_group'] as String,
      location: map['location'] as String,
      phone: (map['phone'] ?? '') as String,           // ← safe fallback
      lastDonated: map['last_donated'] != null
          ? DateTime.tryParse(map['last_donated'] as String)
          : null,
    );
  }

  // Eligibility: 90-day gap required
  bool get isEligible {
    if (lastDonated == null) return true;
    return DateTime.now().difference(lastDonated!).inDays >= 90;
  }

  int? get daysSinceLastDonation {
    if (lastDonated == null) return null;
    return DateTime.now().difference(lastDonated!).inDays;
  }

  // Priority: more days since donation + younger = higher score
  double get priorityScore {
    final days = daysSinceLastDonation ?? 9999;
    final ageBonus = max(0, 40 - age) * 0.5;
    return days + ageBonus;
  }

  String get lastDonatedLabel {
    if (lastDonated == null) return 'Never donated';
    final days = daysSinceLastDonation!;
    if (days == 0) return 'Donated today';
    if (days == 1) return '1 day ago';
    return '$days days ago';
  }
}

// ============================================================
// GLOBAL SESSION
// ============================================================
class AppSession {
  static int? currentUserId;
}

// ============================================================
// APP ROOT
// ============================================================
class BloodDonorApp extends StatelessWidget {
  const BloodDonorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blood Donor Locator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD32F2F),
          primary: const Color(0xFFD32F2F),
          secondary: const Color(0xFFFF7043),
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFD32F2F),
          foregroundColor: Colors.white,
          elevation: 2,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFD32F2F),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFD32F2F), width: 2),
          ),
          prefixIconColor: const Color(0xFFD32F2F),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}

// ============================================================
// LOGIN SCREEN
// ============================================================
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();          // ← NEW
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() { _loading = true; _error = null; });

    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Please enter both your name and mobile number.';
      });
      return;
    }

    // Match by name AND phone together for security
    final users = DatabaseHelper.instance.fetchAllUsers();
    final match = users.where((u) =>
        u['name'].toString().toLowerCase() == name.toLowerCase() &&
        u['phone'].toString() == phone);

    if (match.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'No account found. Check your details or register first.';
      });
      return;
    }

    AppSession.currentUserId = match.first['id'] as int;
    if (!mounted) return;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFD32F2F), Color(0xFFFF7043)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Card(
              elevation: 10,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Logo ──────────────────────────────
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD32F2F).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.bloodtype,
                          color: Color(0xFFD32F2F), size: 52),
                    ),
                    const SizedBox(height: 18),
                    const Text('Blood Donor Locator',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFD32F2F))),
                    const Text('Saving lives, one drop at a time',
                        style: TextStyle(color: Colors.grey, fontSize: 13)),
                    const SizedBox(height: 28),

                    // ── Name field ────────────────────────
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Your Name',
                        prefixIcon: Icon(Icons.person),
                        hintText: 'Enter your registered name',
                      ),
                    ),
                    const SizedBox(height: 14),

                    // ── Phone field ───────────────────────
                    TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Mobile Number',
                        prefixIcon: Icon(Icons.phone),
                        hintText: 'Enter your registered mobile number',
                      ),
                    ),

                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!,
                          style: const TextStyle(
                              color: Color(0xFFD32F2F), fontSize: 13)),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _login,
                        child: _loading
                            ? const SizedBox(
                                height: 20, width: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2))
                            : const Text('Login',
                                style: TextStyle(fontSize: 16)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => Navigator.push(context,
                          MaterialPageRoute(
                              builder: (_) => const RegisterScreen())),
                      child: const Text("Don't have an account? Register"),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// REGISTER SCREEN
// ============================================================
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();          // ← NEW
  String _selectedBloodGroup = 'A+';
  bool _loading = false;

  final List<String> _bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final newUser = {
      'name': _nameCtrl.text.trim(),
      'age': int.parse(_ageCtrl.text.trim()),
      'blood_group': _selectedBloodGroup,
      'location': _locationCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),                // ← phone saved to DB
      'last_donated': null,
    };

    final key = await DatabaseHelper.instance.insertUser(newUser);
    AppSession.currentUserId = key;

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('✅ Account created & saved to database!'),
          backgroundColor: Colors.green),
    );
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Header card ───────────────────────────
              Card(
                color: const Color(0xFFD32F2F).withOpacity(0.07),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(children: [
                    Icon(Icons.volunteer_activism,
                        color: Color(0xFFD32F2F), size: 40),
                    SizedBox(height: 8),
                    Text('Become a Blood Donor',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFD32F2F))),
                    Text('Your info is saved locally & securely',
                        style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ]),
                ),
              ),
              const SizedBox(height: 20),

              // ── Full Name ─────────────────────────────
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person)),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Name is required'
                    : null,
              ),
              const SizedBox(height: 14),

              // ── Age ───────────────────────────────────
              TextFormField(
                controller: _ageCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Age', prefixIcon: Icon(Icons.cake)),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null) return 'Enter a valid age';
                  if (n < 18 || n > 65) return 'Age must be between 18–65';
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // ── Blood Group ───────────────────────────
              DropdownButtonFormField<String>(
                value: _selectedBloodGroup,
                decoration: const InputDecoration(
                    labelText: 'Blood Group',
                    prefixIcon: Icon(Icons.bloodtype)),
                items: _bloodGroups
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (v) => setState(() => _selectedBloodGroup = v!),
              ),
              const SizedBox(height: 14),

              // ── Location ──────────────────────────────
              TextFormField(
                controller: _locationCtrl,
                decoration: const InputDecoration(
                    labelText: 'City / Location',
                    prefixIcon: Icon(Icons.location_on)),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Location is required'
                    : null,
              ),
              const SizedBox(height: 14),

              // ── Mobile Number ─────────────────────────
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: const InputDecoration(
                    labelText: 'Mobile Number',
                    prefixIcon: Icon(Icons.phone),
                    hintText: '10-digit mobile number',
                    counterText: ''),    // hide counter
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Mobile number is required';
                  }
                  if (!RegExp(r'^\d{10}$').hasMatch(v.trim())) {
                    return 'Enter a valid 10-digit mobile number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // ── Submit ────────────────────────────────
              ElevatedButton.icon(
                onPressed: _loading ? null : _register,
                icon: _loading
                    ? const SizedBox(
                        height: 18, width: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.app_registration),
                label: const Text('Register & Save to Database',
                    style: TextStyle(fontSize: 15)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HOME SCREEN
// ============================================================
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _locationCtrl = TextEditingController();
  String _selectedBloodGroup = 'O+';
  List<UserModel> _results = [];
  bool _searched = false;
  bool _loading = false;
  UserModel? _currentUser;

  final List<String> _bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];

  final List<Map<String, String>> _hospitals = [
    {'name': 'City Blood Bank – Raipur', 'location': 'Raipur', 'phone': '07712345678'},
    {'name': 'Apollo Hospital – Raipur', 'location': 'Raipur', 'phone': '07719876543'},
    {'name': 'District Hospital – Bilaspur', 'location': 'Bilaspur', 'phone': '07752123456'},
    {'name': 'Red Cross Blood Center – Durg', 'location': 'Durg', 'phone': '07882234567'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrentUser();
  }

  void _loadCurrentUser() {
    if (AppSession.currentUserId == null) return;
    final all = DatabaseHelper.instance.fetchAllUsers();
    final row = all.where((u) => u['id'] == AppSession.currentUserId);
    if (row.isNotEmpty) {
      setState(() => _currentUser = UserModel.fromMap(row.first));
    }
  }

  // ── Search ─────────────────────────────────────────────────
  void _search() {
    final loc = _locationCtrl.text.trim();
    if (loc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a location to search.')));
      return;
    }
    setState(() { _loading = true; _searched = true; });

    final rows = DatabaseHelper.instance
        .searchDonors(location: loc, bloodGroup: _selectedBloodGroup);
    final donors = rows.map(UserModel.fromMap).toList();

    // Eligibility filter
    final eligible = donors.where((d) => d.isEligible).toList();

    // Priority sort
    eligible.sort((a, b) => b.priorityScore.compareTo(a.priorityScore));

    setState(() { _results = eligible; _loading = false; });
  }

  // ── Mark as Donated ────────────────────────────────────────
  Future<void> _markAsDonated(UserModel user) async {
    await DatabaseHelper.instance
        .updateLastDonated(user.id!, DateTime.now().toIso8601String());
    _search();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${user.name} marked as donated today ✅')));
    if (user.id == AppSession.currentUserId) _loadCurrentUser();
  }

  void _logout() {
    AppSession.currentUserId = null;
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  Future<void> _deleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Account'),
        content:
            const Text('This will permanently remove your account. Continue?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm == true && AppSession.currentUserId != null) {
      await DatabaseHelper.instance.deleteUser(AppSession.currentUserId!);
      AppSession.currentUserId = null;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Account deleted from database.'),
            backgroundColor: Colors.red),
      );
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  List<Map<String, String>> get _matchingHospitals {
    final loc = _locationCtrl.text.trim().toLowerCase();
    return _hospitals
        .where((h) => h['location']!.toLowerCase() == loc)
        .toList();
  }

  // ── "More Info" Bottom Sheet ───────────────────────────────
  // Shows full donor details + a prominent CALL button
  void _showDonorInfo(UserModel donor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Drag handle ───────────────────────────
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),

            // ── Avatar + Name ─────────────────────────
            CircleAvatar(
              radius: 36,
              backgroundColor: const Color(0xFFD32F2F).withOpacity(0.12),
              child: Text(
                donor.bloodGroup,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFD32F2F)),
              ),
            ),
            const SizedBox(height: 12),
            Text(donor.name,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: donor.isEligible
                    ? Colors.green.withOpacity(0.12)
                    : Colors.orange.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                donor.isEligible ? '✅ Available to donate' : '⏳ Not eligible yet',
                style: TextStyle(
                    color: donor.isEligible ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.bold,
                    fontSize: 13),
              ),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),

            // ── Detail rows ───────────────────────────
            _infoRow(Icons.bloodtype, 'Blood Group', donor.bloodGroup,
                const Color(0xFFD32F2F)),
            _infoRow(Icons.cake, 'Age', '${donor.age} years', Colors.purple),
            _infoRow(Icons.location_on, 'Location', donor.location,
                Colors.teal),
            _infoRow(Icons.history, 'Last Donated', donor.lastDonatedLabel,
                Colors.indigo),

            // ── Phone row ─────────────────────────────
            _infoRow(Icons.phone, 'Mobile', donor.phone, Colors.green),
            const SizedBox(height: 24),

            // ── Action Buttons ────────────────────────
            Row(
              children: [
                // CALL button – opens phone dialer
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: donor.phone.isNotEmpty
                        ? () => launchDialer(donor.phone)
                        : null,
                    icon: const Icon(Icons.call, size: 20),
                    label: const Text('Call Donor',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                // Mark as Donated button
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD32F2F),
                      side: const BorderSide(color: Color(0xFFD32F2F)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _markAsDonated(donor);
                    },
                    icon: const Icon(Icons.bloodtype, size: 18),
                    label: const Text('Mark Donated',
                        style: TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Helper: info row inside bottom sheet ──────────────────
  Widget _infoRow(
      IconData icon, String label, String value, Color iconColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      color: Colors.grey, fontSize: 11)),
              Text(value,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blood Donor Locator'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.account_circle, color: Colors.white),
            onSelected: (v) {
              if (v == 'profile') _showProfile();
              if (v == 'logout') _logout();
              if (v == 'delete') _deleteAccount();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                  value: 'profile', child: Text('👤  My Profile')),
              const PopupMenuItem(
                  value: 'logout', child: Text('🚪  Logout')),
              const PopupMenuItem(
                  value: 'delete',
                  child: Text('🗑️  Delete Account',
                      style: TextStyle(color: Colors.red))),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search Panel ──────────────────────────────────
          Container(
            color: const Color(0xFFD32F2F).withOpacity(0.05),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _locationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Enter City / Location',
                    prefixIcon: Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _selectedBloodGroup,
                  decoration: const InputDecoration(
                    labelText: 'Blood Group',
                    prefixIcon: Icon(Icons.bloodtype),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: _bloodGroups
                      .map((g) =>
                          DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _selectedBloodGroup = v!),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: _loading ? null : _search,
                  icon: _loading
                      ? const SizedBox(
                          height: 18, width: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.search),
                  label: const Text('Find Donors & Hospitals',
                      style: TextStyle(fontSize: 15)),
                ),
              ],
            ),
          ),

          // ── Results ───────────────────────────────────────
          Expanded(
            child: !_searched
                ? _buildWelcomeBanner()
                : _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _buildResults(),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeBanner() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.favorite_border,
              size: 80,
              color: const Color(0xFFD32F2F).withOpacity(0.3)),
          const SizedBox(height: 16),
          Text(
            _currentUser != null
                ? 'Welcome, ${_currentUser!.name} 👋'
                : 'Welcome!',
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Search for blood donors by city & group.',
              style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildResults() {
    final hospitals = _matchingHospitals;
    if (_results.isEmpty && hospitals.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off,
                size: 60, color: Colors.grey.withOpacity(0.5)),
            const SizedBox(height: 12),
            const Text('No eligible donors found.',
                style: TextStyle(fontSize: 16, color: Colors.grey)),
            const Text('Try a different location or blood group.',
                style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        if (_results.isNotEmpty) ...[
          _sectionHeader(
              '🩸 Eligible Donors (${_results.length})',
              'Tap "More Info" to connect'),
          ..._results.map((d) => _donorCard(d)),
        ],
        if (_results.isEmpty && _searched) ...[
          _sectionHeader('🩸 Donors', ''),
          const Card(
            color: Color(0xFFFFF3E0),
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                '⚠️ All matching donors donated within 90 days and are ineligible.',
                style: TextStyle(color: Color(0xFFE65100)),
              ),
            ),
          ),
        ],
        if (hospitals.isNotEmpty) ...[
          const SizedBox(height: 12),
          _sectionHeader('🏥 Nearby Hospitals / Blood Banks', ''),
          ...hospitals.map((h) => _hospitalCard(h)),
        ],
      ],
    );
  }

  Widget _sectionHeader(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15)),
          if (subtitle.isNotEmpty)
            Text(subtitle,
                style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  // ── Donor Card ─────────────────────────────────────────────
  Widget _donorCard(UserModel donor) {
    final isMe = donor.id == AppSession.currentUserId;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header row ──────────────────────────────
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFD32F2F),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(donor.bloodGroup,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  donor.name + (isMe ? ' (You)' : ''),
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text('Available',
                    style: TextStyle(
                        color: Colors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ]),
            const SizedBox(height: 10),

            // ── Age & location ──────────────────────────
            Row(children: [
              const Icon(Icons.cake, size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Text('Age: ${donor.age}',
                  style: const TextStyle(color: Colors.grey)),
              const SizedBox(width: 16),
              const Icon(Icons.location_on, size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Text(donor.location,
                  style: const TextStyle(color: Colors.grey)),
            ]),
            const SizedBox(height: 6),

            // ── Last donated ────────────────────────────
            Row(children: [
              const Icon(Icons.history, size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Text('Last donated: ${donor.lastDonatedLabel}',
                  style: const TextStyle(color: Colors.grey, fontSize: 13)),
            ]),
            const SizedBox(height: 6),

            // ── Phone preview ───────────────────────────
            Row(children: [
              const Icon(Icons.phone, size: 16, color: Colors.green),
              const SizedBox(width: 4),
              Text(
                donor.phone.isNotEmpty ? donor.phone : 'N/A',
                style: const TextStyle(
                    color: Colors.green,
                    fontSize: 13,
                    fontWeight: FontWeight.w500),
              ),
            ]),
            const SizedBox(height: 12),

            // ── Action buttons ──────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // Quick Call button
                if (donor.phone.isNotEmpty)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.green,
                      side: const BorderSide(color: Colors.green),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                    ),
                    onPressed: () => launchDialer(donor.phone),
                    icon: const Icon(Icons.call, size: 15),
                    label: const Text('Call',
                        style: TextStyle(fontSize: 12)),
                  ),
                const SizedBox(width: 8),
                // More Info button → opens bottom sheet
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD32F2F),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    elevation: 0,
                  ),
                  onPressed: () => _showDonorInfo(donor),
                  icon: const Icon(Icons.info_outline, size: 15),
                  label: const Text('More Info',
                      style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Hospital Card (with call button) ──────────────────────
  Widget _hospitalCard(Map<String, String> hospital) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: const Color(0xFFE3F2FD),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.blue.withOpacity(0.2),
              child: const Icon(Icons.local_hospital, color: Colors.blue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(hospital['name']!,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 3),
                  Row(children: [
                    const Icon(Icons.location_on,
                        size: 13, color: Colors.blue),
                    const SizedBox(width: 3),
                    Text(hospital['location']!,
                        style: const TextStyle(
                            color: Colors.grey, fontSize: 12)),
                    const SizedBox(width: 8),
                    const Icon(Icons.phone, size: 13, color: Colors.green),
                    const SizedBox(width: 3),
                    Text(hospital['phone'] ?? '',
                        style: const TextStyle(
                            color: Colors.green, fontSize: 12)),
                  ]),
                ],
              ),
            ),
            // Call hospital button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: hospital['phone'] != null && hospital['phone']!.isNotEmpty
                  ? () => launchDialer(hospital['phone']!)
                  : null,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.call, size: 14),
                  SizedBox(width: 4),
                  Text('Call', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── My Profile Dialog ──────────────────────────────────────
  void _showProfile() {
    if (_currentUser == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('My Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.account_circle,
                size: 60, color: Color(0xFFD32F2F)),
            const SizedBox(height: 10),
            _profileRow('Name', _currentUser!.name),
            _profileRow('Age', '${_currentUser!.age}'),
            _profileRow('Blood Group', _currentUser!.bloodGroup),
            _profileRow('Location', _currentUser!.location),
            // ── Phone shown in profile ─────────────────
            _profileRow('Mobile', _currentUser!.phone.isNotEmpty
                ? _currentUser!.phone
                : 'N/A'),
            _profileRow('Last Donated', _currentUser!.lastDonatedLabel),
            _profileRow(
                'Eligibility',
                _currentUser!.isEligible
                    ? '✅ Eligible to donate'
                    : '⏳ Not eligible yet'),
          ],
        ),
        actions: [
          // Call myself (useful for testing dialer)
          if (_currentUser!.phone.isNotEmpty)
            TextButton.icon(
              onPressed: () => launchDialer(_currentUser!.phone),
              icon: const Icon(Icons.call, color: Colors.green),
              label: const Text('Call',
                  style: TextStyle(color: Colors.green)),
            ),
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _profileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  color: Colors.grey, fontWeight: FontWeight.w500)),
          Text(value,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
// ============================================================
// END OF main.dart
// ============================================================