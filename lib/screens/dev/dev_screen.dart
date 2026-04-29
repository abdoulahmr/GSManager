import 'package:flutter/material.dart';
import '../../database/database_helper.dart';
import '../../utils/dev_utils.dart';

class DevScreen extends StatelessWidget {
  const DevScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Developer Options'),
        backgroundColor: Colors.purple,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Text(
            'Developer Options',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.purple),
          ),
          const SizedBox(height: 20),

          // --- Action 1: Seed Data ---
          _buildActionCard(
            context,
            title: 'Import Sample Data',
            description: 'Creates fake suppliers, inbounds, sales, and prices for testing.',
            icon: Icons.file_download,
            color: Colors.green,
            onTap: () async {
              try {
                await DevUtils.seedSampleData();
                if (context.mounted) {
                  // Note: We need to refresh providers manually
                  // This screen doesn't hold the providers directly, 
                  // but normally we would read them.
                  Navigator.pop(context); // Close dev screen
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error seeding data: $e')),
                );
              }
            },
          ),

          const SizedBox(height: 20),

          // --- Action 2: Reset Database ---
          _buildActionCard(
            context,
            title: 'Empty Database',
            description: 'WARNING: This deletes ALL data. App needs restart after.',
            icon: Icons.delete_forever,
            color: Colors.red,
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Confirm Deletion'),
                  content: const Text('This will wipe the database. Continue?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('DELETE', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              );

              if (confirm == true) {
                await DevUtils.resetDatabase();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Database deleted. Restart App.')),
                  );
                  // Optional: Force exit
                  // exit(0); 
                }
              }
            },
          ),

          const SizedBox(height: 20),

          // --- Info: DB Path ---
          Card(
            elevation: 2,
            child: ListTile(
              leading: const Icon(Icons.storage),
              title: const Text('Database Location'),
              subtitle: FutureBuilder(
                future: _getDbPath(),
                builder: (context, snapshot) => Text(
                  snapshot.hasData ? snapshot.data! : 'Loading...',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 4,
        color: color.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: color, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              Icon(icon, color: color, size: 40),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Future<String> _getDbPath() async {
    final db = await DatabaseHelper().database;
    return db.path;
  }
}