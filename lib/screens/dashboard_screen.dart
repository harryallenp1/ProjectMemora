import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/user.dart';
import '../models/item.dart';
import '../services/database_service.dart';
import '../services/auth_service.dart';
import '../widgets/voice_command_widget.dart';

import 'add_item_screen.dart';
import 'login_screen.dart';

import '../features/memory/ui/memory_gallery_screen.dart';
import '../theme/memora_theme.dart';

class DashboardScreen extends StatefulWidget {
  final User user;
  final String? firebaseUid;

  const DashboardScreen({
    super.key,
    required this.user,
    this.firebaseUid,
  });

  @override
  State<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState
    extends State<DashboardScreen> {
  List<Item> _items = [];
  List<VoiceRecord> _voiceRecords = [];

  final DatabaseService db = DatabaseService();

  bool _isLoading = true;
  bool _loggingOut = false;
  bool _showBelongings = false;
  bool _showVoiceRecords = false;
  bool _loadingVoiceRecords = false;

  int _voiceLoadGeneration = 0;

  String? _errorMessage;
  String? _voiceError;

  final _voiceKey = GlobalKey();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();

    _loadItems();
    _loadVoiceRecords();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // LOAD BELONGINGS

  Future<void> _loadItems() async {
    final userId = widget.user.id;

    if (!mounted) return;

    if (userId == null) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'User ID missing. Please log in again.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final items =
          await db.getItemsByUserId(userId);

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
        _errorMessage =
            'Unable to load belongings.';
      });
    }
  }

  // LOAD VOICE RECORDS

  Future<void> _loadVoiceRecords() async {
    if (!mounted) return;

    final generation = ++_voiceLoadGeneration;
    final userId = widget.user.id;

    if (userId == null) {
      setState(() {
        _voiceError =
            'Please sign in again to view your voice records.';
        _loadingVoiceRecords = false;
      });

      return;
    }

    setState(() {
      _loadingVoiceRecords = true;
      _voiceError = null;
    });

    try {
      final records =
          await db.getVoiceRecordsByUserId(userId);

      if (!mounted ||
          generation != _voiceLoadGeneration) {
        return;
      }

      setState(() {
        _voiceRecords = records;
        _loadingVoiceRecords = false;
      });
    } catch (_) {
      if (!mounted ||
          generation != _voiceLoadGeneration) {
        return;
      }

      setState(() {
        _loadingVoiceRecords = false;
        _voiceError =
            'Unable to load voice records.';
      });
    }
  }

  // ADD ITEM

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

  // DELETE ITEM

  Future<void> _deleteItem(int id) async {
    try {
      await db.deleteItem(id);
      await _loadItems();
    } catch (e) {
      debugPrint('Error deleting item: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete item.'),
        ),
      );
    }
  }

  Future<void> _confirmDelete(Item item) async {
    final id = item.id;

    if (id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete item?'),
        content: Text(
          'Delete "${item.name}" from your belongings?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (mounted && confirmed == true) {
      await _deleteItem(id);
    }
  }

  // DELETE VOICE RECORD

  Future<void> _confirmDeleteVoiceRecord(
    VoiceRecord record,
  ) async {
    final userId = widget.user.id;

    if (userId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete voice record?'),
        content: const Text(
          'This saved transcript will be removed from your records.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    try {
      await db.deleteVoiceRecord(
        userId: userId,
        recordId: record.id,
      );

      await _loadVoiceRecords();
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to delete the voice record.',
          ),
        ),
      );
    }
  }

  // FIREBASE LOGOUT

  Future<void> _logout() async {
    if (_loggingOut) return;

    setState(() {
      _loggingOut = true;
    });

    try {
      await AuthService().logout();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to sign out. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loggingOut = false;
        });
      }
    }
  }

  // MEMORY GALLERY

  void _openMemoryGallery() {
    final uid = widget.firebaseUid;

    if (uid == null || uid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please sign in to access your memories.',
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MemoryGalleryScreen(
          patientId: uid,
        ),
      ),
    );
  }

  // DASHBOARD NAVIGATION

  void _goToTopAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(0);
        }
      },
    );

    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _goHome() {
    if (_showBelongings || _showVoiceRecords) {
      setState(() {
        _showBelongings = false;
        _showVoiceRecords = false;
      });
    }

    _goToTopAfterLayout();
  }

  void _goTo(GlobalKey key) {
    if (_showBelongings || _showVoiceRecords) {
      setState(() {
        _showBelongings = false;
        _showVoiceRecords = false;
      });
    }

    WidgetsBinding.instance.addPostFrameCallback(
      (_) {
        if (!mounted) return;

        final target = key.currentContext;

        if (target != null) {
          Scrollable.ensureVisible(
            target,
            duration: const Duration(
              milliseconds: 350,
            ),
            curve: Curves.easeInOut,
          );
        }
      },
    );

    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _openBelongings() {
    setState(() {
      _showBelongings = true;
      _showVoiceRecords = false;
    });

    _goToTopAfterLayout();
  }

  void _openVoiceRecords() {
    setState(() {
      _showVoiceRecords = true;
      _showBelongings = false;
    });

    _loadVoiceRecords();
    _goToTopAfterLayout();
  }

  // DISPLAY ITEM PHOTO

  Widget _buildItemImage(
    String? path, {
    double width = 64,
    double height = 64,
    BoxFit fit = BoxFit.cover,
  }) {
    final placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: MemoraTheme.softGreen,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Icon(
        Icons.photo_outlined,
        color: MemoraTheme.primary,
      ),
    );

    if (path == null || path.isEmpty) {
      return placeholder;
    }

    Widget? photo;

    if (path.startsWith('data:') &&
        path.contains(';base64,')) {
      try {
        final bytes = base64Decode(
          path.substring(path.indexOf(',') + 1),
        );

        photo = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) =>
              placeholder,
        );
      } catch (_) {
        return placeholder;
      }
    } else if (!kIsWeb) {
      photo = Image.file(
        File(path),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) =>
            placeholder,
      );
    }

    if (photo == null) {
      return placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: photo,
    );
  }

  // ITEM DETAILS

  void _openItemDetails(Item item) {
    final String? savedDescription =
        item.description;

    final description =
        savedDescription?.trim() ?? '';

    final String? savedDate = item.dateAdded;
    final dateText = savedDate ?? '';
    final date = DateTime.tryParse(dateText);

    final dateLabel = date == null
        ? (dateText.isEmpty
            ? 'Not recorded'
            : dateText)
        : MaterialLocalizations.of(context)
            .formatFullDate(date.toLocal());

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(item.name),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.imagePath != null &&
                    item.imagePath!.isNotEmpty) ...[
                  _buildItemImage(
                    item.imagePath,
                    width: double.infinity,
                    height: 240,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 20),
                ],

                const Text(
                  'Last recorded location',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  item.location ??
                      'Location not recorded',
                  style: const TextStyle(
                    fontSize: 18,
                  ),
                ),

                const SizedBox(height: 20),

                const Text(
                  'Description',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  description.isEmpty
                      ? 'No description saved.'
                      : description,
                ),

                const SizedBox(height: 20),

                const Text(
                  'Date added',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(dateLabel),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // SHARED MEMORA PANELS

  Widget _panel(Widget child, {Key? key}) {
    return Container(
      key: key,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: MemoraTheme.surface,
        border: Border.all(
          color: MemoraTheme.border,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: child,
    );
  }

  Widget _action(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback tap,
  ) {
    return Material(
      color: MemoraTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(
          color: MemoraTheme.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Container(
                padding:
                    const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: MemoraTheme.softGreen,
                  borderRadius:
                      BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: MemoraTheme.primary,
                  size: 26,
                ),
              ),

              const SizedBox(height: 16),

              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: MemoraTheme.textDark,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 15,
                  color: MemoraTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // LEFT SIDEBAR

  Widget _sidebar() {
    return Container(
      width: 238,
      decoration: const BoxDecoration(
        color: MemoraTheme.surface,
        border: Border(
          right: BorderSide(
            color: MemoraTheme.border,
          ),
        ),
      ),
      child: Material(
        color: MemoraTheme.surface,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'WORKSPACE',
                style: TextStyle(
                  color: MemoraTheme.textMuted,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ),

            ListTile(
              leading: const Icon(
                Icons.dashboard_outlined,
              ),
              title: const Text('Overview'),
              selected: !_showBelongings &&
                  !_showVoiceRecords,
              onTap: _goHome,
            ),

            ListTile(
              leading: const Icon(
                Icons.inventory_2_outlined,
              ),
              title: const Text('My belongings'),
              selected: _showBelongings,
              onTap: _openBelongings,
            ),

            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
              ),
              title: const Text('My memories'),
              onTap: _openMemoryGallery,
            ),

            ListTile(
              leading: const Icon(
                Icons.auto_awesome,
              ),
              title: const Text('Gemini AI'),
              onTap: _openAddItem,
            ),

            ListTile(
              leading: const Icon(
                Icons.mic_none,
              ),
              title: const Text(
                'Voice assistant',
              ),
              onTap: () => _goTo(_voiceKey),
            ),

            ListTile(
              leading: const Icon(
                Icons.history,
              ),
              title: const Text(
                'Voice records',
              ),
              selected: _showVoiceRecords,
              onTap: _openVoiceRecords,
            ),

            const Divider(),

            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Sign out'),
              onTap:
                  _loggingOut ? null : _logout,
            ),
          ],
        ),
      ),
    );
  }

  // WELCOME BANNER

  Widget _welcome() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            MemoraTheme.forest,
            MemoraTheme.primary,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          const Text(
            'YOUR PERSONAL MEMORY SPACE',
            style: TextStyle(
              color: MemoraTheme.gold,
              fontSize: 12,
              letterSpacing: 1.5,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 18),

          Text(
            'Welcome back, ${widget.user.username}!',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Keep your memories close and find the things that matter most.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 22),

          FilledButton.icon(
            onPressed: _openAddItem,
            icon: const Icon(Icons.add),
            label: const Text('Add an item'),
            style: FilledButton.styleFrom(
              backgroundColor: MemoraTheme.gold,
              foregroundColor: MemoraTheme.forest,
            ),
          ),
        ],
      ),
    );
  }

  // SAVED BELONGINGS

  Widget _belongings() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_errorMessage != null) {
      return _panel(
        Column(
          children: [
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _loadItems,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_items.isEmpty) {
      return _panel(
        Column(
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 48,
              color: MemoraTheme.primary,
            ),
            const SizedBox(height: 14),
            const Text(
              'Your story starts here.',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add your first item to keep track of your belongings.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _openAddItem,
              icon: const Icon(Icons.add),
              label: const Text(
                'Add your first item',
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _items.map((item) {
        return Padding(
          padding: const EdgeInsets.only(
            bottom: 12,
          ),
          child: Material(
            color: MemoraTheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(22),
              side: const BorderSide(
                color: MemoraTheme.border,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              children: [
                Expanded(
                  child: ListTile(
                    contentPadding:
                        const EdgeInsets.all(16),
                    leading: _buildItemImage(
                      item.imagePath,
                    ),
                    title: Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      'At: ${item.location ?? 'Not recorded'}',
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                    ),
                    onTap: () =>
                        _openItemDetails(item),
                  ),
                ),

                IconButton(
                  tooltip: 'Delete item',
                  onPressed: item.id == null
                      ? null
                      : () => _confirmDelete(item),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                ),

                const SizedBox(width: 12),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // VOICE RECORD DATE AND TIME

  String _voiceDateLabel(VoiceRecord record) {
    final date = record.createdAt.toLocal();

    final localizations =
        MaterialLocalizations.of(context);

    return '${localizations.formatFullDate(date)} • '
        '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  // SAVED VOICE RECORDS

  Widget _voiceHistory() {
    if (_loadingVoiceRecords) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_voiceError != null) {
      return _panel(
        Column(
          children: [
            Text(_voiceError!),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _loadVoiceRecords,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_voiceRecords.isEmpty) {
      return _panel(
        Column(
          children: [
            const Icon(
              Icons.mic_none,
              size: 48,
              color: MemoraTheme.primary,
            ),

            const SizedBox(height: 12),

            const Text(
              'No voice records yet',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Tap the microphone and speak to save your first entry.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            FilledButton.icon(
              onPressed: () => _goTo(_voiceKey),
              icon: const Icon(Icons.mic_none),
              label: const Text(
                'Open voice assistant',
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _voiceRecords.map((record) {
        return Padding(
          padding: const EdgeInsets.only(
            bottom: 12,
          ),
          child: _panel(
            Row(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: MemoraTheme.softGreen,
                    borderRadius:
                        BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.mic_none,
                    color: MemoraTheme.primary,
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        record.transcript,
                        style: const TextStyle(
                          fontSize: 19,
                          color:
                              MemoraTheme.textDark,
                          fontWeight:
                              FontWeight.w600,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        _voiceDateLabel(record),
                        style: const TextStyle(
                          color:
                              MemoraTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

                IconButton(
                  tooltip: 'Delete voice record',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                  onPressed: () =>
                      _confirmDeleteVoiceRecord(
                    record,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // MAIN DASHBOARD

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MemoraTheme.background,

      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: MemoraTheme.background,

        title: const Row(
          children: [
            Icon(
              Icons.auto_awesome,
              color: MemoraTheme.primary,
            ),

            SizedBox(width: 10),

            Text(
              'memora',
              style: TextStyle(
                color: MemoraTheme.textDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),

        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _showVoiceRecords
                ? (_loadingVoiceRecords
                    ? null
                    : _loadVoiceRecords)
                : (_isLoading
                    ? null
                    : _loadItems),
            icon: const Icon(Icons.refresh),
          ),

          IconButton(
            tooltip: 'Sign out',
            onPressed:
                _loggingOut ? null : _logout,
            icon: const Icon(Icons.logout),
          ),

          const SizedBox(width: 8),
        ],
      ),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, bounds) {
            return Row(
              children: [
                if (bounds.maxWidth >= 1050)
                  _sidebar(),

                Expanded(
                  child: SingleChildScrollView(
                    controller: _scroll,

                    padding: EdgeInsets.all(
                      bounds.maxWidth < 600
                          ? 16
                          : 28,
                    ),

                    child: Center(
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(
                          maxWidth: 1200,
                        ),

                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .stretch,

                          children:
                              _showVoiceRecords
                                  ? _voiceRecordsPage()
                                  : _showBelongings
                                      ? _belongingsPage()
                                      : _overviewPage(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // BACK TO OVERVIEW BUTTON

  Widget _backButton() {
    return Align(
      alignment: Alignment.centerLeft,

      child: TextButton.icon(
        onPressed: _goHome,
        icon: const Icon(Icons.arrow_back),
        label: const Text(
          'Back to overview',
        ),
      ),
    );
  }

  // VOICE RECORDS PAGE

  List<Widget> _voiceRecordsPage() {
    return [
      _backButton(),

      const SizedBox(height: 12),

      const Text(
        'Voice records',
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
        ),
      ),

      const SizedBox(height: 8),

      const Text(
        'Your saved spoken memories and commands.',
      ),

      const SizedBox(height: 18),

      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () => _goTo(_voiceKey),
          icon: const Icon(Icons.mic_none),
          label: const Text('New voice entry'),
        ),
      ),

      const SizedBox(height: 24),

      _voiceHistory(),
    ];
  }

  // MY BELONGINGS PAGE

  List<Widget> _belongingsPage() {
    return [
      _backButton(),

      const SizedBox(height: 12),

      const Text(
        'My belongings',
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w800,
        ),
      ),

      const SizedBox(height: 8),

      Text(
        _isLoading
            ? 'Loading belongings...'
            : _errorMessage != null
                ? 'Unable to load belongings'
                : '${_items.length} saved belongings',
      ),

      const SizedBox(height: 20),

      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: _openAddItem,
          icon: const Icon(Icons.add),
          label: const Text('Add an item'),
        ),
      ),

      const SizedBox(height: 24),

      _belongings(),
    ];
  }

  // OVERVIEW PAGE

  List<Widget> _overviewPage() {
    return [
      _welcome(),

      const SizedBox(height: 28),

      const Text(
        'Quick actions',
        style: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.bold,
        ),
      ),

      const SizedBox(height: 16),

      LayoutBuilder(
        builder: (context, box) {
          final columns = box.maxWidth >= 1000
              ? 4
              : box.maxWidth >= 480
                  ? 2
                  : 1;

          final width =
              (box.maxWidth -
                  16 * (columns - 1)) /
              columns;

          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              SizedBox(
                width: width,
                child: _action(
                  Icons.auto_awesome,
                  'Gemini AI',
                  'Understand your photos.',
                  _openAddItem,
                ),
              ),

              SizedBox(
                width: width,
                child: _action(
                  Icons.photo_library_outlined,
                  'My memories',
                  'Revisit meaningful moments.',
                  _openMemoryGallery,
                ),
              ),

              SizedBox(
                width: width,
                child: _action(
                  Icons.add_circle_outline,
                  'Add an item',
                  'Remember where things are.',
                  _openAddItem,
                ),
              ),

              SizedBox(
                width: width,
                child: _action(
                  Icons.inventory_2_outlined,
                  'My belongings',
                  _isLoading
                      ? 'Loading items...'
                      : _errorMessage != null
                          ? 'Check your items'
                          : '${_items.length} saved items',
                  _openBelongings,
                ),
              ),
            ],
          );
        },
      ),

      const SizedBox(height: 24),

      // VOICE ASSISTANT

      _panel(
        Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [
            const Text(
              'Voice assistant',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Tap the microphone and speak naturally.',
            ),

            const SizedBox(height: 16),

            Center(
              child: VoiceCommandWidget(
                user: widget.user,
                onVoiceSaved: _loadVoiceRecords,
                onItemAdded: _loadItems,
              ),
            ),

            const SizedBox(height: 12),

            Center(
              child: TextButton.icon(
                onPressed: _openVoiceRecords,
                icon: const Icon(Icons.history),
                label: const Text(
                  'View voice records',
                ),
              ),
            ),
          ],
        ),
        key: _voiceKey,
      ),

      const SizedBox(height: 28),

      const Text(
        'Your saved belongings',
        style: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.bold,
        ),
      ),

      const SizedBox(height: 16),

      _belongings(),

      const SizedBox(height: 24),

      const Text(
        'Memora • Recall. Organize. Thrive.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: MemoraTheme.textMuted,
        ),
      ),
    ];
  }
}