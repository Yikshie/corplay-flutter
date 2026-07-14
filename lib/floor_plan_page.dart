import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class FloorPlanPage extends StatefulWidget {
  final dynamic user;
  const FloorPlanPage({super.key, required this.user});

  @override
  State<FloorPlanPage> createState() => _FloorPlanPageState();
}

class _FloorPlanPageState extends State<FloorPlanPage> {
  List<dynamic> rooms = [];
  bool isLoading = true;
  int selectedFloorId = 1;
  static const double cellSize = 100.0;
  static const int gridCols = 8;
  static const int gridRows = 6;

  @override
  void initState() {
    super.initState();
    fetchRooms();
  }

  Future<void> fetchRooms() async {
    try {
      final res = await http.get(
          Uri.parse('http://localhost:3001/rooms/$selectedFloorId'));
      setState(() {
        rooms = jsonDecode(res.body);
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  Future<void> updateRoomPosition(int roomId, int x, int y) async {
    try {
      await http.put(
        Uri.parse('http://localhost:3001/rooms/$roomId/position'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'grid_x': x, 'grid_y': y}),
      );
    } catch (e) {
      print('Error updating position: $e');
    }
  }

  Color _roomColor(String status) {
    switch (status) {
      case 'occupied': return Colors.red.shade200;
      case 'free': return Colors.green.shade200;
      case 'reserved': return Colors.orange.shade200;
      default: return Colors.grey.shade200;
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

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.user['is_admin'] == 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        title: const Text('Floor Plan Editor',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh), onPressed: fetchRooms),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Info banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  color: isAdmin
                      ? Colors.blue.shade50
                      : Colors.orange.shade50,
                  child: Row(
                    children: [
                      Icon(
                        isAdmin ? Icons.drag_indicator : Icons.visibility,
                        color: isAdmin ? Colors.blue : Colors.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isAdmin
                            ? 'Drag rooms to rearrange the floor layout'
                            : 'View-only mode — contact admin to modify layout',
                        style: TextStyle(
                          color: isAdmin ? Colors.blue : Colors.orange,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                // Legend
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      _LegendItem(Colors.red.shade200, 'Occupied'),
                      const SizedBox(width: 16),
                      _LegendItem(Colors.green.shade200, 'Free'),
                      const SizedBox(width: 16),
                      _LegendItem(Colors.orange.shade200, 'Reserved'),
                    ],
                  ),
                ),
                // Grid
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: SizedBox(
                          width: cellSize * gridCols,
                          height: cellSize * gridRows,
                          child: Stack(
                            children: [
                              // Grid background
                              GridPaper(
                                color: Colors.grey.shade300,
                                divisions: 1,
                                subdivisions: 1,
                                interval: cellSize,
                                child: Container(
                                  width: cellSize * gridCols,
                                  height: cellSize * gridRows,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(
                                        color: Colors.grey.shade300),
                                  ),
                                ),
                              ),
                              // Drop targets
                              if (isAdmin)
                                ...List.generate(gridRows, (row) {
                                  return List.generate(gridCols, (col) {
                                    return Positioned(
                                      left: col * cellSize,
                                      top: row * cellSize,
                                      child: DragTarget<Map>(
                                        onAcceptWithDetails: (details) {
                                          final room = details.data;
                                          setState(() {
                                            final idx = rooms.indexWhere(
                                                (r) => r['id'] == room['id']);
                                            if (idx != -1) {
                                              rooms[idx]['grid_x'] = col;
                                              rooms[idx]['grid_y'] = row;
                                            }
                                          });
                                          updateRoomPosition(
                                              room['id'], col, row);
                                        },
                                        builder: (context, candidates, rejects) {
                                          return Container(
                                            width: cellSize,
                                            height: cellSize,
                                            decoration: BoxDecoration(
                                              color: candidates.isNotEmpty
                                                  ? Colors.blue.withOpacity(0.2)
                                                  : Colors.transparent,
                                              border: Border.all(
                                                color: candidates.isNotEmpty
                                                    ? Colors.blue
                                                    : Colors.transparent,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  });
                                }).expand((e) => e).toList(),
                              // Rooms
                              ...rooms.map((room) {
                                final x = (room['grid_x'] ?? 0) * cellSize;
                                final y = (room['grid_y'] ?? 0) * cellSize;
                                final w = (room['width'] ?? 1) * cellSize - 4;
                                final h = (room['height'] ?? 1) * cellSize - 4;

                                final roomWidget = Container(
                                  width: w,
                                  height: h,
                                  decoration: BoxDecoration(
                                    color: _roomColor(room['status']),
                                    border: Border.all(
                                        color: _roomBorder(room['status']),
                                        width: 2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(_roomIcon(room['type']),
                                          size: 24,
                                          color: _roomBorder(room['status'])),
                                      const SizedBox(height: 4),
                                      Text(room['name'],
                                          style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold),
                                          textAlign: TextAlign.center),
                                      Text(room['status'],
                                          style: TextStyle(
                                              fontSize: 10,
                                              color:
                                                  _roomBorder(room['status']))),
                                      if (isAdmin)
                                        const Icon(Icons.drag_indicator,
                                            size: 14, color: Colors.grey),
                                    ],
                                  ),
                                );

                                return Positioned(
                                  left: x,
                                  top: y,
                                  child: isAdmin
                                      ? Draggable<Map>(
                                          data: Map.from(room),
                                          feedback: Material(
                                            elevation: 8,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            child: Opacity(
                                              opacity: 0.8,
                                              child: SizedBox(
                                                  width: w,
                                                  height: h,
                                                  child: roomWidget),
                                            ),
                                          ),
                                          childWhenDragging: Opacity(
                                            opacity: 0.3,
                                            child: roomWidget,
                                          ),
                                          child: roomWidget,
                                        )
                                      : roomWidget,
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

Widget _LegendItem(Color color, String label) {
  return Row(
    children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}