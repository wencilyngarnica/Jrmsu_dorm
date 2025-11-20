import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:fl_chart/fl_chart.dart';

// --- MGA GAMIT UG MOCK DATA ---

// Mga Constants para sa Firebase (Simulado lang dinhi)
// Sa tinuod nga app, kini i-initialize depende sa platform.
const String __app_id = 'jrmsu-dorm-app-id'; 
const String __firebase_config = '{"apiKey": "...", "projectId": "..."}';
const String __initial_auth_token = 'mock-auth-token';

// Gamit para makahimo ug unique IDs
const Uuid uuid = Uuid();

// Mga klase sa user para sa authentication
enum UserRole { admin, tenant, unauthenticated }

// --- MGA DATA MODEL ---

class Tenant {
  final String id;
  String name;
  String phone;
  String roomId; // Relasyon sa Room
  bool hasPaid;

  Tenant({
    required this.id,
    required this.name,
    required this.phone,
    required this.roomId,
    this.hasPaid = false,
  });

  // Gikan dinhi makuha ang status sa bayad para sa UI
  String get rentStatus => hasPaid ? 'Bayad Na' : 'Wala Pa NakaBayad';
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

  // Gikan dinhi makuha ang status sa okupasyon para sa UI
  String get occupancyStatus => isOccupied ? 'Okupado' : 'Bakante';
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
  
  // Gikan dinhi makuha ang status sa bayad para sa UI
  String get status => isPaid ? 'Bayad Na' : 'Nagpaabot';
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

// Data model for monthly income (for pie chart)
class MonthlyIncome {
  final String month;
  final double amount;
  final Color color;

  MonthlyIncome({
    required this.month,
    required this.amount,
    required this.color,
  });
}

// User Profile Model
class UserProfile {
  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final String? profileImage;
  final String? roomNumber;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.profileImage,
    this.roomNumber,
  });
}

// --- STATE MANAGEMENT UG CRUD SERVICE (DormProvider) ---

class DormProvider with ChangeNotifier {
  // Mock Data nga gi-store sa memory
  final List<Tenant> _tenants = [
    Tenant(id: uuid.v4(), name: 'John Doe', phone: '1234456', roomId: 'R302', hasPaid: true),
    Tenant(id: uuid.v4(), name: 'Wency Garnica', phone: '09267546481', roomId: 'R103', hasPaid: false),
    Tenant(id: uuid.v4(), name: 'Alice Smith', phone: '5551234', roomId: 'R201', hasPaid: true),
  ];
  
  final List<Room> _rooms = [
    Room(id: 'R01', number: '101', price: 500.0, isOccupied: false, isUnderMaintenance: false),
    Room(id: 'R02', number: '102', price: 550.0, isOccupied: false, isUnderMaintenance: false),
    Room(id: 'R03', number: '103', price: 500.0, isOccupied: true, isUnderMaintenance: false),
    Room(id: 'R04', number: '201', price: 600.0, isOccupied: true, isUnderMaintenance: false),
    Room(id: 'R05', number: '202', price: 600.0, isOccupied: false, isUnderMaintenance: true),
    Room(id: 'R06', number: '203', price: 620.0, isOccupied: true, isUnderMaintenance: false),
    Room(id: 'R07', number: '302', price: 700.0, isOccupied: true, isUnderMaintenance: false),
  ];

  final List<Payment> _payments = [
    Payment(id: uuid.v4(), tenantId: 'T1', roomId: 'R01', date: DateTime(2025, 8, 1), amount: 500.0, isPaid: true),
    Payment(id: uuid.v4(), tenantId: 'T2', roomId: 'R02', date: DateTime(2025, 8, 5), amount: 550.0, isPaid: true),
    Payment(id: uuid.v4(), tenantId: 'T3', roomId: 'R03', date: DateTime(2025, 7, 10), amount: 600.0, isPaid: true),
    Payment(id: uuid.v4(), tenantId: 'T4', roomId: 'R04', date: DateTime(2025, 8, 1), amount: 620.0, isPaid: true),
    Payment(id: uuid.v4(), tenantId: 'T2', roomId: 'R05', date: DateTime(2025, 9, 5), amount: 550.0, isPaid: false),
    Payment(id: uuid.v4(), tenantId: 'T3', roomId: 'R06', date: DateTime(2025, 8, 10), amount: 600.0, isPaid: false),
  ];

  final List<MaintenanceRequest> _maintenanceRequests = [
    MaintenanceRequest(id: uuid.v4(), title: 'Nag-tulo nga Gripo', description: 'Ang gripo sa kusina nagpadayon og tulo sulod sa duha ka adlaw.', roomId: 'R02', reportedDate: DateTime(2025, 8, 15), status: MaintenanceStatus.open),
    MaintenanceRequest(id: uuid.v4(), title: 'Aircon Dili Mubo', description: 'Ang aircon sa kwarto nagbuga og init nga hangin.', roomId: 'R03', reportedDate: DateTime(2025, 9, 1), status: MaintenanceStatus.inProgress),
    MaintenanceRequest(id: uuid.v4(), title: 'Guba nga Kandado sa Bintana', description: 'Ang kandado sa bintana guba na ug dili na masira.', roomId: 'R04', reportedDate: DateTime(2025, 9, 10), status: MaintenanceStatus.closed),
  ];

  UserRole _currentRole = UserRole.unauthenticated;
  
  // User Profile Data
  UserProfile _currentUser = UserProfile(
    id: 'user-001',
    name: 'Wency Garnica',
    email: 'wency@jrmsu.edu',
    phone: '09267546481',
    role: UserRole.admin,
    roomNumber: '103',
  );

  // Public Getters - dinhi makuha ang data gikan sa gawas
  List<Tenant> get tenants => _tenants;
  List<Room> get rooms => _rooms;
  List<Payment> get payments => _payments;
  List<MaintenanceRequest> get maintenanceRequests => _maintenanceRequests;
  UserRole get currentRole => _currentRole;
  UserProfile get currentUser => _currentUser;
  
  // Mga Helper Getters para sa Dashboard/Reports
  int get totalTenants => _tenants.length;
  double get occupancyRate => _tenants.where((t) => t.roomId.isNotEmpty).length / _rooms.length * 100;
  int get pendingPaymentsCount => _payments.where((p) => !p.isPaid).length;
  int get openMaintenanceCount => _maintenanceRequests.where((r) => r.status == MaintenanceStatus.open).length;

  // --- MOCK AUTHENTICATION ---
  void signIn(UserRole role) {
    _currentRole = role;
    // Update user profile based on role
    _currentUser = UserProfile(
      id: 'user-001',
      name: role == UserRole.admin ? 'Wency Garnica' : 'John Doe',
      email: role == UserRole.admin ? 'wency@jrmsu.edu' : 'john.doe@example.com',
      phone: '09267546481',
      role: role,
      roomNumber: role == UserRole.admin ? null : '103',
    );
    notifyListeners(); // Pahibaw-a ang ubang widgets nga naay nabag-o
  }

  void signOut() {
    _currentRole = UserRole.unauthenticated;
    notifyListeners();
  }

  // Update user profile
  void updateUserProfile(UserProfile updatedProfile) {
    _currentUser = updatedProfile;
    notifyListeners();
  }

  // --- TENANT CRUD OPERATIONS ---

  // PAGHIMO
  void addTenant(Tenant tenant) {
    _tenants.add(tenant);
    notifyListeners();
  }

  // PAG-USAB
  void updateTenant(Tenant updatedTenant) {
    final index = _tenants.indexWhere((t) => t.id == updatedTenant.id);
    if (index != -1) {
      _tenants[index] = updatedTenant;
      notifyListeners();
    }
  }

  // PAG-DELETE
  void deleteTenant(String id) {
    _tenants.removeWhere((t) => t.id == id);
    notifyListeners();
  }

  // --- ROOM CRUD OPERATIONS ---

  // PAGHIMO
  void addRoom(Room room) {
    _rooms.add(room);
    notifyListeners();
  }

  // PAG-USAB
  void updateRoom(Room updatedRoom) {
    final index = _rooms.indexWhere((r) => r.id == updatedRoom.id);
    if (index != -1) {
      _rooms[index] = updatedRoom;
      notifyListeners();
    }
  }

  // PAG-DELETE
  void deleteRoom(String id) {
    _rooms.removeWhere((r) => r.id == id);
    // Usba pud ang mga tenant ug payments nga naka-link niini nga room
    _tenants.forEach((t) {
      if (t.roomId == id) t.roomId = '';
    });
    _payments.removeWhere((p) => p.roomId == id);
    _maintenanceRequests.removeWhere((m) => m.roomId == id);
    notifyListeners();
  }

  // --- PAYMENT CRUD OPERATIONS ---

  // PAGHIMO
  void addPayment(Payment payment) {
    _payments.add(payment);
    notifyListeners();
  }

  // PAG-USAB (Marking status)
  void updatePaymentStatus(String id, bool isPaid) {
    final index = _payments.indexWhere((p) => p.id == id);
    if (index != -1) {
      _payments[index].isPaid = isPaid;
      notifyListeners();
    }
  }

  // PAG-DELETE
  void deletePayment(String id) {
    _payments.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  // --- MAINTENANCE CRUD OPERATIONS ---

  // PAGHIMO
  void addMaintenanceRequest(MaintenanceRequest request) {
    _maintenanceRequests.add(request);
    notifyListeners();
  }

  // PAG-USAB (Status)
  void updateMaintenanceStatus(String id, MaintenanceStatus status) {
    final index = _maintenanceRequests.indexWhere((r) => r.id == id);
    if (index != -1) {
      _maintenanceRequests[index].status = status;
      notifyListeners();
    }
  }

  // PAG-DELETE
  void deleteMaintenanceRequest(String id) {
    _maintenanceRequests.removeWhere((r) => r.id == id);
    notifyListeners();
  }
}

// --- PAGSUGOD SA APPLICATION ---

void main() {
  // Gamit og custom font family kung available, kung dili 'Inter' ang gamiton.
  // Sa tinuod nga app, ang font i-load sa pubspec.yaml.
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
        fontFamily: 'Inter', // Nag-assume nga naa nay Inter font o default lang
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
            backgroundColor: const Color(0xFF6A0DAD), // Primary color para sa mga butones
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
        colorScheme: ColorScheme.dark(
          primary: const Color(0xFF6A0DAD),
          secondary: const Color(0xFF03DAC6),
          surface: const Color(0xFF1B1B1B),
          background: const Color(0xFF121212),
          error: const Color(0xFFCF6679),
          onPrimary: Colors.white,
          onSecondary: Colors.black,
          onSurface: Colors.white,
          onBackground: Colors.white,
          onError: Colors.black,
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

// --- SCREEN SA PAG-LOGIN ---

class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo before the text
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF6A0DAD),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.5),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.apartment,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'JRMSU DORM ',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).cardColor,
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Main Logo
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.purple.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.apartment,
                  color: Colors.white,
                  size: 60,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Welcome to DormWest',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 8),
              const Text(
                'JRMSU Main Campus, Dapitan City',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.white70),
              ),
              const SizedBox(height: 40),
              Semantics(
                button: true,
                label: 'Login as Landlord or Admin',
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.security, size: 20),
                  label: const Text('Login as Landlord / Admin'),
                  onPressed: () => provider.signIn(UserRole.admin),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                button: true,
                label: 'Login as Tenant',
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.person, size: 20),
                  label: const Text('Login as Tenant'),
                  onPressed: () => provider.signIn(UserRole.tenant),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal, // Laing kolor para sa Tenant
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- PRINCIPAL SCREEN (Naglalakip sa Navigation) ---

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  final List<String> _titles = const ['Dashboard', 'Pangdumala sa mga Tenant', 'Pangdumala sa mga Kwarto', 'Pagsubay sa Bayad', 'Sistema sa Maintenance', 'Reporting Dashboard'];

  // Tanan screens nga ma-access sa Admin
  final List<Widget> _adminScreens = [
    const DashboardScreen(),
    const TenantScreen(),
    const RoomScreen(),
    const PaymentScreen(),
    const MaintenanceScreen(),
    const ReportingScreen(),
  ];

  // Mga screens nga para lang sa Tenant
  final List<Widget> _tenantScreens = [
    const TenantDashboardScreen(), // Simple nga dashboard para sa tenant
    const TenantMaintenanceRequestScreen(), // Pagsuhol lang sa maintenance ang ma-access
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
    
    // I-fix ang syntax error dinhi - gamit og list nga dunay proper structure
    final List<Map<String, dynamic>> drawerItems = isTenant
        ? [
            {'title': 'Tenant Dashboard', 'icon': Icons.dashboard},
            {'title': 'Pagsuhol sa Maintenance', 'icon': Icons.build_circle},
          ]
        : [
            {'title': 'Dashboard', 'icon': Icons.dashboard},
            {'title': 'Mga Tenant', 'icon': Icons.people},
            {'title': 'Mga Kwarto', 'icon': Icons.door_front_door},
            {'title': 'Mga Bayad', 'icon': Icons.payment},
            {'title': 'Maintenance', 'icon': Icons.handyman},
            {'title': 'Mga Report', 'icon': Icons.analytics},
          ];
    
    // Siguroha nga ang selected index balido para sa current role
    if (_selectedIndex >= currentScreens.length) {
      _selectedIndex = 0;
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            // Logo in app bar
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF6A0DAD),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.apartment,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              isTenant ? drawerItems[_selectedIndex]['title'] : _titles[_selectedIndex], 
              style: const TextStyle(fontWeight: FontWeight.bold)
            ),
          ],
        ),
        backgroundColor: Theme.of(context).cardColor,
        actions: [
          // Profile Icon
          Semantics(
            button: true,
            label: 'User Profile',
            child: IconButton(
              icon: const Icon(Icons.person),
              tooltip: 'Profile',
              onPressed: () {
                _showProfileDialog(context);
              },
            ),
          ),
          // Notifications Icon
          Semantics(
            button: true,
            label: 'Notifications',
            child: IconButton(
              icon: const Icon(Icons.notifications),
              tooltip: 'Mga Pahibalo (Simulated)',
              onPressed: () {
                // Placeholder para sa push notifications
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Automated Payment Reminder Gipadala! (Simulated)')),
                );
              },
            ),
          ),
          // Logout Icon
          Semantics(
            button: true,
            label: 'Logout',
            child: IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: provider.signOut,
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: Container(
          color: const Color(0xFF1B1B1B), // Dark background para sa drawer
          child: Column(
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Theme.of(context).primaryColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.apartment,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'DormWest',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isTenant ? 'Tenant User' : 'Admin User',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18),
                    ),
                    Text(
                      isTenant ? 'Kwarto 03' : 'wency@jrmsu.edu',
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
                    return Semantics(
                      button: true,
                      label: drawerItems[index]['title'],
                      child: ListTile(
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
                      ),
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

  void _showProfileDialog(BuildContext context) {
    final provider = Provider.of<DormProvider>(context, listen: false);
    final user = provider.currentUser;
    
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          title: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text('User Profile'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: Theme.of(context).primaryColor,
                    child: const Icon(
                      Icons.person,
                      size: 40,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _buildProfileItem('Name', user.name),
                _buildProfileItem('Email', user.email),
                _buildProfileItem('Phone', user.phone),
                _buildProfileItem('Role', user.role == UserRole.admin ? 'Admin' : 'Tenant'),
                if (user.roomNumber != null) _buildProfileItem('Room Number', user.roomNumber!),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Close', style: TextStyle(color: Colors.white70)),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white70,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          const Divider(color: Colors.white24),
        ],
      ),
    );
  }
}

// --- MGA SCREEN SA ADMIN ---

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  // Sample monthly income data
  List<MonthlyIncome> getMonthlyIncomeData() {
    return [
      MonthlyIncome(month: 'Jan', amount: 4500.0, color: Colors.blue),
      MonthlyIncome(month: 'Feb', amount: 5200.0, color: Colors.green),
      MonthlyIncome(month: 'Mar', amount: 4800.0, color: Colors.orange),
      MonthlyIncome(month: 'Apr', amount: 6100.0, color: Colors.red),
      MonthlyIncome(month: 'May', amount: 5500.0, color: Colors.purple),
      MonthlyIncome(month: 'Jun', amount: 5900.0, color: Colors.teal),
      MonthlyIncome(month: 'Jul', amount: 6300.0, color: Colors.amber),
      MonthlyIncome(month: 'Aug', amount: 5800.0, color: Colors.cyan),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DormProvider>(context);
    final Size size = MediaQuery.of(context).size;
    final monthlyData = getMonthlyIncomeData();

    // Helper widget para sa stats cards
    Widget _buildStatCard(String title, String value, IconData icon, Color color) {
      return Semantics(
        container: true,
        label: '$title: $value',
        child: Card(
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
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Dashboard Header with Logo
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.dashboard,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Dashboard Overview',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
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
              _buildStatCard('Total nga mga Tenant', provider.totalTenants.toString(), Icons.people, Colors.blueAccent),
              _buildStatCard('Rate sa Okupasyon', '${provider.occupancyRate.toStringAsFixed(0)}%', Icons.apartment, Colors.greenAccent),
              _buildStatCard('Nagpaabot nga mga Bayad', provider.pendingPaymentsCount.toString(), Icons.pending_actions, Colors.orangeAccent),
              _buildStatCard('Maintenance', provider.openMaintenanceCount.toString(), Icons.build, Colors.redAccent),
            ],
          ),
          const SizedBox(height: 32),
          
          // Monthly Income Trend with Pie Chart
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.purple.shade700,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.trending_up,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text('Monthly Income Trend', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            color: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            elevation: 5,
            child: Container(
              padding: const EdgeInsets.all(16.0),
              height: 300,
              child: Row(
                children: [
                  // Pie Chart
                  Expanded(
                    flex: 2,
                    child: _buildIncomePieChart(monthlyData),
                  ),
                  
                  // Legend
                  Expanded(
                    flex: 1,
                    child: _buildChartLegend(monthlyData),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Additional Statistics
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.teal.shade700,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.analytics,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Text('Income Statistics', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 16),
          _buildIncomeStatistics(context, monthlyData),
        ],
      ),
    );
  }

  Widget _buildIncomePieChart(List<MonthlyIncome> data) {
    return PieChart(
      PieChartData(
        sections: _chartSections(data),
        centerSpaceRadius: 40,
        sectionsSpace: 4,
        startDegreeOffset: -90,
      ),
    );
  }

  List<PieChartSectionData> _chartSections(List<MonthlyIncome> data) {
    final totalAmount = data.fold(0.0, (sum, item) => sum + item.amount);
    
    return data.map((income) {
      final percentage = (income.amount / totalAmount) * 100;
      
      return PieChartSectionData(
        color: income.color,
        value: income.amount,
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  Widget _buildChartLegend(List<MonthlyIncome> data) {
    final totalAmount = data.fold(0.0, (sum, item) => sum + item.amount);
    
    return ListView.builder(
      shrinkWrap: true,
      itemCount: data.length,
      itemBuilder: (context, index) {
        final income = data[index];
        final percentage = (income.amount / totalAmount) * 100;
        
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: income.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  income.month,
                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                ),
              ),
              Text(
                '₱${income.amount.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIncomeStatistics(BuildContext context, List<MonthlyIncome> data) {
    final totalAmount = data.fold(0.0, (sum, item) => sum + item.amount);
    final averageAmount = totalAmount / data.length;
    final maxIncome = data.reduce((a, b) => a.amount > b.amount ? a : b);
    final minIncome = data.reduce((a, b) => a.amount < b.amount ? a : b);

    return Card(
      color: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildStatRow('Total Income', '₱${totalAmount.toStringAsFixed(2)}'),
            _buildStatRow('Average Monthly', '₱${averageAmount.toStringAsFixed(2)}'),
            _buildStatRow('Highest Month', '${maxIncome.month}: ₱${maxIncome.amount.toStringAsFixed(2)}'),
            _buildStatRow('Lowest Month', '${minIncome.month}: ₱${minIncome.amount.toStringAsFixed(2)}'),
          ],
        ),
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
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
          // Header with Logo
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.people,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Manage Tenant',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Add new tenant',
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add Tenant'),
                onPressed: () => _showTenantForm(context),
              ),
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
                DataColumn(label: Text('Ngalan', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Kwarto', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Telepono', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Status sa Bayad', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Mga Aksyon', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: provider.tenants.map((tenant) {
                return DataRow(cells: [
                  DataCell(Text(tenant.name)),
                  DataCell(Text(provider.rooms.firstWhere((r) => r.id == tenant.roomId, orElse: () => Room(id: '', number: 'Wala', price: 0)).number)),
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
                        Semantics(
                          button: true,
                          label: 'Edit tenant ${tenant.name}',
                          child: IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blueAccent),
                            onPressed: () => _showTenantForm(context, tenant: tenant),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Delete tenant ${tenant.name}',
                          child: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.redAccent),
                            onPressed: () => _confirmDelete(context, tenant.id, provider.deleteTenant, 'Tenant'),
                          ),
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
          title: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.person_add,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Text(isEditing ? 'Update Tenant' : 'Add Tenant'),
            ],
          ),
          content: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Semantics(
                      textField: true,
                      label: 'Tenant name',
                      child: TextField(
                        controller: nameController,
                        decoration: const InputDecoration(labelText: 'Ngalan'),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      textField: true,
                      label: 'Phone number',
                      child: TextField(
                        controller: phoneController,
                        decoration: const InputDecoration(labelText: 'Telepono'),
                        style: const TextStyle(color: Colors.white),
                        keyboardType: TextInputType.phone,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      label: 'Select room',
                      child: DropdownButtonFormField<String>(
                        value: selectedRoomId,
                        decoration: const InputDecoration(labelText: 'Kwarto'),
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
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      label: 'Payment status',
                      child: SwitchListTile(
                        title: const Text('Bayad Na'),
                        value: hasPaid,
                        onChanged: (bool value) {
                          setState(() {
                            hasPaid = value;
                          });
                        },
                        activeColor: Colors.green,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          actions: <Widget>[
            Semantics(
              button: true,
              label: 'Cancel tenant form',
              child: TextButton(
                child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Semantics(
              button: true,
              label: isEditing ? 'Save tenant changes' : 'Add new tenant',
              child: ElevatedButton(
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
          // Header with Logo
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.door_front_door,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Manage Room',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Add new room',
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add Room'),
                onPressed: () => _showRoomForm(context),
              ),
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
                      ? 'Okupado'
                      : 'Bakante';

              final tenant = provider.tenants.firstWhere((t) => t.roomId == room.id, orElse: () => Tenant(id: '', name: 'Wala', phone: '', roomId: ''));

              return Semantics(
                container: true,
                label: 'Room ${room.number}, $statusText, Price: ₱${room.price.toStringAsFixed(2)} per month',
                child: Card(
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
                              'Kwarto ${room.number}',
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            Semantics(
                              button: true,
                              label: 'Options for room ${room.number}',
                              child: PopupMenuButton<String>(
                                color: Theme.of(context).cardColor,
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _showRoomForm(context, room: room);
                                  } else if (value == 'delete') {
                                    _confirmDelete(context, room.id, provider.deleteRoom, 'Kwarto');
                                  }
                                },
                                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                                  const PopupMenuItem<String>(
                                    value: 'edit',
                                    child: Text('Change', style: TextStyle(color: Colors.white)),
                                  ),
                                  const PopupMenuItem<String>(
                                    value: 'delete',
                                    child: Text('Delete', style: TextStyle(color: Colors.redAccent)),
                                  ),
                                ],
                              ),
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
                          '₱${room.price.toStringAsFixed(2)}/buwan',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.tealAccent),
                        ),
                      ],
                    ),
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
          title: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.meeting_room,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Text(isEditing ? 'Change Room ${room!.number}' : 'Add Room'),
            ],
          ),
          content: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Semantics(
                      textField: true,
                      label: 'Room number',
                      child: TextField(
                        controller: numberController,
                        decoration: const InputDecoration(labelText: 'Room Number'),
                        style: const TextStyle(color: Colors.white),
                        enabled: !isEditing, // Dili tugotan ang pag-edit sa room number para sa existing rooms
                      ),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      textField: true,
                      label: 'Monthly price',
                      child: TextField(
                        controller: priceController,
                        decoration: const InputDecoration(labelText: 'Presyo kada Buwan'),
                        style: const TextStyle(color: Colors.white),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      label: 'Occupied status',
                      child: SwitchListTile(
                        title: const Text('Okupado'),
                        value: isOccupied,
                        onChanged: (bool value) {
                          setState(() {
                            isOccupied = value;
                          });
                        },
                        activeColor: Colors.blue,
                      ),
                    ),
                    Semantics(
                      label: 'Maintenance status',
                      child: SwitchListTile(
                        title: const Text('Under Maintenance'),
                        value: isUnderMaintenance,
                        onChanged: (bool value) {
                          setState(() {
                            isUnderMaintenance = value;
                          });
                        },
                        activeColor: Colors.red,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          actions: <Widget>[
            Semantics(
              button: true,
              label: 'Cancel room form',
              child: TextButton(
                child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Semantics(
              button: true,
              label: isEditing ? 'Save room changes' : 'Add new room',
              child: ElevatedButton(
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
          // Header with Logo
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.payment,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Pagsubay sa Bayad',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          Align(
            alignment: Alignment.centerRight,
            child: Semantics(
              button: true,
              label: 'Record new payment',
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add_card),
                label: const Text('Rekord og Bayad'),
                onPressed: () => _showPaymentForm(context),
              ),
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
                DataColumn(label: Text('Kwarto', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Petsa', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Kantidad', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Mga Aksyon', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: provider.payments.map((payment) {
                final tenantName = provider.tenants.firstWhere((t) => t.id == payment.tenantId, orElse: () => Tenant(id: '', name: 'Wala', phone: '', roomId: '')).name;
                final roomNumber = provider.rooms.firstWhere((r) => r.id == payment.roomId, orElse: () => Room(id: '', number: 'Wala', price: 0)).number;
                return DataRow(cells: [
                  DataCell(Text(tenantName)),
                  DataCell(Text(roomNumber)),
                  DataCell(Text('${payment.date.month}/${payment.date.day}/${payment.date.year}')),
                  DataCell(Text('₱${payment.amount.toStringAsFixed(2)}')),
                  DataCell(
                    Chip(
                      label: Text(payment.status),
                      backgroundColor: payment.isPaid ? Colors.green.shade700 : Colors.orange.shade700,
                    ),
                  ),
                  DataCell(
                    Row(
                      children: [
                        Semantics(
                          button: true,
                          label: payment.isPaid ? 'Mark payment as pending' : 'Mark payment as paid',
                          child: IconButton(
                            icon: Icon(payment.isPaid ? Icons.undo : Icons.check_circle, color: payment.isPaid ? Colors.orangeAccent : Colors.greenAccent),
                            onPressed: () => provider.updatePaymentStatus(payment.id, !payment.isPaid),
                            tooltip: payment.isPaid ? 'Mark as Pending' : 'Mark as Paid',
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Delete payment record',
                          child: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.redAccent),
                            onPressed: () => _confirmDelete(context, payment.id, provider.deletePayment, 'Payment Record'),
                          ),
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
          title: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.attach_money,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text('Rekord og Bag-ong Bayad'),
            ],
          ),
          content: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (BuildContext context, StateSetter setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Semantics(
                      label: 'Select tenant',
                      child: DropdownButtonFormField<String>(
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
                            // Opsiyonal: i-auto-set ang room ID base sa tenant
                            final tenant = provider.tenants.firstWhere((t) => t.id == newValue);
                            selectedRoomId = tenant.roomId;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      label: 'Select room',
                      child: DropdownButtonFormField<String>(
                        value: selectedRoomId,
                        decoration: const InputDecoration(labelText: 'Kwarto'),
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
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      textField: true,
                      label: 'Payment amount',
                      child: TextField(
                        controller: amountController,
                        decoration: const InputDecoration(labelText: 'Kantidad'),
                        style: const TextStyle(color: Colors.white),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      button: true,
                      label: 'Select payment date',
                      child: ListTile(
                        title: Text('Petsa: ${selectedDate.month}/${selectedDate.day}/${selectedDate.year}'),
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
                    ),
                    Semantics(
                      label: 'Payment status',
                      child: SwitchListTile(
                        title: const Text('Mark as Paid'),
                        value: isPaid,
                        onChanged: (bool value) {
                          setState(() {
                            isPaid = value;
                          });
                        },
                        activeColor: Colors.green,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          actions: <Widget>[
            Semantics(
              button: true,
              label: 'Cancel payment form',
              child: TextButton(
                child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Semantics(
              button: true,
              label: 'Record payment',
              child: ElevatedButton(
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
                child: const Text('Payment Record'),
              ),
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
        // Header with Logo
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.handyman,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'System Maintenance',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
        ),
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
        final roomNumber = provider.rooms.firstWhere((r) => r.id == request.roomId, orElse: () => Room(id: '', number: 'Wala', price: 0)).number;
        final statusColor = {
          MaintenanceStatus.open: Colors.redAccent,
          MaintenanceStatus.inProgress: Colors.orangeAccent,
          MaintenanceStatus.closed: Colors.greenAccent,
        }[status];

        return Semantics(
          container: true,
          label: 'Maintenance request: ${request.title} for room $roomNumber, status: ${request.status}',
          child: Card(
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
                  Text('Room $roomNumber - Gisuholan: ${request.reportedDate.month}/${request.reportedDate.day}/${request.reportedDate.year}', style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  Text(request.description, style: const TextStyle(color: Colors.white)),
                ],
              ),
              trailing: Semantics(
                button: true,
                label: 'Options for maintenance request',
                child: PopupMenuButton<MaintenanceStatus>(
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
              ),
              leading: Icon(Icons.build_circle, color: statusColor, size: 30),
            ),
          ),
        );
      },
    );
  }
}

class ReportingScreen extends StatelessWidget {
  const ReportingScreen({super.key});

  // Placeholder para sa simulation sa Gemini AI analysis
  Future<String> _fetchAIAnalysis(DormProvider provider) async {
    // Simulation sa network delay para sa AI processing
    await Future.delayed(const Duration(seconds: 2));

    // Simple analysis base sa current mock data
    final pending = provider.pendingPaymentsCount;
    final open = provider.openMaintenanceCount;
    final occupancy = provider.occupancyRate.toStringAsFixed(1);
    final totalTenants = provider.totalTenants;

    return "Ang Q4 2025 report nagpakita og lig-on nga occupancy rate nga ${occupancy}% sulod sa dorm. Bisan pa niana, ang financial tracking nagpakita og **$pending nga nagpaabot nga mga bayad**, nga nanginahanglan og gilayon nga pag-follow-up aron ma-optimize ang cash flow. Ang operations karon nagpakita og **$open nga abli nga maintenance requests**, nga nagpasabot og backlog sa gilayon nga mga pag-ayo. Pagprioritize niini nga duha ka mga dapit alang sa sunod nga quarter aron mapauswag ang kalipay sa tenant ug financial stability. Ang total nga tenant count anaa sa $totalTenants, usa ka lig-on nga basehan alang sa umaabot nga pagtubo sa revenue.";
  }

  Widget _buildReportCard(BuildContext context, String title, String content, Color color) {
    return Semantics(
      container: true,
      label: '$title: $content',
      child: Card(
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
          // Header with Logo
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.analytics,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Reporting Dashboard',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          const Text('Key Performance Indicators (KPIs)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 16),
          // Placeholder para sa Report Visualizations
          Wrap(
            spacing: 16.0,
            runSpacing: 16.0,
            children: [
              _buildReportCard(context, 'Occupancy Trend', 'Usa ka lig-on nga 90% occupancy sulod sa miaging 6 ka bulan.', Colors.blue),
              _buildReportCard(context, 'Financial Summary', 'Total expected income: ₱${provider.payments.map((p) => p.amount).fold(0.0, (a, b) => a + b).toStringAsFixed(2)}.', Colors.green),
              _buildReportCard(context, 'Maintenance Hotspots', 'Ang mga kwarto 02 ug 03 nagpakita sa pinakataas nga volume sa maintenance request.', Colors.orange),
            ],
          ),
          const SizedBox(height: 32),
          const Text('AI Report Analysis & Summary', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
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
                        Text('Thinking...', style: TextStyle(color: Colors.white70)),
                      ],
                    )),
                  ),
                );
              }
              if (snapshot.hasError) {
                return _buildReportCard(context, 'AI Analysis Error', 'Dili makuha ang AI summary. Susiha ang API connection.', Colors.red);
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

// --- MGA SCREEN SA TENANT ---

class TenantDashboardScreen extends StatelessWidget {
  const TenantDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Kini usa ka simplified dashboard para sa Tenant view
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Header with Logo
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.dashboard,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                ' DORM Summary',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
          Semantics(
            container: true,
            label: 'Latest room information',
            child: Card(
              color: Theme.of(context).cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: const ListTile(
                contentPadding: EdgeInsets.all(16),
                leading: Icon(Icons.door_front_door, color: Colors.tealAccent, size: 40),
                title: Text('Latest Room', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('Room 03', style: TextStyle(fontSize: 16, color: Colors.white)),
                trailing: Icon(Icons.arrow_forward_ios, color: Colors.white70),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            container: true,
            label: 'Next rent payment information',
            child: Card(
              color: Theme.of(context).cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: const ListTile(
                contentPadding: EdgeInsets.all(16),
                leading: Icon(Icons.payment, color: Colors.orangeAccent, size: 40),
                title: Text('Next Rent Payment', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('December 15, 2025 - ₱500.00', style: TextStyle(fontSize: 16, color: Colors.white)),
                trailing: Chip(label: Text('Pending'), backgroundColor: Colors.red),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            container: true,
            label: 'Maintenance requests information',
            child: Card(
              color: Theme.of(context).cardColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              child: const ListTile(
                contentPadding: EdgeInsets.all(16),
                leading: Icon(Icons.build_circle, color: Colors.redAccent, size: 40),
                title: Text(' Maintenance Requests', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('1 Open Request: Nag-tulo nga Gripo', style: TextStyle(fontSize: 16, color: Colors.white)),
                trailing: Icon(Icons.warning, color: Colors.red),
              ),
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
        roomId: 'R03', // Mock tenant's room ID
        reportedDate: DateTime.now(),
        status: MaintenanceStatus.open,
      );
      provider.addMaintenanceRequest(newRequest);
      _titleController.clear();
      _descriptionController.clear();
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Maintenance Request Sent Successfully!')),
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
          // Header with Logo
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF6A0DAD),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.build_circle,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Maintenance Fee',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 24),
          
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
                  const Text('Submit a New Request (Room 03)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 16),
                  Semantics(
                    textField: true,
                    label: 'Maintenance request title',
                    child: TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(labelText: 'Title ( Nag-tulo nga Gripo)'),
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Semantics(
                    textField: true,
                    label: 'Maintenance request description',
                    child: TextField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(labelText: 'Details Description'),
                      maxLines: 4,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Semantics(
                    button: true,
                    label: 'Submit maintenance request',
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.send),
                      label: const Text('Submit Request'),
                      onPressed: () => _submitRequest(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          // History
          const Text('Maintenance History', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 16),
          ...provider.maintenanceRequests
              .where((r) => r.roomId == 'R103') // Mock filtering para sa current tenant
              .map((request) {
            final statusColor = {
              MaintenanceStatus.open: Colors.redAccent,
              MaintenanceStatus.inProgress: Colors.orangeAccent,
              MaintenanceStatus.closed: Colors.greenAccent,
            }[request.status];

            return Semantics(
              container: true,
              label: 'Maintenance request: ${request.title}, status: ${request.status}',
              child: Card(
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
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.red.shade700,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.warning,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Text('Confirm Delete $itemType'),
          ],
        ),
        content: Text('Are you sure you want to delete  $itemType this permanently?'),
        actions: <Widget>[
          Semantics(
            button: true,
            label: 'Cancel deletion',
            child: TextButton(
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          Semantics(
            button: true,
            label: 'Confirm deletion',
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                deleteFunction(id);
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('$itemType Delete Succesfully!')),
                );
              },
              child: const Text('Delete'),
            ),
          ),
        ],
      );
    },
  );
}