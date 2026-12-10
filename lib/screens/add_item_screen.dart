
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/item.dart';
import '../models/user.dart';
import '../services/database_service.dart';
import '../services/memora_gemini_service.dart';

class AddItemScreen extends StatefulWidget {
  final User user;

  const AddItemScreen({
    super.key,
    required this.user,
  });

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _locController = TextEditingController();

  final DatabaseService db = DatabaseService();
  final ImagePicker _picker = ImagePicker();
  final MemoraGeminiService _geminiService =
      MemoraGeminiService();

  XFile? _selectedImage;
  Uint8List? _imageBytes;

  MemoraAiResult? _aiResult;

  bool _isAnalyzing = false;
  bool _isSaving = false;

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Select a photograph from the gallery.
  Future<void> _pickImage() async {
    if (_isAnalyzing || _isSaving) return;

    try {
      final pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();

      if (!mounted) return;

      setState(() {
        _selectedImage = pickedFile;
        _imageBytes = bytes;
        _aiResult = null;
      });
    } catch (e) {
      _showMessage('Unable to upload image: $e');
    }
  }

  // Analyze a photograph using Gemini AI.
  Future<void> _analyzeWithGemini() async {
    if (_selectedImage == null ||
        _isAnalyzing ||
        _isSaving) {
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _aiResult = null;
    });

    try {
      final result = await _geminiService.describeImage(
        image: _selectedImage!,
        caregiverDescription: _descController.text,
      );

      if (!mounted) return;

      setState(() {
        _aiResult = result;
      });

      if (result.isOfflineFallback) {
        _showMessage(
          'Gemini is unavailable. Showing caregiver information.',
        );
      }
    } catch (e) {
      _showMessage('Gemini AI error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  // Apply AI description only after caregiver approval.
  void _useAiDescription() {
    final result = _aiResult;

    if (result == null || result.isOfflineFallback) {
      return;
    }

    setState(() {
      _descController.text = result.description;
    });

    _showMessage(
      'AI description added. Please review before saving.',
    );
  }

  // Save item to the user's SQLite records.
  Future<void> _saveItem() async {
    if (_isSaving || _isAnalyzing) return;

    final name = _nameController.text.trim();
    final description = _descController.text.trim();
    final location = _locController.text.trim();
    final userId = widget.user.id;

    if (name.isEmpty || location.isEmpty) {
      _showMessage(
        'Please enter an item name and location.',
      );
      return;
    }

    if (userId == null) {
      _showMessage(
        'User ID missing. Please log in again.',
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final newItem = Item(
        userId: userId,
        name: name,
        description: description,
        location: location,
        dateAdded: DateTime.now().toIso8601String(),

        // Web image persistence needs separate storage.
        imagePath: kIsWeb ? null : _selectedImage?.path,
      );

      await db.insertItem(newItem);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      _showMessage('Unable to save item: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _locController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Memora AI - Add Item'),
        backgroundColor: Colors.deepPurple,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Register a Belonging',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Upload a photograph and let Gemini AI '
              'suggest a description.',
              style: TextStyle(color: Colors.white70),
            ),

            const SizedBox(height: 24),

            TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Item Name',
                labelStyle: TextStyle(color: Colors.white70),
                prefixIcon: Icon(Icons.label),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: _locController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Last Recorded Location',
                labelStyle: TextStyle(color: Colors.white70),
                prefixIcon: Icon(Icons.location_on),
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: _descController,
              maxLines: 3,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Caregiver Description',
                hintText: 'Describe the item for offline use',
                hintStyle: TextStyle(color: Colors.white38),
                labelStyle: TextStyle(color: Colors.white70),
              ),
            ),

            const SizedBox(height: 25),

            // Image preview
            if (_imageBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _imageBytes!,
                  height: 200,
                  fit: BoxFit.contain,
                ),
              )
            else
              const Center(
                child: Text(
                  'No photograph selected',
                  style: TextStyle(color: Colors.white54),
                ),
              ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: _isSaving || _isAnalyzing
                  ? null
                  : _pickImage,
              icon: const Icon(Icons.image),
              label: const Text('Upload Photograph'),
            ),

            const SizedBox(height: 15),

            // Gemini AI analysis button
            ElevatedButton.icon(
              onPressed: _selectedImage == null ||
                      _isAnalyzing ||
                      _isSaving
                  ? null
                  : _analyzeWithGemini,
              icon: const Icon(Icons.auto_awesome),
              label: Text(
                _isAnalyzing
                    ? 'Analyzing...'
                    : 'Analyze with Gemini AI',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(16),
              ),
            ),

            if (_isAnalyzing) ...[
              const SizedBox(height: 18),
              const Center(
                child: CircularProgressIndicator(),
              ),
            ],

            // Gemini result or offline fallback
            if (_aiResult != null) ...[
              const SizedBox(height: 24),

              Card(
                color: Colors.deepPurple.shade900,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            _aiResult!.isOfflineFallback
                                ? Icons.wifi_off
                                : Icons.auto_awesome,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _aiResult!.isOfflineFallback
                                  ? 'AI Unavailable - Fallback'
                                  : 'Gemini AI Description',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      Text(
                        _aiResult!.description,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),

                      if (!_aiResult!.isOfflineFallback) ...[
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: _useAiDescription,
                          icon: const Icon(Icons.check),
                          label: const Text(
                            'Use AI Description',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 28),

            ElevatedButton.icon(
              onPressed: _isSaving || _isAnalyzing
                  ? null
                  : _saveItem,
              icon: const Icon(Icons.save),
              label: Text(
                _isSaving
                    ? 'Saving Item...'
                    : 'Save Item',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(17),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
