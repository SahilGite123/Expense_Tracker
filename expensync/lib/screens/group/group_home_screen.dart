import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/group_service.dart';
import 'group_room_screen.dart';

class GroupHomeScreen extends StatefulWidget {
  @override
  _GroupHomeScreenState createState() => _GroupHomeScreenState();
}

class _GroupHomeScreenState extends State<GroupHomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isCreatingRoom = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Set current user when screen is loaded
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final groupService = context.read<GroupService>();
      groupService.setCurrentUser(
        'user_${DateTime.now().millisecondsSinceEpoch}',
        'User ${DateTime.now().millisecondsSinceEpoch}',
      );
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pushReplacementNamed(context, '/');
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Group Expenses'),
          leading: IconButton(
            icon: Icon(Icons.arrow_back),
            onPressed: () => Navigator.pushReplacementNamed(context, '/'),
          ),
          bottom: TabBar(
            controller: _tabController,
            tabs: [
              Tab(text: 'Active Rooms'),
              Tab(text: 'Settled Rooms'),
            ],
            indicatorColor: Colors.white,
            labelStyle: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: Consumer<GroupService>(
          builder: (context, groupService, _) {
            final allRooms = groupService.rooms;
            final activeRooms =
                allRooms.where((room) => !room.isSettled).toList();
            final settledRooms =
                allRooms.where((room) => room.isSettled).toList();

            return TabBarView(
              controller: _tabController,
              children: [
                // Active Rooms Tab
                _buildRoomsList(activeRooms, 'No active rooms', Colors.orange),

                // Settled Rooms Tab
                _buildRoomsList(settledRooms, 'No settled rooms', Colors.green),
              ],
            );
          },
        ),
        floatingActionButton: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            FloatingActionButton.extended(
              onPressed: () => _showJoinRoomDialog(context),
              label: Text('Join Room'),
              icon: Icon(Icons.login),
              backgroundColor: Colors.green,
              heroTag: 'joinRoom',
            ),
            SizedBox(width: 16),
            FloatingActionButton.extended(
              onPressed: () => _showCreateRoomDialog(context),
              label: Text('Create Room'),
              icon: Icon(Icons.add),
              backgroundColor: Colors.blue,
              heroTag: 'createRoom',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomsList(
      List<Room> rooms, String emptyMessage, Color statusColor) {
    if (rooms.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.group_outlined, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              emptyMessage,
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.85,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: rooms.length,
      itemBuilder: (context, index) {
        final room = rooms[index];
        return _buildRoomCard(context, room, statusColor);
      },
    );
  }

  Widget _buildRoomCard(BuildContext context, Room room, Color statusColor) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => GroupRoomScreen(room: room),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Room Header
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Icon(
                    room.isSettled ? Icons.check_circle : Icons.pending_actions,
                    color: Colors.white,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    room.isSettled ? 'Settled' : 'Active',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Room Details
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.name,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Code: ${room.code}',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                    Spacer(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildRoomStat(
                          Icons.group,
                          room.members.length.toString(),
                          'Members',
                        ),
                        _buildRoomStat(
                          Icons.currency_rupee,
                          room.totalExpenses.toStringAsFixed(0),
                          'Total',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomStat(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  void _showCreateRoomDialog(BuildContext context) {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Create New Room'),
        content: TextField(
          controller: nameController,
          decoration: InputDecoration(
            labelText: 'Room Name',
            hintText: 'Enter a name for your room',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                context.read<GroupService>().createRoom(nameController.text);
                Navigator.pop(context);
              }
            },
            child: Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showJoinRoomDialog(BuildContext context) {
    final codeController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.login, color: Colors.green),
            SizedBox(width: 8),
            Text('Join Room'),
          ],
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Enter the room code to join an existing room',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 16),
              TextFormField(
                controller: codeController,
                decoration: InputDecoration(
                  labelText: 'Room Code',
                  hintText: 'Enter 6-digit room code',
                  prefixIcon: Icon(Icons.vpn_key),
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.characters,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a room code';
                  }
                  if (value.length != 6) {
                    return 'Room code must be 6 characters';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final success = await context
                    .read<GroupService>()
                    .joinRoom(codeController.text.toUpperCase());

                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Successfully joined the room!'),
                      backgroundColor: Colors.green,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text('Room not found or you are already a member'),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            icon: Icon(Icons.login),
            label: Text('Join'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
