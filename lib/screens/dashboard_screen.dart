
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/user.dart';
import '../models/item.dart';
import '../services/database_service.dart';
import '../widgets/voice_command_widget.dart';

import 'add_item_screen.dart';
import '../features/memory/ui/memory_gallery_screen.dart'; // UC-03

class DashboardScreen extends StatefulWidget {
  final User user;

  const DashboardScreen({
    super.key,
    required this.user,
  });

  @override
  State<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Item> _items = [];

  final DatabaseService db = DatabaseService();

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  // Load belongings for the logged-in user.
  Future<void> _loadItems() async {
    final userId = widget.user.id;

    if (userId == null) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'User ID missing. Please log in again.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items = await db.getItemsByUserId(userId);

      if (!mounted) return;

      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading items: $e');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load belongings: $e';
      });
    }
  }

  // Open the Add Item screen with Gemini AI.
  Future<void> _openAddItem() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddItemScreen(
          user: widget.user,
        ),
      ),
    );

    if (!mounted) return;

    await _loadItems();
  }

  // Delete an existing belonging.
  Future<void> _deleteItem(int id) async {
    try {
      await db.deleteItem(id);
      await _loadItems();
    } catch (e) {
      debugPrint('Error deleting item: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete item: $e'),
        ),
      );
    }
  }

  // Display saved images on supported platforms.
  Widget _buildItemImage(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return const Icon(
        Icons.photo,
        color: Colors.white38,
        size: 45,
      );
    }

    // Browser file paths cannot be opened with Image.file.
    if (kIsWeb) {
      return const Icon(
        Icons.image,
        color: Colors.white54,
        size: 45,
      );
    }

    return Image.file(
      File(imagePath),
      width: 50,
      height: 50,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return const Icon(
          Icons.broken_image,
          color: Colors.white54,
          size: 45,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,

      // Dashboard navigation
      appBar: AppBar(
        title: Text(
          'Welcome, ${widget.user.username}',
        ),
        backgroundColor: Colors.deepPurple,

        actions: [
          // Gemini AI feature
          IconButton(
            tooltip: 'Memora Gemini AI',
            icon: const Icon(
              Icons.auto_awesome,
              color: Colors.white,
            ),
            onPressed: _openAddItem,
          ),

          // UC-03: patient's memories
          IconButton(
            tooltip: 'My Memories',
            icon: const Icon(
              Icons.photo_library,
              color: Colors.white,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => MemoryGalleryScreen(
                  patientId: widget.user.id.toString(),
                ),
              ),
            ),
          ),

          // Add new item
          IconButton(
            tooltip: 'Add Item',
            icon: const Icon(
              Icons.add,
              color: Colors.white,
            ),
            onPressed: _openAddItem,
          ),
        ],
      ),

      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )

          // Display database errors.
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 50,
                          color: Colors.redAccent,
                        ),

                        const SizedBox(height: 15),

                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                          ),
                        ),

                        const SizedBox(height: 15),

                        ElevatedButton(
                          onPressed: _loadItems,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )

              // Empty dashboard.
              : _items.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.memory,
                                size: 100,
                                color: Colors.white54,
                              ),

                              const SizedBox(height: 20),

                              const Text(
                                "Let's start tracking your memories!",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 20,
                                  color: Colors.white,
                                ),
                              ),

                              const SizedBox(height: 30),

                              // Existing voice feature
                              VoiceCommandWidget(
                                user: widget.user,
                              ),

                              const SizedBox(height: 30),

                              // Quick access to Gemini AI
                              ElevatedButton.icon(
                                onPressed: _openAddItem,
                                icon: const Icon(
                                  Icons.auto_awesome,
                                ),
                                label: const Text(
                                  'Try Memora Gemini AI',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.deepPurple,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.all(16),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )

                  // Display registered belongings.
                  : ListView.builder(
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];

                        return ListTile(
                          leading: _buildItemImage(
                            item.imagePath,
                          ),

                          title: Text(
                            item.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),

                          subtitle: Text(
                            'At: ${item.location}',
                            style: const TextStyle(
                              color: Colors.white54,
                            ),
                          ),

                          trailing: IconButton(
                            tooltip: 'Delete item',
                            icon: const Icon(
                              Icons.delete,
                              color: Colors.redAccent,
                            ),
                            onPressed: item.id == null
                                ? null
                                : () => _deleteItem(item.id!),
                          ),
                        );
                      },
                    ),
    );
  }
}
