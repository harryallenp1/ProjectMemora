import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/item.dart';
import '../models/user.dart';
import '../services/database_service.dart';
import '../services/memora_gemini_service.dart';
import '../theme/memora_theme.dart';

class AddItemScreen extends StatefulWidget {
  final User user;

  const AddItemScreen({
    super.key,
    required this.user,
  });

  @override
  State<AddItemScreen> createState() =>
      _AddItemScreenState();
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
  bool _isPicking = false;

  bool get _busy =>
      _isAnalyzing || _isSaving || _isPicking;

  // ==========================================
  // SHOW MESSAGE
  // ==========================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ==========================================
  // IMAGE UPLOAD
  // ==========================================

  Future<void> _pickImage() async {
    if (_busy) return;

    setState(() {
      _isPicking = true;
    });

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
    } finally {
      if (mounted) {
        setState(() {
          _isPicking = false;
        });
      }
    }
  }

  // ==========================================
  // GEMINI AI ANALYSIS
  // ==========================================

  Future<void> _analyzeWithGemini() async {
    if (_selectedImage == null || _busy) {
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _aiResult = null;
    });

    try {
      final result =
          await _geminiService.describeImage(
        image: _selectedImage!,
        caregiverDescription: _descController.text,
      );

      if (!mounted) return;

      setState(() {
        _aiResult = result;
      });

      if (result.isOfflineFallback) {
        _showMessage(
          'Gemini is unavailable. '
          'Showing caregiver information.',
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

  // ==========================================
  // APPLY AI DESCRIPTION
  // ==========================================

  void _useAiDescription() {
    final result = _aiResult;

    if (_busy ||
        result == null ||
        result.isOfflineFallback) {
      return;
    }

    setState(() {
      _descController.text = result.description;
    });

    _showMessage(
      'AI description added. '
      'Please review before saving.',
    );
  }

  // ==========================================
  // SAVE ITEM TO SQLITE
  // ==========================================

  Future<void> _saveItem() async {
    if (_busy) return;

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

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {
      final newItem = Item(
        userId: userId,
        name: name,
        description: description,
        location: location,

        dateAdded:
            DateTime.now().toIso8601String(),

        // Persist the uploaded photo in SQLite on web.
        // Native platforms keep the existing file-path behavior.
        imagePath: kIsWeb
            ? (_imageBytes == null
                ? null
                : 'data:application/octet-stream;base64,${base64Encode(_imageBytes!)}')
            : _selectedImage?.path,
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

  // ==========================================
  // MAIN SCREEN
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MemoraTheme.background,

      appBar: _buildAppBar(),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop =
                constraints.maxWidth >= 1000;

            final padding =
                constraints.maxWidth < 600
                    ? 16.0
                    : 32.0;

            return SingleChildScrollView(
              padding: EdgeInsets.all(padding),

              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 1250,
                  ),

                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.stretch,

                    children: [
                      _buildWelcomeBanner(),

                      const SizedBox(height: 28),

                      if (isDesktop)
                        Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,

                          children: [
                            Expanded(
                              flex: 10,
                              child: _buildItemDetails(),
                            ),

                            const SizedBox(width: 24),

                            Expanded(
                              flex: 9,
                              child:
                                  _buildVisualMemory(),
                            ),
                          ],
                        )
                      else
                        Column(
                          children: [
                            _buildItemDetails(),

                            const SizedBox(height: 20),

                            _buildVisualMemory(),
                          ],
                        ),

                      const SizedBox(height: 28),

                      _buildBottomActions(),

                      const SizedBox(height: 28),

                      const Text(
                        'Memora • Recall. Organize. Thrive.',
                        textAlign: TextAlign.center,

                        style: TextStyle(
                          color: MemoraTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ==========================================
  // APP BAR
  // ==========================================

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      toolbarHeight: 76,

      backgroundColor: MemoraTheme.background,
      foregroundColor: MemoraTheme.textDark,

      elevation: 0,

      leading: IconButton(
        tooltip: 'Back to dashboard',

        onPressed: _busy
            ? null
            : () => Navigator.pop(context),

        icon: const Icon(
          Icons.arrow_back_rounded,
          color: MemoraTheme.primary,
        ),
      ),

      title: Row(
        children: [
          Container(
            width: 42,
            height: 42,

            decoration: BoxDecoration(
              color: MemoraTheme.primary,

              borderRadius:
                  BorderRadius.circular(13),
            ),

            child: const Icon(
              Icons.auto_awesome_rounded,
              color: MemoraTheme.gold,
              size: 24,
            ),
          ),

          const SizedBox(width: 12),

          const Flexible(
            child: Text(
              'memora',
              overflow: TextOverflow.ellipsis,

              style: TextStyle(
                color: MemoraTheme.textDark,
                fontSize: 27,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.2,
              ),
            ),
          ),
        ],
      ),

      actions: [
        if (MediaQuery.of(context).size.width > 600)
          const Padding(
            padding: EdgeInsets.only(right: 30),

            child: Center(
              child: Text(
                'My belongings / Add item',

                style: TextStyle(
                  color: MemoraTheme.textMuted,
                  fontSize: 14,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // WELCOME BANNER
  // ==========================================

  Widget _buildWelcomeBanner() {
    return Container(
      padding: const EdgeInsets.all(30),

      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,

          colors: [
            Color(0xFF183C36),
            MemoraTheme.forest,
            MemoraTheme.primary,
          ],
        ),

        borderRadius: BorderRadius.circular(26),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: MemoraTheme.gold,
                size: 22,
              ),

              SizedBox(width: 10),

              Expanded(
                child: Text(
                  'GEMINI AI VISUAL MEMORY ASSISTANCE',

                  style: TextStyle(
                    color: MemoraTheme.gold,
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          const Text(
            'Remember what matters.',

            style: TextStyle(
              color: Colors.white,
              fontSize: 36,
              height: 1.15,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'Save your belongings with photographs, '
            'locations and AI-assisted descriptions.',

            style: TextStyle(
              color: Color(0xFFE0EDE5),
              fontSize: 17,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // REUSABLE CARD
  // ==========================================

  Widget _panel({
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),

      decoration: BoxDecoration(
        color: MemoraTheme.surface,

        borderRadius: BorderRadius.circular(24),

        border: Border.all(
          color: MemoraTheme.border,
        ),

        boxShadow: const [
          BoxShadow(
            color: Color(0x09233C38),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,

        children: children,
      ),
    );
  }

  // ==========================================
  // SECTION TITLE
  // ==========================================

  Widget _sectionTitle(
    String title,
    String subtitle,
  ) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Text(
          title,

          style: const TextStyle(
            color: MemoraTheme.textDark,
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          subtitle,

          style: const TextStyle(
            color: MemoraTheme.textMuted,
            fontSize: 15,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  // ==========================================
  // ITEM DETAILS PANEL
  // ==========================================

  Widget _buildItemDetails() {
    return _panel(
      children: [
        _sectionTitle(
          'Item details',
          'Tell us about your belonging.',
        ),

        const SizedBox(height: 26),

        _buildInput(
          label: 'Item name *',
          hint: 'e.g. Car keys',
          controller: _nameController,
          icon: Icons.label_outline_rounded,
        ),

        const SizedBox(height: 22),

        _buildInput(
          label: 'Last recorded location *',
          hint: 'e.g. Living room table',
          controller: _locController,
          icon: Icons.location_on_outlined,
        ),

        const SizedBox(height: 22),

        _buildInput(
          label: 'Caregiver description',
          hint: 'Add familiar details to help '
              'recognize this belonging...',
          controller: _descController,
          icon: Icons.description_outlined,
          maxLines: 5,
        ),

        const SizedBox(height: 10),

        const Text(
          '* Required fields',

          style: TextStyle(
            color: MemoraTheme.textMuted,
            fontSize: 12,
          ),
        ),

        const SizedBox(height: 24),

        Container(
          padding: const EdgeInsets.all(18),

          decoration: BoxDecoration(
            color: MemoraTheme.softGreen,

            borderRadius:
                BorderRadius.circular(16),
          ),

          child: const Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                color: MemoraTheme.primary,
                size: 25,
              ),

              SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [
                    Text(
                      'A little memory tip',

                      style: TextStyle(
                        color: MemoraTheme.textDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),

                    SizedBox(height: 8),

                    Text(
                      'Adding a familiar location and '
                      'a photograph can make belongings '
                      'easier to recognize and remember.',

                      style: TextStyle(
                        color: MemoraTheme.textMuted,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==========================================
  // CUSTOM INPUT FIELD
  // ==========================================

  Widget _buildInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [
        Text(
          label,

          style: const TextStyle(
            color: MemoraTheme.textDark,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),

        const SizedBox(height: 10),

        TextField(
          controller: controller,
          maxLines: maxLines,
          enabled: !_busy,

          textInputAction: maxLines == 1
              ? TextInputAction.next
              : TextInputAction.newline,

          style: const TextStyle(
            color: MemoraTheme.textDark,
            fontSize: 16,
          ),

          decoration: InputDecoration(
            hintText: hint,

            hintStyle: const TextStyle(
              color: MemoraTheme.textMuted,
              fontSize: 15,
            ),

            filled: true,
            fillColor: const Color(0xFFFBFCFA),

            prefixIcon: Icon(
              icon,
              color: MemoraTheme.primary,
            ),

            contentPadding:
                const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 18,
            ),

            border: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: MemoraTheme.border,
              ),
            ),

            enabledBorder: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: MemoraTheme.border,
              ),
            ),

            focusedBorder: OutlineInputBorder(
              borderRadius:
                  BorderRadius.circular(14),

              borderSide: const BorderSide(
                color: MemoraTheme.primary,
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================
  // VISUAL MEMORY PANEL
  // ==========================================

  Widget _buildVisualMemory() {
    return _panel(
      children: [
        _sectionTitle(
          'Visual memory',
          'Upload a photograph of your belonging.',
        ),

        const SizedBox(height: 24),

        _buildImagePreview(),

        const SizedBox(height: 18),

        FilledButton.icon(
          onPressed: _busy ? null : _pickImage,

          icon: const Icon(
            Icons.upload_rounded,
          ),

          label: Text(
            _isPicking
                ? 'Opening gallery...'
                : _selectedImage == null
                    ? 'Choose photograph'
                    : 'Change photograph',
          ),

          style: FilledButton.styleFrom(
            backgroundColor: MemoraTheme.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 54),
          ),
        ),

        const SizedBox(height: 24),

        _buildGeminiPanel(),

        if (_aiResult != null) ...[
          const SizedBox(height: 20),

          _buildAiResult(),
        ],
      ],
    );
  }

  // ==========================================
  // IMAGE PREVIEW
  // ==========================================

  Widget _buildImagePreview() {
    return Container(
      width: double.infinity,
      height: 260,

      decoration: BoxDecoration(
        color: MemoraTheme.background,

        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: MemoraTheme.border,
          width: 1.5,
        ),
      ),

      clipBehavior: Clip.antiAlias,

      child: _imageBytes != null
          ? Stack(
              fit: StackFit.expand,

              children: [
                Image.memory(
                  _imageBytes!,
                  fit: BoxFit.contain,

                  errorBuilder:
                      (context, error, stackTrace) {
                    return const Center(
                      child: Text(
                        'Unable to preview photograph.',

                        style: TextStyle(
                          color: MemoraTheme.textMuted,
                        ),
                      ),
                    );
                  },
                ),

                Positioned(
                  top: 12,
                  right: 12,

                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),

                    child: IconButton(
                      tooltip: 'Remove photograph',

                      onPressed: _busy
                          ? null
                          : () {
                              setState(() {
                                _selectedImage = null;
                                _imageBytes = null;
                                _aiResult = null;
                              });
                            },

                      icon: const Icon(
                        Icons.close_rounded,
                        color: MemoraTheme.textDark,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : InkWell(
              onTap: _busy ? null : _pickImage,

              child: const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),

                  child: Column(
                    mainAxisAlignment:
                        MainAxisAlignment.center,

                    children: [
                      CircleAvatar(
                        radius: 38,

                        backgroundColor:
                            MemoraTheme.softGreen,

                        child: Icon(
                          Icons.add_photo_alternate_outlined,
                          color: MemoraTheme.primary,
                          size: 36,
                        ),
                      ),

                      SizedBox(height: 18),

                      Text(
                        'Upload a photograph',

                        style: TextStyle(
                          color: MemoraTheme.textDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),

                      SizedBox(height: 8),

                      Text(
                        'Choose an image from your device.',
                        textAlign: TextAlign.center,

                        style: TextStyle(
                          color: MemoraTheme.textMuted,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  // ==========================================
  // GEMINI AI ASSISTANCE PANEL
  // ==========================================

  Widget _buildGeminiPanel() {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: MemoraTheme.softGreen,

        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: MemoraTheme.border,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,

        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,

                decoration: BoxDecoration(
                  color: MemoraTheme.primary,

                  borderRadius:
                      BorderRadius.circular(13),
                ),

                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: MemoraTheme.gold,
                  size: 25,
                ),
              ),

              const SizedBox(width: 12),

              const Expanded(
                child: Text(
                  'Gemini AI assistance',

                  style: TextStyle(
                    color: MemoraTheme.textDark,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Text(
            'Let Gemini analyze your photograph and '
            'suggest a helpful description of your '
            'belonging.',

            style: TextStyle(
              color: MemoraTheme.textMuted,
              fontSize: 14,
              height: 1.6,
            ),
          ),

          const SizedBox(height: 18),

          FilledButton.icon(
            onPressed:
                _selectedImage == null || _busy
                    ? null
                    : _analyzeWithGemini,

            icon: _isAnalyzing
                ? const SizedBox(
                    height: 18,
                    width: 18,

                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: MemoraTheme.primary,
                    ),
                  )
                : const Icon(
                    Icons.auto_awesome_rounded,
                  ),

            label: Text(
              _isAnalyzing
                  ? 'Analyzing photograph...'
                  : 'Analyze with Gemini AI',
            ),

            style: FilledButton.styleFrom(
              backgroundColor: MemoraTheme.forest,
              foregroundColor: Colors.white,

              minimumSize: const Size(0, 54),
            ),
          ),

          if (_selectedImage == null) ...[
            const SizedBox(height: 12),

            const Text(
              'Upload a photograph to enable AI analysis.',
              textAlign: TextAlign.center,

              style: TextStyle(
                color: MemoraTheme.textMuted,
                fontSize: 12,
              ),
            ),
          ],

          if (_isAnalyzing) ...[
            const SizedBox(height: 18),

            const LinearProgressIndicator(
              color: MemoraTheme.primary,
              backgroundColor: Colors.white,
            ),

            const SizedBox(height: 12),

            const Text(
              'Gemini is preparing your description...',
              textAlign: TextAlign.center,

              style: TextStyle(
                color: MemoraTheme.textMuted,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // AI RESULT / OFFLINE FALLBACK
  // ==========================================

  Widget _buildAiResult() {
    final result = _aiResult!;

    final isFallback = result.isOfflineFallback;

    final accentColor = isFallback
        ? const Color(0xFF99631B)
        : MemoraTheme.primary;

    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: isFallback
            ? const Color(0xFFFFF5E2)
            : MemoraTheme.background,

        borderRadius: BorderRadius.circular(18),

        border: Border.all(
          color: isFallback
              ? const Color(0xFFE5D1A5)
              : MemoraTheme.border,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.stretch,

        children: [
          Row(
            children: [
              Icon(
                isFallback
                    ? Icons.wifi_off_rounded
                    : Icons.auto_awesome_rounded,

                color: accentColor,
                size: 24,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  isFallback
                      ? 'AI unavailable — offline fallback'
                      : 'Gemini AI description',

                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Text(
            result.description,

            style: const TextStyle(
              color: MemoraTheme.textDark,
              fontSize: 16,
              height: 1.7,
            ),
          ),

          if (!isFallback) ...[
            const SizedBox(height: 18),

            const Text(
              'Please review the AI-generated '
              'description for accuracy before using it.',

              style: TextStyle(
                color: MemoraTheme.textMuted,
                fontSize: 13,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 16),

            FilledButton.icon(
              onPressed:
                  _busy ? null : _useAiDescription,

              icon: const Icon(
                Icons.check_circle_outline,
              ),

              label: const Text(
                'Use AI description',
              ),

              style: FilledButton.styleFrom(
                backgroundColor: MemoraTheme.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 52),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // SAVE AND CANCEL BUTTONS
  // ==========================================

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: MemoraTheme.surface,

        borderRadius: BorderRadius.circular(20),

        border: Border.all(
          color: MemoraTheme.border,
        ),
      ),

      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 560;

          final cancelButton = OutlinedButton(
            onPressed: _busy
                ? null
                : () => Navigator.pop(context),

            style: OutlinedButton.styleFrom(
              foregroundColor: MemoraTheme.primary,

              minimumSize: const Size(0, 54),

              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 16,
              ),
            ),

            child: const Text('Cancel'),
          );

          final saveButton = FilledButton.icon(
            onPressed: _busy ? null : _saveItem,

            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,

                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: MemoraTheme.primary,
                    ),
                  )
                : const Icon(
                    Icons.save_outlined,
                  ),

            label: Text(
              _isSaving
                  ? 'Saving belonging...'
                  : 'Save belonging',
            ),

            style: FilledButton.styleFrom(
              backgroundColor: MemoraTheme.primary,
              foregroundColor: Colors.white,

              minimumSize: const Size(0, 54),

              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 16,
              ),
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment:
                  CrossAxisAlignment.stretch,

              children: [
                saveButton,

                const SizedBox(height: 12),

                cancelButton,
              ],
            );
          }

          return Row(
            children: [
              cancelButton,

              const Spacer(),

              saveButton,
            ],
          );
        },
      ),
    );
  }
}
