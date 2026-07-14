import 'floor_plan_page.dart';import 'login_page.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() {
  runApp(const CorpLayApp());
}

class CorpLayApp extends StatelessWidget {
  const CorpLayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Corp-Lay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A237E)),
        useMaterial3: true,
      ),
      home: LoginPage(),
    );
  }
}

class DashboardPage extends StatefulWidget {
  final dynamic user;
  const DashboardPage({super.key, required this.user});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<dynamic> rooms = [];
  List<dynamic> assignments = [];
  List<dynamic> floors = [];
  bool isLoading = true;
  int selectedFloorId = 1;

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    try {
      final floorsRes = await http.get(Uri.parse('http://localhost:3001/floors/1'));
      final roomsRes = await http.get(Uri.parse('http://localhost:3001/rooms/$selectedFloorId'));
      final assignRes = await http.get(Uri.parse('http://localhost:3001/assignments/floor/$selectedFloorId'));
      setState(() {
        floors = jsonDecode(floorsRes.body);
        rooms = jsonDecode(roomsRes.body);
        assignments = jsonDecode(assignRes.body);
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  int countByStatus(String status) =>
      rooms.where((r) => r['status'] == status).length;

  int countByType(String type) =>
      rooms.where((r) => r['type'] == type).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        title: const Text('Corp-Lay',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: fetchData),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                if (widget.user['is_admin'] == 1)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.amber,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('ADMIN',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.black)),
                  ),
                const SizedBox(width: 8),
                const Icon(Icons.account_circle, size: 32, color: Colors.white),
              ],
            ),
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: floors.map((floor) {
                      final isSelected = floor['id'] == selectedFloorId;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedFloorId = floor['id'];
                              isLoading = true;
                            });
                            fetchData();
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF1A237E)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: const Color(0xFF1A237E), width: 1.5),
                            ),
                            child: Text(
                              floor['name'],
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF1A237E),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text('Overview',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _StatCard('Total Rooms', rooms.length.toString(),
                          Icons.meeting_room, Colors.blue),
                      const SizedBox(width: 8),
                      _StatCard('Occupied', countByStatus('occupied').toString(),
                          Icons.people, Colors.red),
                      const SizedBox(width: 8),
                      _StatCard('Free', countByStatus('free').toString(),
                          Icons.check_circle, Colors.green),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _StatCard('Cabins', countByType('cabin').toString(),
                          Icons.chair, Colors.purple),
                      const SizedBox(width: 8),
                      _StatCard('Meeting Rooms',
                          countByType('meeting_room').toString(),
                          Icons.groups, Colors.orange),
                      const SizedBox(width: 8),
                      _StatCard('Conference',
                          countByType('conference_room').toString(),
                          Icons.business, Colors.teal),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('Floor Layout',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10)
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                   child: FloorGrid(rooms: rooms, user: widget.user, onRefresh: fetchData),
                  ),
                  const SizedBox(height: 24),
                  const Text('Room Assignments',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ...assignments.map((a) => _AssignmentCard(assignment: a)),
                ],
              ),
            ),
      bottomNavigationBar: BottomNavigationBar(
  selectedItemColor: const Color(0xFF1A237E),
  currentIndex: 0,
  onTap: (index) {
    if (index == 1) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FloorPlanPage(user: widget.user),
        ),
      );
    }
  },
  items: const [
    BottomNavigationBarItem(
        icon: Icon(Icons.dashboard), label: 'Dashboard'),
    BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Floor Plan'),
    BottomNavigationBarItem(
        icon: Icon(Icons.people), label: 'Employees'),
  ],
),
    );
  }
}

Widget _StatCard(String label, String value, IconData icon, Color color) {
  return Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          Text(label,
              style: const TextStyle(fontSize: 11, color: Colors.grey),
              textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class FloorGrid extends StatelessWidget {
  final List<dynamic> rooms;
  final dynamic user;
  final VoidCallback onRefresh;
  const FloorGrid({super.key, required this.rooms, required this.user, required this.onRefresh});

  Color _roomColor(String status) {
    switch (status) {
      case 'occupied': return Colors.red.shade100;
      case 'free': return Colors.green.shade100;
      case 'reserved': return Colors.orange.shade100;
      default: return Colors.grey.shade100;
    }
  }

  Color _roomBorder(String status) {
    switch (status) {
      case 'occupied': return Colors.red;
      case 'free': return Colors.green;
      case 'reserved': return Colors.orange;
      default: return Colors.grey;
    }
  }

  IconData _roomIcon(String type) {
    switch (type) {
      case 'cabin': return Icons.chair;
      case 'meeting_room': return Icons.groups;
      case 'conference_room': return Icons.business;
      case 'solo_meeting_room': return Icons.person;
      default: return Icons.meeting_room;
    }
  }

  Future<void> showAssignDialog(BuildContext context, dynamic room) async {
    // Only admin can assign
    if (user['is_admin'] != 1) return;

    // Fetch employees
    List<dynamic> employees = [];
    try {
      final res = await http.get(
          Uri.parse('http://localhost:3001/employees/1'));
      if (res.statusCode == 200) {
        employees = jsonDecode(res.body);
      }
    } catch (e) {
      return;
    }

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.meeting_room, color: Color(0xFF1A237E)),
                const SizedBox(width: 8),
                Text(room['name'],
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text('Available',
                      style: TextStyle(
                          fontSize: 12, color: Colors.green,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const Divider(height: 24),
            const Text('Select Employee to Assign',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...employees.map((emp) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        const Color(0xFF1A237E).withOpacity(0.1),
                    child: Text(emp['name'][0],
                        style: const TextStyle(
                            color: Color(0xFF1A237E),
                            fontWeight: FontWeight.bold)),
                  ),
                  title: Text(emp['name']),
                  subtitle: Text(
                      '${emp['role']} • ${emp['department_name']}'),
                  onTap: () async {
                    Navigator.pop(context);
                    await assignEmployee(
                        context, room['id'], emp['id']);
                  },
                )),
          ],
        ),
      ),
    );
  }

  Future<void> assignEmployee(
      BuildContext context, int roomId, int employeeId) async {
    try {
      final res = await http.post(
        Uri.parse('http://localhost:3001/assignments'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'room_id': roomId,
          'employee_id': employeeId,
          'assigned_by': 1,
        }),
      );
      if (res.statusCode == 201) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Employee assigned successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          onRefresh();
        }
      }
    } catch (e) {
      print('Error assigning: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: rooms.map((room) {
        final isFree = room['status'] == 'free';
        return GestureDetector(
          onTap: isFree && user['is_admin'] == 1
              ? () => showAssignDialog(context, room)
              : null,
          child: Container(
            width: 90.0 * (room['width'] ?? 1),
            height: 80,
            decoration: BoxDecoration(
              color: _roomColor(room['status']),
              border: Border.all(
                  color: _roomBorder(room['status']), width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(_roomIcon(room['type']),
                    size: 20, color: _roomBorder(room['status'])),
                const SizedBox(height: 4),
                Text(room['name'],
                    style: const TextStyle(
                        fontSize: 10, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center),
                Text(room['status'],
                    style: TextStyle(
                        fontSize: 9,
                        color: _roomBorder(room['status']))),
                if (isFree && user['is_admin'] == 1)
                  const Text('tap to assign',
                      style: TextStyle(
                          fontSize: 8, color: Colors.green)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  final dynamic assignment;
  const _AssignmentCard({required this.assignment});

  Future<void> showTasks(BuildContext context) async {
    final hasEmployee = assignment['employee_name'] != null;
    if (!hasEmployee) return;

    List<dynamic> tasks = [];
    try {
      final employeeId = assignment['employee_id'];
      print('Fetching tasks for employee_id: $employeeId');
      final res = await http.get(Uri.parse(
          'http://localhost:3001/tasks/employee/$employeeId'));
      if (res.statusCode == 200) {
        tasks = jsonDecode(res.body);
        print('Tasks fetched: ${tasks.length}');
      }
    } catch (e) {
      print('Error fetching tasks: $e');
      tasks = [];
    }

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.person, color: Color(0xFF1A237E)),
                const SizedBox(width: 8),
                Text(assignment['employee_name'],
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A237E).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(assignment['role'] ?? '',
                      style: const TextStyle(
                          fontSize: 12, color: Color(0xFF1A237E))),
                ),
              ],
            ),
            Text(assignment['room_name'],
                style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const Divider(height: 24),
            const Text('Tasks',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (tasks.isEmpty)
              const Text('No tasks assigned',
                  style: TextStyle(color: Colors.grey))
            else
              ...tasks.map((task) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F6FA),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: _taskColor(task['status']), width: 1.5),
                    ),
                    child: Row(
                      children: [
                        Icon(_taskIcon(task['status']),
                            color: _taskColor(task['status']), size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(task['title'],
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13)),
                              Text(task['room_name'],
                                  style: const TextStyle(
                                      fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: _taskColor(task['status'])
                                .withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(task['status'],
                              style: TextStyle(
                                  fontSize: 10,
                                  color: _taskColor(task['status']),
                                  fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Color _taskColor(String status) {
    switch (status) {
      case 'done': return Colors.green;
      case 'in_progress': return Colors.orange;
      default: return Colors.blue;
    }
  }

  IconData _taskIcon(String status) {
    switch (status) {
      case 'done': return Icons.check_circle;
      case 'in_progress': return Icons.pending;
      default: return Icons.radio_button_unchecked;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasEmployee = assignment['employee_name'] != null;
    return GestureDetector(
      onTap: () => showTasks(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6)
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: hasEmployee
                    ? const Color(0xFF1A237E).withOpacity(0.1)
                    : Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                hasEmployee ? Icons.person : Icons.check_circle,
                color: hasEmployee ? const Color(0xFF1A237E) : Colors.green,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(assignment['room_name'],
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    hasEmployee
                        ? '${assignment['employee_name']} • ${assignment['role']}'
                        : 'Available for assignment',
                    style: TextStyle(
                        fontSize: 12,
                        color: hasEmployee ? Colors.grey : Colors.green),
                  ),
                  if (assignment['department'] != null)
                    Text(assignment['department'],
                        style: const TextStyle(
                            fontSize: 11, color: Colors.blueGrey)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: assignment['status'] == 'occupied'
                        ? Colors.red.shade50
                        : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    assignment['status'],
                    style: TextStyle(
                      fontSize: 11,
                      color: assignment['status'] == 'occupied'
                          ? Colors.red
                          : Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (hasEmployee)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Text('tap to view tasks',
                        style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}