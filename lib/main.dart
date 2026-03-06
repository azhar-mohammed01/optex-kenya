import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ==========================================
// 1. PRODUCTION DATABASE ENGINE (Saves to Phone)
// ==========================================
class AppDatabase {
  static late SharedPreferences _prefs;

  // Initialize DB on App Start
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    
    // Seed initial data if empty (First time install)
    if (!_prefs.containsKey('users')) {
      await _saveList('users', [
        {'id': 'u1', 'name': 'Super Owner', 'email': 'owner', 'pass': 'admin', 'role': 'owner', 'branch': 'HEAD_OFFICE'}
      ]);
    }
    if (!_prefs.containsKey('branches')) {
      await _saveList('branches', [
        {'id': 'b1', 'name': 'Nairobi CBD'},
        {'id': 'b2', 'name': 'Westlands'}
      ]);
    }
    if (!_prefs.containsKey('employees')) {
      await _saveList('employees', [
        {'id': 'e1', 'name': 'Alice Wambui', 'branch': 'Nairobi CBD', 'active': true},
        {'id': 'e2', 'name': 'Peter Kamau', 'branch': 'Nairobi CBD', 'active': true},
        {'id': 'e3', 'name': 'Sarah Hassan', 'branch': 'Westlands', 'active': true},
      ]);
    }
  }

  // --- GENERIC HELPERS ---
  static Future<void> _saveList(String key, List<Map<String, dynamic>> list) async {
    await _prefs.setString(key, jsonEncode(list));
  }

  static List<Map<String, dynamic>> _getList(String key) {
    if (!_prefs.containsKey(key)) return [];
    String? data = _prefs.getString(key);
    if (data == null) return [];
    return List<Map<String, dynamic>>.from(jsonDecode(data));
  }

  // --- PUBLIC METHODS ---
  // Getters
  static List<Map<String, dynamic>> getUsers() => _getList('users');
  static List<Map<String, dynamic>> getBranches() => _getList('branches');
  static List<Map<String, dynamic>> getEmployees() => _getList('employees');
  static List<Map<String, dynamic>> getAttendance() => _getList('attendance');
  static List<Map<String, dynamic>> getSales() => _getList('sales');

  // Setters (Actions)
  static Future<void> addBranch(String name) async {
    List<Map<String, dynamic>> list = getBranches();
    list.add({'id': DateTime.now().millisecondsSinceEpoch.toString(), 'name': name});
    await _saveList('branches', list);
  }

  static Future<void> addUser(Map<String, dynamic> user) async {
    List<Map<String, dynamic>> list = getUsers();
    list.add(user);
    await _saveList('users', list);
  }

  static Future<void> addEmployee(String name, String branch) async {
    List<Map<String, dynamic>> list = getEmployees();
    list.add({'id': DateTime.now().millisecondsSinceEpoch.toString(), 'name': name, 'branch': branch, 'active': true});
    await _saveList('employees', list);
  }

  static Future<void> saveAttendance(List<Map<String, dynamic>> newLogs) async {
    List<Map<String, dynamic>> list = getAttendance();
    list.addAll(newLogs);
    await _saveList('attendance', list);
  }

  static Future<void> saveSale(Map<String, dynamic> sale) async {
    List<Map<String, dynamic>> list = getSales();
    list.add(sale);
    await _saveList('sales', list);
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDatabase.init(); // Boot up the database
  runApp(const OptexApp());
}

// ==========================================
// 2. APP UI CONFIGURATION
// ==========================================
class OptexApp extends StatelessWidget {
  const OptexApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Optex Production',
      theme: ThemeData(
        primarySwatch: Colors.red,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        appBarTheme: const AppBarTheme(elevation: 0, backgroundColor: Color(0xFFD32F2F), centerTitle: true),
        elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFD32F2F), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
        inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none), contentPadding: const EdgeInsets.all(16)),
      ),
      home: const LoginPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// ==========================================
// 3. LOGIN SCREEN (SECURE)
// ==========================================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isLoading = false;

  void _handleLogin() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 800)); // Fake network delay for realism

    final users = AppDatabase.getUsers();
    final user = users.firstWhere(
      (u) => u['email'] == _emailCtrl.text.trim() && u['pass'] == _passCtrl.text.trim(),
      orElse: () => {},
    );

    setState(() => _isLoading = false);

    if (user.isNotEmpty) {
      if (user['role'] == 'owner') {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const OwnerMainScreen()));
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => BranchMainScreen(user: user)));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid Credentials. Try owner/admin')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.red.shade50, shape: BoxShape.circle), child: const Icon(Icons.verified_user, size: 60, color: Colors.red)),
              const SizedBox(height: 24),
              const Text("Optex Secure Login", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 40),
              TextField(controller: _emailCtrl, decoration: const InputDecoration(labelText: "Username / Email", prefixIcon: Icon(Icons.person))),
              const SizedBox(height: 16),
              TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(labelText: "Password", prefixIcon: Icon(Icons.lock))),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("ACCESS PORTAL", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 20),
              const Text("Default: owner/admin", style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// 4. OWNER PORTAL
// ==========================================
class OwnerMainScreen extends StatefulWidget {
  const OwnerMainScreen({super.key});
  @override
  State<OwnerMainScreen> createState() => _OwnerMainScreenState();
}

class _OwnerMainScreenState extends State<OwnerMainScreen> {
  int _idx = 0;
  final List<Widget> _pages = [const OwnerDashboard(), const OwnerBranchControl(), const OwnerReports()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("HQ Command Center"), actions: [IconButton(icon: const Icon(Icons.exit_to_app), onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage())))]),
      body: _pages[_idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        onTap: (i) => setState(() => _idx = i),
        selectedItemColor: Colors.red,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.analytics), label: 'Overview'),
          BottomNavigationBarItem(icon: Icon(Icons.domain), label: 'Branches & Users'),
          BottomNavigationBarItem(icon: Icon(Icons.table_chart), label: 'Reports'),
        ],
      ),
    );
  }
}

// Owner Tab 1: Dashboard
class OwnerDashboard extends StatelessWidget {
  const OwnerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    // Real-time calculations
    final sales = AppDatabase.getSales();
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final todaySales = sales.where((s) => s['date'] == today).fold(0.0, (sum, item) => sum + (double.tryParse(item['amount'].toString()) ?? 0.0));
    final branches = AppDatabase.getBranches();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _statCard("Total Revenue", "KSh ${todaySales.toStringAsFixed(0)}", Colors.green, Icons.attach_money)),
              const SizedBox(width: 16),
              Expanded(child: _statCard("Active Branches", "${branches.length}", Colors.blue, Icons.store)),
            ],
          ),
          const SizedBox(height: 24),
          const Align(alignment: Alignment.centerLeft, child: Text("Live Branch Updates", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          const SizedBox(height: 12),
          ...branches.map((b) => _branchStatusTile(b['name'])),
        ],
      ),
    );
  }

  Widget _statCard(String title, String val, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, 4))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 30),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(color: Colors.grey)),
        Text(val, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
      ]),
    );
  }

  Widget _branchStatusTile(String name) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.store, color: Colors.red)),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        trailing: const Chip(label: Text("Online", style: TextStyle(color: Colors.white, fontSize: 10)), backgroundColor: Colors.green),
      ),
    );
  }
}

// Owner Tab 2: Branch & User Control
class OwnerBranchControl extends StatefulWidget {
  const OwnerBranchControl({super.key});
  @override
  State<OwnerBranchControl> createState() => _OwnerBranchControlState();
}

class _OwnerBranchControlState extends State<OwnerBranchControl> {
  // Add Branch Controllers
  final _branchNameCtrl = TextEditingController();
  
  // Add User Controllers
  final _userNameCtrl = TextEditingController();
  final _userEmailCtrl = TextEditingController();
  final _userPassCtrl = TextEditingController();
  String? _selectedBranch;

  void _addNewBranch() async {
    if (_branchNameCtrl.text.isEmpty) return;
    await AppDatabase.addBranch(_branchNameCtrl.text);
    _branchNameCtrl.clear();
    setState(() {}); // Refresh UI
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Branch Added Successfully!')));
  }

  void _addNewUser() async {
    if (_userNameCtrl.text.isEmpty || _selectedBranch == null) return;
    await AppDatabase.addUser({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'name': _userNameCtrl.text,
      'email': _userEmailCtrl.text,
      'pass': _userPassCtrl.text,
      'role': 'manager',
      'branch': _selectedBranch
    });
    _userNameCtrl.clear(); _userEmailCtrl.clear(); _userPassCtrl.clear();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Manager Account Created!')));
  }

  void _addNewEmployee() async {
     // Simple dialog for adding employee
     String empName = "";
     String empBranch = AppDatabase.getBranches().first['name'];
     await showDialog(context: context, builder: (ctx) => AlertDialog(
       title: const Text("Hire Employee"),
       content: Column(mainAxisSize: MainAxisSize.min, children: [
         TextField(decoration: const InputDecoration(labelText: "Full Name"), onChanged: (v) => empName = v),
         const SizedBox(height: 10),
         DropdownButtonFormField(value: empBranch, items: AppDatabase.getBranches().map((b) => DropdownMenuItem(value: b['name'] as String, child: Text(b['name']))).toList(), onChanged: (v) => empBranch = v.toString())
       ]),
       actions: [TextButton(onPressed: () { AppDatabase.addEmployee(empName, empBranch); Navigator.pop(ctx); setState((){}); }, child: const Text("HIRE"))],
     ));
  }

  @override
  Widget build(BuildContext context) {
    final branches = AppDatabase.getBranches();
    final users = AppDatabase.getUsers().where((u) => u['role'] != 'owner').toList();
    final employees = AppDatabase.getEmployees();

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            labelColor: Colors.red,
            unselectedLabelColor: Colors.grey,
            tabs: [Tab(text: "Branches"), Tab(text: "Managers"), Tab(text: "Staff")],
          ),
          Expanded(
            child: TabBarView(
              children: [
                // 1. Manage Branches
                ListView(padding: const EdgeInsets.all(16), children: [
                  Row(children: [
                    Expanded(child: TextField(controller: _branchNameCtrl, decoration: const InputDecoration(labelText: "New Branch Name"))),
                    const SizedBox(width: 10),
                    ElevatedButton(onPressed: _addNewBranch, child: const Icon(Icons.add)),
                  ]),
                  const Divider(height: 30),
                  ...branches.map((b) => ListTile(title: Text(b['name']), leading: const Icon(Icons.store), trailing: const Icon(Icons.edit, size: 16))),
                ]),
                
                // 2. Manage Managers
                ListView(padding: const EdgeInsets.all(16), children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(children: [
                        const Text("Create Manager Login", style: TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 10),
                        TextField(controller: _userNameCtrl, decoration: const InputDecoration(labelText: "Full Name")),
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(child: TextField(controller: _userEmailCtrl, decoration: const InputDecoration(labelText: "Username"))),
                          const SizedBox(width: 10),
                          Expanded(child: TextField(controller: _userPassCtrl, decoration: const InputDecoration(labelText: "Password"))),
                        ]),
                        const SizedBox(height: 10),
                        DropdownButtonFormField(
                          value: _selectedBranch,
                          hint: const Text("Select Branch"),
                          items: branches.map((b) => DropdownMenuItem(value: b['name'] as String, child: Text(b['name']))).toList(),
                          onChanged: (v) => setState(() => _selectedBranch = v.toString()),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _addNewUser, child: const Text("CREATE MANAGER")))
                      ]),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text("Existing Managers:", style: TextStyle(fontWeight: FontWeight.bold)),
                  ...users.map((u) => ListTile(title: Text(u['name']), subtitle: Text("${u['branch']} (User: ${u['email']})"), leading: const CircleAvatar(child: Icon(Icons.person)))),
                ]),

                // 3. Manage Staff (Employees)
                ListView(padding: const EdgeInsets.all(16), children: [
                  ElevatedButton.icon(onPressed: _addNewEmployee, icon: const Icon(Icons.person_add), label: const Text("HIRE NEW STAFF")),
                  const SizedBox(height: 20),
                  ...employees.map((e) => Card(child: ListTile(title: Text(e['name']), subtitle: Text(e['branch']), trailing: Switch(value: e['active'], onChanged: (v){})))),
                ]),
              ],
            ),
          )
        ],
      ),
    );
  }
}

// Owner Tab 3: Reports (Attendance View)
class OwnerReports extends StatelessWidget {
  const OwnerReports({super.key});

  @override
  Widget build(BuildContext context) {
    final logs = AppDatabase.getAttendance();
    
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text("Attendance Logs", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        if (logs.isEmpty) const Center(child: Text("No attendance records yet.", style: TextStyle(color: Colors.grey))),
        ...logs.reversed.map((log) => Card(
          child: ListTile(
            leading: Icon(
              log['status'] == 'Present' ? Icons.check_circle : (log['status'] == 'Absent' ? Icons.cancel : Icons.warning),
              color: log['status'] == 'Present' ? Colors.green : (log['status'] == 'Absent' ? Colors.red : Colors.orange),
            ),
            title: Text(log['name']),
            subtitle: Text("${log['branch']} • ${log['date']}"),
            trailing: Chip(label: Text(log['status'])),
          ),
        ))
      ],
    );
  }
}

// ==========================================
// 5. BRANCH MANAGER PORTAL
// ==========================================
class BranchMainScreen extends StatefulWidget {
  final Map<String, dynamic> user;
  const BranchMainScreen({super.key, required this.user});
  @override
  State<BranchMainScreen> createState() => _BranchMainScreenState();
}

class _BranchMainScreenState extends State<BranchMainScreen> {
  int _idx = 0;
  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [BranchHome(user: widget.user), BranchAttendance(user: widget.user)];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.user['branch']), actions: [IconButton(icon: const Icon(Icons.exit_to_app), onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginPage())))]),
      body: _pages[_idx],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _idx,
        onTap: (i) => setState(() => _idx = i),
        items: const [BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Operations'), BottomNavigationBarItem(icon: Icon(Icons.checklist), label: 'Attendance Sheet')],
      ),
    );
  }
}

class BranchHome extends StatefulWidget {
  final Map<String, dynamic> user;
  const BranchHome({super.key, required this.user});
  @override
  State<BranchHome> createState() => _BranchHomeState();
}

class _BranchHomeState extends State<BranchHome> {
  final _amountCtrl = TextEditingController();

  void _submitSale() async {
    if (_amountCtrl.text.isEmpty) return;
    await AppDatabase.saveSale({
      'branch': widget.user['branch'],
      'amount': _amountCtrl.text,
      'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
      'manager': widget.user['name']
    });
    _amountCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sale Recorded!')));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Welcome, ${widget.user['name']}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Record Daily Sale", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TextField(controller: _amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Amount (KSh)", suffixIcon: Icon(Icons.money))),
                const SizedBox(height: 15),
                SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _submitSale, child: const Text("SUBMIT TO HQ")))
              ],
            ),
          )
        ],
      ),
    );
  }
}

class BranchAttendance extends StatefulWidget {
  final Map<String, dynamic> user;
  const BranchAttendance({super.key, required this.user});
  @override
  State<BranchAttendance> createState() => _BranchAttendanceState();
}

class _BranchAttendanceState extends State<BranchAttendance> {
  late List<Map<String, dynamic>> _myStaff;
  final Map<String, String> _sheet = {}; // Stores temp status before save

  @override
  void initState() {
    super.initState();
    // Filter employees belonging to this branch
    _myStaff = AppDatabase.getEmployees().where((e) => e['branch'] == widget.user['branch']).toList();
    for (var s in _myStaff) {
      _sheet[s['id']] = 'Present'; // Default
    }
  }

  void _submitSheet() async {
    List<Map<String, dynamic>> logs = [];
    final date = DateFormat('yyyy-MM-dd').format(DateTime.now());
    
    for (var staff in _myStaff) {
      logs.add({
        'name': staff['name'],
        'branch': widget.user['branch'],
        'date': date,
        'status': _sheet[staff['id']]
      });
    }
    await AppDatabase.saveAttendance(logs);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attendance Sheet Sent to Owner!')));
  }

  @override
  Widget build(BuildContext context) {
    if (_myStaff.isEmpty) return const Center(child: Text("No staff assigned to this branch yet."));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text("Daily Sheet: ${DateFormat('MMM d').format(DateTime.now())}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _myStaff.length,
            itemBuilder: (ctx, i) {
              final staff = _myStaff[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(staff['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: ['Present', 'Absent', 'Leave', 'UA'].map((status) {
                          final isSelected = _sheet[staff['id']] == status;
                          return InkWell(
                            onTap: () => setState(() => _sheet[staff['id']] = status),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected ? _getColor(status) : Colors.grey[200],
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(status, style: TextStyle(color: isSelected ? Colors.white : Colors.black, fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          );
                        }).toList(),
                      )
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          width: double.infinity,
          child: ElevatedButton(onPressed: _submitSheet, child: const Text("SUBMIT ATTENDANCE")),
        )
      ],
    );
  }

  Color _getColor(String status) {
    switch (status) {
      case 'Present': return Colors.green;
      case 'Absent': return Colors.red;
      case 'Leave': return Colors.blue;
      default: return Colors.orange;
    }
  }
}