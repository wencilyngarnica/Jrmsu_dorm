import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart'; // Using uuid for generating unique IDs



// --- UTILITIES AND MOCK DATA SETUP ---

// Mock Firebase Constants (Used to demonstrate where Firebase setup would occur)
// In a real Flutter app, these would be initialized platform-specifically.
const String __app_id = 'jrmsu-dorm-app-id'; 
const String __firebase_config = '{"apiKey": "...", "projectId": "..."}';
const String __initial_auth_token = 'mock-auth-token';

// A simple utility to generate unique IDs
const Uuid uuid = Uuid();

// Define user roles for authentication
enum UserRole { admin, tenant, unauthenticated }

// --- DATA MODELS ---

class Tenant {
  final String id;
  String name;
  String phone;
  String roomId; // Foreign key to Room
  bool hasPaid;

  Tenant({
    required this.id,
    required this.name,
    required this.phone,
    required this.roomId,
    this.hasPaid = false,
  });

  // Helper method for UI representation
  String get rentStatus => hasPaid ? 'Paid' : 'Unpaid';
}

class Room {
  final String id;
  String number;
  double price;
  bool isOccupied;
  bool isUnderMaintenance;
  
  Room({
    required this.id,
    required this.number,
    required this.price,
    this.isOccupied = false,
    this.isUnderMaintenance = false,
  });

  // Helper method for UI representation
  String get occupancyStatus => isOccupied ? 'Occupied' : 'Vacant';
}

class Payment {
  final String id;
  String tenantId;
  String roomId;
  DateTime date;
  double amount;
  bool isPaid;

  Payment({
    required this.id,
    required this.tenantId,
    required this.roomId,
    required this.date,
    required this.amount,
    this.isPaid = false,
  });
  
  // Helper method for UI representation
  String get status => isPaid ? 'Paid' : 'Pending';
}

class MaintenanceRequest {
  final String id;
  String title;
  String description;
  String roomId;
  DateTime reportedDate;
  MaintenanceStatus status;

  MaintenanceRequest({
    required this.id,
    required this.title,
    required this.description,
    required this.roomId,
    required this.reportedDate,
    this.status = MaintenanceStatus.open,
  });
}

enum MaintenanceStatus { open, inProgress, closed }

// --- STATE MANAGEMENT AND CRUD SERVICE (DormProvider) ---

class DormProvider with ChangeNotifier {
  // Mock In-Memory Data Collections
  final List<Tenant> _tenants = [
    Tenant(id: uuid.v4(), name: 'John Doe', phone: '1234456', roomId: 'R302', hasPaid: true),
    Tenant(id: uuid.v4(), name: 'Maria Garnica', phone: '09267546481', roomId: 'R103', hasPaid: false),
    Tenant(id: uuid.v4(), name: 'Alice Smith', phone: '5551234', roomId: 'R201', hasPaid: true),
  ];
  
  final List<Room> _rooms = [
    Room(id: 'R101', number: '101', price: 500.0, isOccupied: false, isUnderMaintenance: false),
    Room(id: 'R102', number: '102', price: 550.0, isOccupied: false, isUnderMaintenance: false),
    Room(id: 'R103', number: '103', price: 500.0, isOccupied: true, isUnderMaintenance: false),
    Room(id: 'R201', number: '201', price: 600.0, isOccupied: true, isUnderMaintenance: false),
    Room(id: 'R202', number: '202', price: 600.0, isOccupied: false, isUnderMaintenance: true),
    Room(id: 'R203', number: '203', price: 620.0, isOccupied: true, isUnderMaintenance: false),
    Room(id: 'R302', number: '302', price: 700.0, isOccupied: true, isUnderMaintenance: false),
  ];

  final List<Payment> _payments = [
    Payment(id: uuid.v4(), tenantId: 'T1', roomId: 'R101', date: DateTime(2023, 8, 1), amount: 500.0, isPaid: true),
    Payment(id: uuid.v4(), tenantId: 'T2', roomId: 'R102', date: DateTime(2023, 8, 5), amount: 550.0, isPaid: true),
    Payment(id: uuid.v4(), tenantId: 'T3', roomId: 'R201', date: DateTime(2023, 7, 10), amount: 600.0, isPaid: true),
    Payment(id: uuid.v4(), tenantId: 'T4', roomId: 'R203', date: DateTime(2023, 8, 1), amount: 620.0, isPaid: true),
    Payment(id: uuid.v4(), tenantId: 'T2', roomId: 'R102', date: DateTime(2023, 9, 5), amount: 550.0, isPaid: false),
    Payment(id: uuid.v4(), tenantId: 'T3', roomId: 'R201', date: DateTime(2023, 8, 10), amount: 600.0, isPaid: false),
  ];

  final List<MaintenanceRequest> _maintenanceRequests = [
    MaintenanceRequest(id: uuid.v4(), title: 'Leaky Faucet', description: 'The kitchen faucet has been dripping for two days.', roomId: 'R102', reportedDate: DateTime(2023, 8, 15), status: MaintenanceStatus.open),
    MaintenanceRequest(id: uuid.v4(), title: 'AC Not Cooling', description: 'The air conditioner in the room is blowing warm air.', roomId: 'R203', reportedDate: DateTime(2023, 9, 1), status: MaintenanceStatus.inProgress),
    MaintenanceRequest(id: uuid.v4(), title: 'Broken Window Lock', description: 'The window lock is broken and cannot be secured.', roomId: 'R302', reportedDate: DateTime(2023, 9, 10), status: MaintenanceStatus.closed),
  ];

  UserRole _currentRole = UserRole.unauthenticated;
  
  // Public Getters
  List<Tenant> get tenants => _tenants;
  List<Room> get rooms => _rooms;
  List<Payment> get payments => _payments;
  List<MaintenanceRequest> get maintenanceRequests => _maintenanceRequests;
  UserRole get currentRole => _currentRole;
  
  // Helper Getters for Dashboard/Reports
  int get totalTenants => _tenants.length;
  double get occupancyRate => _tenants.where((t) => t.roomId.isNotEmpty).length / _rooms.length * 100;
  int get pendingPaymentsCount => _payments.where((p) => !p.isPaid).length;
  int get openMaintenanceCount => _maintenanceRequests.where((r) => r.status == MaintenanceStatus.open).length;

  // --- AUTHENTICATION MOCK ---
  void signIn(UserRole role) {
    _currentRole = role;
    notifyListeners();
  }

  void signOut() {
    _currentRole = UserRole.unauthenticated;
    notifyListeners();
  }

  // --- TENANT CRUD ---

  // CREATE
  void addTenant(Tenant tenant) {
    _tenants.add(tenant);
    notifyListeners();
  }

  // UPDATE
  void updateTenant(Tenant updatedTenant) {
    final index = _tenants.indexWhere((t) => t.id == updatedTenant.id);
    if (index != -1) {
      _tenants[index] = updatedTenant;
      notifyListeners();
    }
  }

  // DELETE
  void deleteTenant(String id) {
    _tenants.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  // --- ROOM CRUD ---

  // CREATE (Simplified: only add a new room number)
  void addRoom(Room room) {
    _rooms.add(room);
    notifyListeners();
  }

  // UPDATE
  void updateRoom(Room updatedRoom) {
    final index = _rooms.indexWhere((r) => r.id == updatedRoom.id);
    if (index != -1) {
      _rooms[index] = updatedRoom;
      notifyListeners();
    }
  }

  // DELETE
  void deleteRoom(String id) {
    _rooms.removeWhere((r) => r.id == id);
    // Also update tenants and payments linked to this room
    _tenants.forEach((t) {
      if (t.roomId == id) t.roomId = '';
    });
    _payments.removeWhere((p) => p.roomId == id);
    _maintenanceRequests.removeWhere((m) => m.roomId == id);
    notifyListeners();
  }

  // --- PAYMENT CRUD ---

  // CREATE
  void addPayment(Payment payment) {
    _payments.add(payment);
    notifyListeners();
  }

  // UPDATE (Marking status)
  void updatePaymentStatus(String id, bool isPaid) {
    final index = _payments.indexWhere((p) => p.id == id);
    if (index != -1) {
      _payments[index].isPaid = isPaid;
      notifyListeners();
    }
  }

  // DELETE
  void deletePayment(String id) {
    _payments.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  // --- MAINTENANCE CRUD ---

  // CREATE
  void addMaintenanceRequest(MaintenanceRequest request) {
    _maintenanceRequests.add(request);
    notifyListeners();
  }

  // UPDATE (Status)
  void updateMaintenanceStatus(String id, MaintenanceStatus status) {
    final index = _maintenanceRequests.indexWhere((r) => r.id == id);
    if (index != -1) {
      _maintenanceRequests[index].status = status;
      notifyListeners();
    }
  }

  // DELETE
  void deleteMaintenanceRequest(String id) {
    _maintenanceRequests.removeWhere((r) => r.id == id);
    notifyListeners();
  }
}

// --- MAIN APPLICATION SETUP ---

void main() {
  // Use a custom font family if available, otherwise 'Inter' is a good match for default sans-serif.
  // In a real app, the font would be loaded in pubspec.yaml.
  runApp(
    ChangeNotifierProvider(
      create: (context) => DormProvider(),
      child: const DormManagerApp(),
    ),
  );
}

class DormManagerApp extends StatelessWidget {
  const DormManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'JRMSU DORM Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Inter', // Assuming Inter font is imported or using default
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF6A0DAD), // Purple Primary
        scaffoldBackgroundColor: const Color(0xFF1B1B1B), // Dark Background
        cardColor: const Color(0xFF2C2C2C), // Dark Card Background
        textTheme: const TextTheme(
          displayLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          bodyMedium: TextStyle(color: Colors.white70),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: const Color(0xFF6A0DAD), // Primary color for buttons
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF3A3A3A),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.0),
            borderSide: BorderSide.none,
          ),
          hintStyle: const TextStyle(color: Colors.white54),
        ),
      ),
      home: Consumer<DormProvider>(
        builder: (context, provider, child) {
          if (provider.currentRole == UserRole.unauthenticated) {
            return const AuthScreen();
          }
          return const MainScreen();
        },
      ),
    );
  }
}

// --- AUTHENTICATION SCREEN ---

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('JRMSU DORM Login', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).cardColor,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Icon(Icons.apartment, size: 80, color: Color(0xFF6A0DAD)),
              const SizedBox(height: 16),
              const Text(
                'Welcome to BoardEase',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 8),
              const Text(
                'Select your user role to continue.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                icon: const Icon(Icons.security, size: 20),
                label: const Text('Login as Landlord / Admin'),
                onPressed: () => provider.signIn(UserRole.admin),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                icon: const Icon(Icons.person, size: 20),
                label: const Text('Login as Tenant'),
                onPressed: () => provider.signIn(UserRole.tenant),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal, // Different color for Tenant
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- MAIN WRAPPER SCREEN ---

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final List<String> _titles = const ['Dashboard', 'Tenant Management', 'Room Management', 'Payment Tracking', 'Maintenance System', 'Reporting Dashboard'];

  // All screens accessible by Admin
  final List<Widget> _adminScreens = [
    DashboardScreen(),
    TenantScreen(),
    RoomScreen(),
    PaymentScreen(),
    MaintenanceScreen(),
    ReportingScreen(),
  ];

  // Tenant-specific screens
  final List<Widget> _tenantScreens = [
    TenantDashboardScreen(), // A simpler dashboard for tenants
    TenantMaintenanceRequestScreen(), // Only request access
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context);
    final isTenant = provider.currentRole == UserRole.tenant;

    final List<Widget> currentScreens = isTenant ? _tenantScreens : _adminScreens;
    final List<Map<String, dynamic>> drawerItems = isTenant
        ? [
            {'title': 'Tenant Dashboard', 'icon': Icons.dashboard},
            {'title': 'Maintenance Request', 'icon': Icons.build_circle},
          ]
        : [
            {'title': 'Dashboard', 'icon': Icons.dashboard},
            {'title': 'Tenants', 'icon': Icons.people},
            {'title': 'Rooms', 'icon': Icons.door_front_door},
            {'title': 'Payments', 'icon': Icons.payment},
            {'title': 'Maintenance', 'icon': Icons.handyman},
            {'title': 'Reports', 'icon': Icons.analytics},
          ];
    
    // Ensure selected index is valid for the current role
    if (_selectedIndex >= currentScreens.length) {
      _selectedIndex = 0;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isTenant ? drawerItems[_selectedIndex]['title'] : _titles[_selectedIndex], style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).cardColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            tooltip: 'Notifications (Simulated)',
            onPressed: () {
              // Placeholder for push notifications
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Automated Payment Reminder Sent! (Simulated)')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: provider.signOut,
          ),
        ],
      ),
      drawer: Drawer(
        child: Container(
          color: const Color(0xFF1B1B1B), // Dark background for drawer
          child: Column(
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: Theme.of(context).primaryColor,
                      radius: 30,
                      child: Text(
                        (isTenant ? 'T' : 'A'),
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isTenant ? 'Tenant User' : 'Admin User',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
                    ),
                    Text(
                      isTenant ? 'Room 103' : 'admin@jrmsu.edu',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  itemCount: drawerItems.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      leading: Icon(drawerItems[index]['icon'] as IconData, color: _selectedIndex == index ? Colors.white : Colors.white70),
                      title: Text(
                        drawerItems[index]['title'] as String,
                        style: TextStyle(
                          color: _selectedIndex == index ? Colors.white : Colors.white70,
                          fontWeight: _selectedIndex == index ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      selected: _selectedIndex == index,
                      selectedTileColor: Theme.of(context).primaryColor.withOpacity(0.2),
                      onTap: () {
                        _onItemTapped(index);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: currentScreens[_selectedIndex],
    );
  }
}

// --- ADMIN SCREENS ---

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context);
    final Size size = MediaQuery.of(context).size;

    // Helper widget for stats cards
    Widget _buildStatCard(String title, String value, IconData icon, Color color) {
      return Card(
        color: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        elevation: 5,
        child: Container(
          padding: const EdgeInsets.all(16.0),
          width: size.width > 600 ? size.width / 4 - 30 : double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                  Icon(icon, color: color),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: color),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          GridView.count(
            crossAxisCount: size.width > 1200
                ? 4
                : size.width > 800
                    ? 2
                    : 1,
            crossAxisSpacing: 16.0,
            mainAxisSpacing: 16.0,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: <Widget>[
              _buildStatCard('Total Tenants', provider.totalTenants.toString(), Icons.people, Colors.blueAccent),
              _buildStatCard('Occupancy Rate', '${provider.occupancyRate.toStringAsFixed(0)}%', Icons.apartment, Colors.greenAccent),
              _buildStatCard('Pending Payments', provider.pendingPaymentsCount.toString(), Icons.pending_actions, Colors.orangeAccent),
              _buildStatCard('Open Maintenance', provider.openMaintenanceCount.toString(), Icons.build, Colors.redAccent),
            ],
          ),
          const SizedBox(height: 32),
          Text('Monthly Income Trend', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            elevation: 5,
            child: Container(
              padding: const EdgeInsets.all(16.0),
              height: 250,
              // Placeholder for a bar or line chart (e.g., using fl_chart)
              child: Center(
                child: Text(
                  'Income Chart Placeholder (Last 8 Months)',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TenantScreen extends StatelessWidget {
  const TenantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add Tenant'),
              onPressed: () => _showTenantForm(context),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: DataTable(
              columnSpacing: 24,
              horizontalMargin: 10,
              columns: const [
                DataColumn(label: Text('Name', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Room', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Phone', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Rent Status', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: provider.tenants.map((tenant) {
                return DataRow(cells: [
                  DataCell(Text(tenant.name)),
                  DataCell(Text(provider.rooms.firstWhere((r) => r.id == tenant.roomId, orElse: () => Room(id: '', number: 'N/A', price: 0)).number)),
                  DataCell(Text(tenant.phone)),
                  DataCell(
                    Chip(
                      label: Text(tenant.rentStatus),
                      backgroundColor: tenant.hasPaid ? Colors.green.shade700 : Colors.red.shade700,
                    ),
                  ),
                  DataCell(
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blueAccent),
                          onPressed: () => _showTenantForm(context, tenant: tenant),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                          onPressed: () => _confirmDelete(context, tenant.id, provider.deleteTenant, 'Tenant'),
                        ),
                      ],
                    ),
                  ),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _showTenantForm(BuildContext context, {Tenant? tenant}) {
    final provider = Provider.of<DormProvider>(context, listen: false);
    final isEditing = tenant != null;
    final nameController = TextEditingController(text: tenant?.name ?? '');
    final phoneController = TextEditingController(text: tenant?.phone ?? '');
    String? selectedRoomId = tenant?.roomId;
    bool hasPaid = tenant?.hasPaid ?? false;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          title: Text(isEditing ? 'Edit Tenant' : 'Add New Tenant'),
          content: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'Name'),
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: phoneController,
                      decoration: const InputDecoration(labelText: 'Phone'),
                      style: const TextStyle(color: Colors.white),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedRoomId,
                      decoration: const InputDecoration(labelText: 'Room'),
                      dropdownColor: Theme.of(context).cardColor,
                      items: provider.rooms.map((room) {
                        return DropdownMenuItem<String>(
                          value: room.id,
                          child: Text(room.number, style: const TextStyle(color: Colors.white)),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          selectedRoomId = newValue;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      title: const Text('Rent Paid'),
                      value: hasPaid,
                      onChanged: (bool value) {
                        setState(() {
                          hasPaid = value;
                        });
                      },
                      activeColor: Colors.green,
                    ),
                  ],
                );
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty && selectedRoomId != null) {
                  final newTenant = Tenant(
                    id: isEditing ? tenant!.id : uuid.v4(),
                    name: nameController.text,
                    phone: phoneController.text,
                    roomId: selectedRoomId!,
                    hasPaid: hasPaid,
                  );
                  isEditing ? provider.updateTenant(newTenant) : provider.addTenant(newTenant);
                  Navigator.of(context).pop();
                }
              },
              child: Text(isEditing ? 'Save Changes' : 'Add Tenant'),
            ),
          ],
        );
      },
    );
  }
}

class RoomScreen extends StatelessWidget {
  const RoomScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add Room'),
              onPressed: () => _showRoomForm(context),
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: MediaQuery.of(context).size.width > 1200
                  ? 4
                  : MediaQuery.of(context).size.width > 800
                      ? 3
                      : 2,
              crossAxisSpacing: 16.0,
              mainAxisSpacing: 16.0,
              childAspectRatio: 1.0,
            ),
            itemCount: provider.rooms.length,
            itemBuilder: (context, index) {
              final room = provider.rooms[index];
              final statusColor = room.isUnderMaintenance
                  ? Colors.red.shade700
                  : room.isOccupied
                      ? Colors.blue.shade700
                      : Colors.green.shade700;
              final statusText = room.isUnderMaintenance
                  ? 'Under Maintenance'
                  : room.isOccupied
                      ? 'Occupied'
                      : 'Vacant';

              final tenant = provider.tenants.firstWhere((t) => t.roomId == room.id, orElse: () => Tenant(id: '', name: 'N/A', phone: '', roomId: ''));

              return Card(
                color: Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 5,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Room ${room.number}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          PopupMenuButton<String>(
                            color: Theme.of(context).cardColor,
                            onSelected: (value) {
                              if (value == 'edit') {
                                _showRoomForm(context, room: room);
                              } else if (value == 'delete') {
                                _confirmDelete(context, room.id, provider.deleteRoom, 'Room');
                              }
                            },
                            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                              const PopupMenuItem<String>(
                                value: 'edit',
                                child: Text('Edit', style: TextStyle(color: Colors.white)),
                              ),
                              const PopupMenuItem<String>(
                                value: 'delete',
                                child: Text('Delete', style: TextStyle(color: Colors.redAccent)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Spacer(),
                      Chip(
                        label: Text(statusText),
                        backgroundColor: statusColor,
                        labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text('Tenant: ${tenant.name}', style: const TextStyle(color: Colors.white70)),
                      const Spacer(),
                      Text(
                        '\$${room.price.toStringAsFixed(2)}/mo',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.tealAccent),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showRoomForm(BuildContext context, {Room? room}) {
    final provider = Provider.of<DormProvider>(context, listen: false);
    final isEditing = room != null;
    final numberController = TextEditingController(text: room?.number ?? '');
    final priceController = TextEditingController(text: room?.price.toString() ?? '');
    bool isOccupied = room?.isOccupied ?? false;
    bool isUnderMaintenance = room?.isUnderMaintenance ?? false;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          title: Text(isEditing ? 'Edit Room ${room!.number}' : 'Add New Room'),
          content: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(
                      controller: numberController,
                      decoration: const InputDecoration(labelText: 'Room Number'),
                      style: const TextStyle(color: Colors.white),
                      enabled: !isEditing, // Prevent editing room number for existing rooms
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: priceController,
                      decoration: const InputDecoration(labelText: 'Monthly Price'),
                      style: const TextStyle(color: Colors.white),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      title: const Text('Is Occupied'),
                      value: isOccupied,
                      onChanged: (bool value) {
                        setState(() {
                          isOccupied = value;
                        });
                      },
                      activeColor: Colors.blue,
                    ),
                    SwitchListTile(
                      title: const Text('Under Maintenance'),
                      value: isUnderMaintenance,
                      onChanged: (bool value) {
                        setState(() {
                          isUnderMaintenance = value;
                        });
                      },
                      activeColor: Colors.red,
                    ),
                  ],
                );
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              onPressed: () {
                if (numberController.text.isNotEmpty && priceController.text.isNotEmpty) {
                  final newRoom = Room(
                    id: isEditing ? room!.id : 'R${numberController.text}',
                    number: numberController.text,
                    price: double.tryParse(priceController.text) ?? 0.0,
                    isOccupied: isOccupied,
                    isUnderMaintenance: isUnderMaintenance,
                  );
                  isEditing ? provider.updateRoom(newRoom) : provider.addRoom(newRoom);
                  Navigator.of(context).pop();
                }
              },
              child: Text(isEditing ? 'Save Changes' : 'Add Room'),
            ),
          ],
        );
      },
    );
  }
}

class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add_card),
              label: const Text('Record Payment'),
              onPressed: () => _showPaymentForm(context),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: DataTable(
              columnSpacing: 24,
              horizontalMargin: 10,
              columns: const [
                DataColumn(label: Text('Tenant', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Room', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Amount', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: provider.payments.map((payment) {
                final tenantName = provider.tenants.firstWhere((t) => t.id == payment.tenantId, orElse: () => Tenant(id: '', name: 'N/A', phone: '', roomId: '')).name;
                final roomNumber = provider.rooms.firstWhere((r) => r.id == payment.roomId, orElse: () => Room(id: '', number: 'N/A', price: 0)).number;
                return DataRow(cells: [
                  DataCell(Text(tenantName)),
                  DataCell(Text(roomNumber)),
                  DataCell(Text('${payment.date.month}/${payment.date.day}/${payment.date.year}')),
                  DataCell(Text('\$${payment.amount.toStringAsFixed(2)}')),
                  DataCell(
                    Chip(
                      label: Text(payment.status),
                      backgroundColor: payment.isPaid ? Colors.green.shade700 : Colors.orange.shade700,
                    ),
                  ),
                  DataCell(
                    Row(
                      children: [
                        IconButton(
                          icon: Icon(payment.isPaid ? Icons.undo : Icons.check_circle, color: payment.isPaid ? Colors.orangeAccent : Colors.greenAccent),
                          onPressed: () => provider.updatePaymentStatus(payment.id, !payment.isPaid),
                          tooltip: payment.isPaid ? 'Mark as Pending' : 'Mark as Paid',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent),
                          onPressed: () => _confirmDelete(context, payment.id, provider.deletePayment, 'Payment Record'),
                        ),
                      ],
                    ),
                  ),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  void _showPaymentForm(BuildContext context) {
    final provider = Provider.of<DormProvider>(context, listen: false);
    String? selectedTenantId;
    String? selectedRoomId;
    final amountController = TextEditingController();
    DateTime selectedDate = DateTime.now();
    bool isPaid = false;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          title: const Text('Record New Payment'),
          content: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    DropdownButtonFormField<String>(
                      value: selectedTenantId,
                      decoration: const InputDecoration(labelText: 'Tenant'),
                      dropdownColor: Theme.of(context).cardColor,
                      items: provider.tenants.map((tenant) {
                        return DropdownMenuItem<String>(
                          value: tenant.id,
                          child: Text(tenant.name, style: const TextStyle(color: Colors.white)),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          selectedTenantId = newValue;
                          // Optionally auto-set room ID based on tenant
                          final tenant = provider.tenants.firstWhere((t) => t.id == newValue);
                          selectedRoomId = tenant.roomId;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedRoomId,
                      decoration: const InputDecoration(labelText: 'Room'),
                      dropdownColor: Theme.of(context).cardColor,
                      items: provider.rooms.map((room) {
                        return DropdownMenuItem<String>(
                          value: room.id,
                          child: Text(room.number, style: const TextStyle(color: Colors.white)),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          selectedRoomId = newValue;
                        });
                      },
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountController,
                      decoration: const InputDecoration(labelText: 'Amount'),
                      style: const TextStyle(color: Colors.white),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    ListTile(
                      title: Text('Date: ${selectedDate.month}/${selectedDate.day}/${selectedDate.year}'),
                      trailing: const Icon(Icons.calendar_today, color: Colors.white70),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2025),
                        );
                        if (date != null) {
                          setState(() {
                            selectedDate = date;
                          });
                        }
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Mark as Paid'),
                      value: isPaid,
                      onChanged: (bool value) {
                        setState(() {
                          isPaid = value;
                        });
                      },
                      activeColor: Colors.green,
                    ),
                  ],
                );
              },
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedTenantId != null && selectedRoomId != null && amountController.text.isNotEmpty) {
                  final newPayment = Payment(
                    id: uuid.v4(),
                    tenantId: selectedTenantId!,
                    roomId: selectedRoomId!,
                    date: selectedDate,
                    amount: double.tryParse(amountController.text) ?? 0.0,
                    isPaid: isPaid,
                  );
                  provider.addPayment(newPayment);
                  Navigator.of(context).pop();
                }
              },
              child: const Text('Record Payment'),
            ),
          ],
        );
      },
    );
  }
}

class MaintenanceScreen extends StatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  State<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends State<MaintenanceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TabBar(
            controller: _tabController,
            indicatorSize: TabBarIndicatorSize.label,
            indicator: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: Theme.of(context).primaryColor,
            ),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: 'Open'),
              Tab(text: 'In Progress'),
              Tab(text: 'Closed'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildMaintenanceList(context, provider, MaintenanceStatus.open),
              _buildMaintenanceList(context, provider, MaintenanceStatus.inProgress),
              _buildMaintenanceList(context, provider, MaintenanceStatus.closed),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMaintenanceList(BuildContext context, DormProvider provider, MaintenanceStatus status) {
    final filteredRequests = provider.maintenanceRequests.where((r) => r.status == status).toList();

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: filteredRequests.length,
      itemBuilder: (context, index) {
        final request = filteredRequests[index];
        final roomNumber = provider.rooms.firstWhere((r) => r.id == request.roomId, orElse: () => Room(id: '', number: 'N/A', price: 0)).number;
        final statusColor = {
          MaintenanceStatus.open: Colors.redAccent,
          MaintenanceStatus.inProgress: Colors.orangeAccent,
          MaintenanceStatus.closed: Colors.greenAccent,
        }[status];

        return Card(
          color: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          margin: const EdgeInsets.only(bottom: 16),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            title: Text(request.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text('Room $roomNumber - Reported: ${request.reportedDate.month}/${request.reportedDate.day}/${request.reportedDate.year}', style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 8),
                Text(request.description, style: const TextStyle(color: Colors.white)),
              ],
            ),
            trailing: PopupMenuButton<MaintenanceStatus>(
              icon: const Icon(Icons.more_vert, color: Colors.white70),
              color: Theme.of(context).cardColor,
              onSelected: (newStatus) {
                provider.updateMaintenanceStatus(request.id, newStatus);
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<MaintenanceStatus>>[
                const PopupMenuItem<MaintenanceStatus>(
                  value: MaintenanceStatus.open,
                  child: Text('Mark as Open', style: TextStyle(color: Colors.white)),
                ),
                const PopupMenuItem<MaintenanceStatus>(
                  value: MaintenanceStatus.inProgress,
                  child: Text('Mark as In Progress', style: TextStyle(color: Colors.white)),
                ),
                const PopupMenuItem<MaintenanceStatus>(
                  value: MaintenanceStatus.closed,
                  child: Text('Mark as Closed', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
            leading: Icon(Icons.build_circle, color: statusColor, size: 30),
          ),
        );
      },
    );
  }
}

class ReportingScreen extends StatelessWidget {
  const ReportingScreen({super.key});

  // Placeholder for simulating Gemini AI analysis
  Future<String> _fetchAIAnalysis(DormProvider provider) async {
    // Simulate network delay for AI processing
    await Future.delayed(const Duration(seconds: 2));

    // Simple analysis based on current mock data
    final pending = provider.pendingPaymentsCount;
    final open = provider.openMaintenanceCount;
    final occupancy = provider.occupancyRate.toStringAsFixed(1);
    final totalTenants = provider.totalTenants;

    return "The Q4 2023 report indicates a solid occupancy rate of ${occupancy}% across the dorm. However, financial tracking highlights **$pending pending payments**, which requires immediate follow-up to optimize cash flow. Operations currently show **$open open maintenance requests**, signaling a backlog in timely repairs. Prioritize these two areas for the next quarter to improve tenant satisfaction and financial stability. The total tenant count stands at $totalTenants, a stable base for future revenue growth.";
  }

  Widget _buildReportCard(BuildContext context, String title, String content, Color color) {
    return Card(
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: color.withOpacity(0.5), width: 1),
      ),
      elevation: 3,
      child: Container(
        width: 300,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 8),
            Text(content, style: const TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Key Performance Indicators (KPIs)', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          // Placeholder for Report Visualizations
          Wrap(
            spacing: 16.0,
            runSpacing: 16.0,
            children: [
              _buildReportCard(context, 'Occupancy Trend', 'A stable 90% occupancy for the last 6 months.', Colors.blue),
              _buildReportCard(context, 'Financial Summary', 'Total expected income: \$${provider.payments.map((p) => p.amount).fold(0.0, (a, b) => a + b).toStringAsFixed(2)}.', Colors.green),
              _buildReportCard(context, 'Maintenance Hotspots', 'Rooms 102 and 203 show the highest maintenance request volume.', Colors.orange),
            ],
          ),
          const SizedBox(height: 32),
          Text('AI Report Analysis & Summary', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          FutureBuilder<String>(
            future: _fetchAIAnalysis(provider),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return Card(
                  color: const Color(0xFF3A3A3A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  child: const Padding(
                    padding: EdgeInsets.all(20.0),
                    child: Center(child: Column(
                      children: [
                        CircularProgressIndicator(color: Colors.white70),
                        SizedBox(height: 10),
                        Text('Analyzing data with Gemini...', style: TextStyle(color: Colors.white70)),
                      ],
                    )),
                  ),
                );
              }
              if (snapshot.hasError) {
                return _buildReportCard(context, 'AI Analysis Error', 'Could not fetch AI summary. Check API connection.', Colors.red);
              }
              return Card(
                color: const Color(0xFF3A3A3A),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Text(
                    snapshot.data ?? 'No summary available.',
                    style: const TextStyle(fontSize: 16, height: 1.5),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// --- TENANT SCREENS ---

class TenantDashboardScreen extends StatelessWidget {
  const TenantDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // This is a simplified dashboard for a Tenant view
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Your DORM Summary',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: const ListTile(
              contentPadding: EdgeInsets.all(16),
              leading: Icon(Icons.door_front_door, color: Colors.tealAccent, size: 40),
              title: Text('Current Room', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Room 103', style: TextStyle(fontSize: 16, color: Colors.white)),
              trailing: Icon(Icons.arrow_forward_ios, color: Colors.white70),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: const ListTile(
              contentPadding: EdgeInsets.all(16),
              leading: Icon(Icons.payment, color: Colors.orangeAccent, size: 40),
              title: Text('Next Rent Due', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('September 5, 2023 - \$500.00', style: TextStyle(fontSize: 16, color: Colors.white)),
              trailing: Chip(label: Text('Pending'), backgroundColor: Colors.red),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: const ListTile(
              contentPadding: EdgeInsets.all(16),
              leading: Icon(Icons.build_circle, color: Colors.redAccent, size: 40),
              title: Text('Open Maintenance Requests', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('1 open request: Leaky Faucet', style: TextStyle(fontSize: 16, color: Colors.white)),
              trailing: Icon(Icons.warning, color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

class TenantMaintenanceRequestScreen extends StatefulWidget {
  const TenantMaintenanceRequestScreen({super.key});

  @override
  State<TenantMaintenanceRequestScreen> createState() => _TenantMaintenanceRequestScreenState();
}

class _TenantMaintenanceRequestScreenState extends State<TenantMaintenanceRequestScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  void _submitRequest(BuildContext context) {
    final provider = Provider.of<DormProvider>(context, listen: false);
    if (_titleController.text.isNotEmpty && _descriptionController.text.isNotEmpty) {
      final newRequest = MaintenanceRequest(
        id: uuid.v4(),
        title: _titleController.text,
        description: _descriptionController.text,
        roomId: 'R103', // Mock tenant's room ID
        reportedDate: DateTime.now(),
        status: MaintenanceStatus.open,
      );
      provider.addMaintenanceRequest(newRequest);
      _titleController.clear();
      _descriptionController.clear();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maintenance Request Submitted Successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // New Request Form Card
          Card(
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            elevation: 5,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Submit New Request (Room 103)', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: 'Title (e.g., Leaky Faucet)'),
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(labelText: 'Detailed Description'),
                    maxLines: 4,
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.send),
                    label: const Text('Submit Request'),
                    onPressed: () => _submitRequest(context),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          // History
          Text('Your Maintenance History', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          ...provider.maintenanceRequests
              .where((r) => r.roomId == 'R103') // Mock filtering for current tenant
              .map((request) {
            final statusColor = {
              MaintenanceStatus.open: Colors.redAccent,
              MaintenanceStatus.inProgress: Colors.orangeAccent,
              MaintenanceStatus.closed: Colors.greenAccent,
            }[request.status];

            return Card(
              color: Theme.of(context).cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(request.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${request.description.substring(0, request.description.length > 50 ? 50 : request.description.length)}...'),
                trailing: Chip(
                  label: Text(request.status.toString().split('.').last),
                  backgroundColor: statusColor,
                  labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }
}

// --- SHARED UTILITIES ---

void _confirmDelete(BuildContext context, String id, Function(String) deleteFunction, String itemType) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text('Confirm Deletion of $itemType'),
        content: Text('Are you sure you want to delete this $itemType permanently?'),
        actions: <Widget>[
          TextButton(
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              deleteFunction(id);
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$itemType Deleted Successfully!')),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
}