
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../domain/memory.dart';
import '../domain/memory_reaction.dart';
import '../memory_module.dart';
import 'memory_view_model.dart';

import '../../../theme/memora_theme.dart';

class MemoryGalleryScreen extends StatefulWidget {
  final String patientId;
  final MemoryViewModel? viewModel;

  const MemoryGalleryScreen({
    super.key,
    required this.patientId,
    this.viewModel,
  });

  @override
  State<MemoryGalleryScreen> createState() =>
      _MemoryGalleryScreenState();
}

class _MemoryGalleryScreenState
    extends State<MemoryGalleryScreen> {

  late final MemoryViewModel viewModel;

  String? _selectedMood;
  bool _moodBusy = false;

  static const _moods = <String, IconData>{
    'Happy': Icons.sentiment_very_satisfied,
    'Calm': Icons.spa,
    'Anxious': Icons.sentiment_neutral,
    'Sad': Icons.sentiment_dissatisfied,
    'Confused': Icons.help_outline,
  };

  @override
  void initState() {
    super.initState();

    viewModel =
        widget.viewModel ?? MemoryModule.createViewModel();

    viewModel.addListener(_onViewModelChanged);

    onOpen(widget.patientId);
  }

  @override
  void dispose() {
    viewModel.removeListener(_onViewModelChanged);
    super.dispose();
  }

  void _onViewModelChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  // ==========================================
  // EXISTING PROACTIVE COMFORT FUNCTIONALITY
  // ==========================================

  Future<void> onOpen(String patientId) async {
    await viewModel.loadMemories(patientId);

    if (!mounted) return;

    final offer =
        await viewModel.checkProactiveComfort(patientId);

    if (!mounted || offer == null) return;

    final accepted = await showDialog<bool>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        backgroundColor: MemoraTheme.surface,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),

        icon: const Icon(
          Icons.favorite_border_rounded,
          color: MemoraTheme.primary,
          size: 42,
        ),

        title: const Text(
          'Would you like to look at a memory?',
          textAlign: TextAlign.center,

          style: TextStyle(
            color: MemoraTheme.textDark,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),

        content: Text(
          offer.memory.personName.isNotEmpty
              ? 'Here is ${offer.memory.personName}.'
              : offer.memory.title,

          textAlign: TextAlign.center,

          style: const TextStyle(
            color: MemoraTheme.textMuted,
            fontSize: 19,
            height: 1.5,
          ),
        ),

        actions: [
          OutlinedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(false);
            },
            child: const Text('Not now'),
          ),

          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(true);
            },
            child: const Text('Yes, show me'),
          ),
        ],
      ),
    );

    if (accepted == true && mounted) {
      viewModel.playStory(offer.memory);

      await _showMemory(
        offer.memory,
        heading: 'Here is a happy memory',
      );

      await _askHowYouFeel(
        offer.memory,
        moodBefore: 'anxious',
      );
    }
  }

  // ==========================================
  // MEMORY SELECTION AND TEXT-TO-SPEECH
  // ==========================================

  Future<void> onMemoryTapped(Memory memory) async {
    viewModel.playStory(memory);

    await _showMemory(
      memory,
      heading: memory.personName,
    );
  }

  // ==========================================
  // MOOD SELECTION
  // ==========================================

  Future<void> onMoodSelected(String mood) async {
    if (_moodBusy) return;

    setState(() {
      _moodBusy = true;
    });

    try {
      final comfort = await viewModel.recordMood(
        widget.patientId,
        mood,
      );

      if (!mounted) return;

      setState(() {
        _selectedMood = mood;
      });

      if (comfort != null) {
        await _showMemory(
          comfort,
          heading: 'Here is a happy memory',
        );

        await _askHowYouFeel(
          comfort,
          moodBefore: mood,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Thank you for telling me you feel $mood.',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Mood recording error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to record your mood. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _moodBusy = false;
        });
      }
    }
  }

  // ==========================================
  // EMOTIONAL FEEDBACK
  // ==========================================

  Future<void> _askHowYouFeel(
    Memory memory, {
    required String moodBefore,
  }) async {
    if (!mounted) return;

    final answer = await showDialog<ReactionType>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        backgroundColor: MemoraTheme.surface,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),

        icon: const Icon(
          Icons.favorite_outline_rounded,
          color: MemoraTheme.primary,
          size: 40,
        ),

        title: const Text(
          'Do you feel better?',
          textAlign: TextAlign.center,

          style: TextStyle(
            color: MemoraTheme.textDark,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),

        content: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            const Text(
              'How do you feel after viewing this memory?',
              textAlign: TextAlign.center,

              style: TextStyle(
                color: MemoraTheme.textMuted,
                fontSize: 16,
                height: 1.5,
              ),
            ),

            const SizedBox(height: 24),

            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,

              children: [
                _reactionButton(
                  dialogContext,
                  ReactionType.better,
                  'Better',
                  Icons.sentiment_very_satisfied,
                  MemoraTheme.primary,
                ),

                _reactionButton(
                  dialogContext,
                  ReactionType.same,
                  'The same',
                  Icons.sentiment_neutral,
                  const Color(0xFF52645F),
                ),

                _reactionButton(
                  dialogContext,
                  ReactionType.worse,
                  'Worse',
                  Icons.sentiment_dissatisfied,
                  const Color(0xFF99631B),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (answer != null && mounted) {
      await viewModel.recordReaction(
        widget.patientId,
        memory,
        moodBefore,
        answer,
      );
    }
  }

  Widget _reactionButton(
    BuildContext dialogContext,
    ReactionType type,
    String label,
    IconData icon,
    Color color,
  ) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        minimumSize: const Size(120, 56),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
        ),
      ),

      icon: Icon(icon),

      label: Text(
        label,
        style: const TextStyle(fontSize: 16),
      ),

      onPressed: () {
        Navigator.of(dialogContext).pop(type);
      },
    );
  }

  // ==========================================
  // MEMORY DETAILS DIALOG
  // ==========================================

  Future<void> _showMemory(
    Memory memory, {
    required String heading,
  }) {
    return showDialog<void>(
      context: context,

      builder: (dialogContext) => AlertDialog(
        backgroundColor: MemoraTheme.surface,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
        ),

        title: Text(
          heading.isEmpty ? memory.title : heading,

          style: const TextStyle(
            color: MemoraTheme.textDark,
            fontSize: 27,
            fontWeight: FontWeight.bold,
          ),
        ),

        content: SizedBox(
          width: 520,

          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,

              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),

                  child: SizedBox(
                    height: 260,
                    width: double.infinity,
                    child: _photo(memory.photoUrl),
                  ),
                ),

                const SizedBox(height: 22),

                const Text(
                  'YOUR MEMORY',

                  style: TextStyle(
                    color: MemoraTheme.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  memory.toNarration(),

                  style: const TextStyle(
                    color: MemoraTheme.textDark,
                    fontSize: 20,
                    height: 1.7,
                  ),
                ),
              ],
            ),
          ),
        ),

        actions: [
          OutlinedButton.icon(
            icon: const Icon(Icons.volume_up_rounded),
            label: const Text('Hear again'),

            onPressed: () {
              viewModel.playStory(memory);
            },
          ),

          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
            },

            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // PHOTOGRAPH DISPLAY
  // ==========================================

  Widget _photo(String? url) {
    const placeholder = ColoredBox(
      color: MemoraTheme.softGreen,

      child: Center(
        child: Icon(
          Icons.photo_library_outlined,
          size: 64,
          color: MemoraTheme.primary,
        ),
      ),
    );

    if (url == null || url.isEmpty) {
      return placeholder;
    }

    if (url.startsWith('http://') ||
        url.startsWith('https://')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        width: double.infinity,

        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    // Local File access is not supported on Chrome.
    if (kIsWeb) {
      return placeholder;
    }

    final file = File(url);

    if (!file.existsSync()) {
      return placeholder;
    }

    return Image.file(
      file,
      fit: BoxFit.cover,
      width: double.infinity,

      errorBuilder: (_, __, ___) => placeholder,
    );
  }

  // ==========================================
  // MAIN MEMORY GALLERY
  // ==========================================

  @override
  Widget build(BuildContext context) => render();

  Widget render() {
    return Scaffold(
      backgroundColor: MemoraTheme.background,

      appBar: _buildAppBar(),

      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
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

                      _moodRow(),

                      const SizedBox(height: 30),

                      _buildGalleryHeader(),

                      const SizedBox(height: 20),

                      _content(),

                      const SizedBox(height: 30),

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

        icon: const Icon(
          Icons.arrow_back_rounded,
          color: MemoraTheme.primary,
        ),

        onPressed: () => Navigator.pop(context),
      ),

      title: Row(
        children: [
          Container(
            width: 42,
            height: 42,

            decoration: BoxDecoration(
              color: MemoraTheme.primary,

              borderRadius: BorderRadius.circular(13),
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
            padding: EdgeInsets.only(right: 28),

            child: Center(
              child: Text(
                'My Memories',

                style: TextStyle(
                  color: MemoraTheme.textMuted,
                  fontSize: 15,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // PROFESSIONAL WELCOME BANNER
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

      child: const Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Icon(
                Icons.favorite_border_rounded,
                color: MemoraTheme.gold,
                size: 23,
              ),

              SizedBox(width: 12),

              Expanded(
                child: Text(
                  'YOUR PERSONAL MEMORY COLLECTION',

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

          SizedBox(height: 24),

          Text(
            'Beautiful moments,\nlasting memories.',

            style: TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
              height: 1.2,
            ),
          ),

          SizedBox(height: 16),

          Text(
            'Reconnect with familiar faces, meaningful '
            'stories and the moments that make you smile.',

            style: TextStyle(
              color: Color(0xFFE0EDE5),
              fontSize: 17,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MOOD SELECTION PANEL
  // ==========================================

  Widget _moodRow() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),

      decoration: BoxDecoration(
        color: MemoraTheme.surface,

        borderRadius: BorderRadius.circular(24),

        border: Border.all(
          color: MemoraTheme.border,
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [
          const Text(
            'How are you feeling today?',

            style: TextStyle(
              color: MemoraTheme.textDark,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            'Take a moment to share how you feel.',

            style: TextStyle(
              color: MemoraTheme.textMuted,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 24),

          LayoutBuilder(
            builder: (context, constraints) {
              final columns =
                  constraints.maxWidth >= 650
                      ? 5
                      : constraints.maxWidth >= 300
                          ? 3
                          : 2;

              const spacing = 12.0;

              final cardWidth =
                  (constraints.maxWidth -
                      spacing * (columns - 1)) /
                  columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,

                children: _moods.entries.map((entry) {
                  return SizedBox(
                    width: cardWidth,

                    child: _buildMoodCard(
                      entry.key,
                      entry.value,
                    ),
                  );
                }).toList(),
              );
            },
          ),

          if (_moodBusy) ...[
            const SizedBox(height: 20),

            const LinearProgressIndicator(
              color: MemoraTheme.primary,
            ),
          ],

          if (_selectedMood != null) ...[
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(16),

              decoration: BoxDecoration(
                color: MemoraTheme.softGreen,

                borderRadius: BorderRadius.circular(14),
              ),

              child: const Row(
                children: [
                  Icon(
                    Icons.favorite_border_rounded,
                    color: MemoraTheme.primary,
                  ),

                  SizedBox(width: 12),

                  Expanded(
                    child: Text(
                      'Thank you for sharing how you feel.',

                      style: TextStyle(
                        color: MemoraTheme.textDark,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // INDIVIDUAL MOOD CARD
  // ==========================================

  Widget _buildMoodCard(
    String mood,
    IconData icon,
  ) {
    final selected = _selectedMood == mood;

    return Semantics(
      button: true,
      selected: selected,

      child: Material(
        color: selected
            ? MemoraTheme.softGreen
            : MemoraTheme.background,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),

          side: BorderSide(
            color: selected
                ? MemoraTheme.primary
                : MemoraTheme.border,

            width: selected ? 2 : 1,
          ),
        ),

        clipBehavior: Clip.antiAlias,

        child: InkWell(
          onTap: _moodBusy
              ? null
              : () => onMoodSelected(mood),

          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 22,
              horizontal: 4,
            ),

            child: Column(
              children: [
                Icon(
                  icon,
                  size: 37,
                  color: MemoraTheme.primary,
                ),

                const SizedBox(height: 12),

                Text(
                  mood,
                  textAlign: TextAlign.center,

                  style: TextStyle(
                    color: MemoraTheme.textDark,
                    fontSize: 16,

                    fontWeight: selected
                        ? FontWeight.bold
                        : FontWeight.w500,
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
  // GALLERY HEADING
  // ==========================================

  Widget _buildGalleryHeader() {
    final count = viewModel.memories.length;

    return Row(
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [
              Text(
                'Your memories',

                style: TextStyle(
                  color: MemoraTheme.textDark,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                ),
              ),

              SizedBox(height: 8),

              Text(
                'Rediscover the moments that matter.',

                style: TextStyle(
                  color: MemoraTheme.textMuted,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),

        if (!viewModel.isLoading &&
            viewModel.errorMessage == null)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),

            decoration: BoxDecoration(
              color: MemoraTheme.softGreen,

              borderRadius: BorderRadius.circular(20),
            ),

            child: Text(
              '$count ${count == 1 ? 'memory' : 'memories'}',

              style: const TextStyle(
                color: MemoraTheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // MEMORY GALLERY CONTENT
  // ==========================================

  Widget _content() {
    if (viewModel.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(60),

        child: Center(
          child: CircularProgressIndicator(
            color: MemoraTheme.primary,
          ),
        ),
      );
    }

    final error = viewModel.errorMessage;

    if (error != null) {
      return _buildErrorState(error);
    }

    final memories = viewModel.memories;

    if (memories.isEmpty) {
      return _buildEmptyState();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            constraints.maxWidth >= 1000
                ? 3
                : constraints.maxWidth >= 550
                    ? 2
                    : 1;

        return GridView.builder(
          shrinkWrap: true,

          physics: const NeverScrollableScrollPhysics(),

          gridDelegate:
              SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 20,
            mainAxisSpacing: 20,
            mainAxisExtent: 350,
          ),

          itemCount: memories.length,

          itemBuilder: (context, index) {
            return _buildMemoryCard(memories[index]);
          },
        );
      },
    );
  }

  // ==========================================
  // MEMORY CARD
  // ==========================================

  Widget _buildMemoryCard(Memory memory) {
    final heading = memory.personName.isNotEmpty
        ? memory.personName
        : memory.title;

    return Material(
      color: MemoraTheme.surface,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),

        side: const BorderSide(
          color: MemoraTheme.border,
        ),
      ),

      clipBehavior: Clip.antiAlias,

      child: InkWell(
        onTap: () => onMemoryTapped(memory),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.stretch,

          children: [
            Expanded(
              child: _photo(memory.photoUrl),
            ),

            Padding(
              padding: const EdgeInsets.all(20),

              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,

                children: [
                  Text(
                    heading,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,

                    style: const TextStyle(
                      color: MemoraTheme.textDark,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 14),

                  Row(
                    children: [
                      const Icon(
                        Icons.volume_up_outlined,
                        color: MemoraTheme.primary,
                        size: 21,
                      ),

                      const SizedBox(width: 8),

                      const Expanded(
                        child: Text(
                          'Tap to hear this memory',

                          style: TextStyle(
                            color: MemoraTheme.primary,
                            fontSize: 14,
                          ),
                        ),
                      ),

                      const Icon(
                        Icons.arrow_forward_rounded,
                        color: MemoraTheme.primary,
                        size: 19,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // EMPTY MEMORY STATE
  // ==========================================

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),

      decoration: BoxDecoration(
        color: MemoraTheme.surface,

        borderRadius: BorderRadius.circular(26),

        border: Border.all(
          color: MemoraTheme.border,
        ),
      ),

      child: Column(
        children: [
          const CircleAvatar(
            radius: 50,
            backgroundColor: MemoraTheme.softGreen,

            child: Icon(
              Icons.photo_library_outlined,
              color: MemoraTheme.primary,
              size: 48,
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            'A place for your precious moments.',
            textAlign: TextAlign.center,

            style: TextStyle(
              color: MemoraTheme.textDark,
              fontSize: 27,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 16),

          ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 520,
            ),

            child: const Text(
              'No memories yet. Your memories will '
              'appear here once your caregiver adds '
              'photographs and stories.',

              textAlign: TextAlign.center,

              style: TextStyle(
                color: MemoraTheme.textMuted,
                fontSize: 17,
                height: 1.7,
              ),
            ),
          ),

          const SizedBox(height: 28),

          const Icon(
            Icons.favorite_border_rounded,
            color: MemoraTheme.primary,
            size: 26,
          ),

          const SizedBox(height: 10),

          const Text(
            'Every memory matters.',

            style: TextStyle(
              color: MemoraTheme.primary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // ERROR STATE
  // ==========================================

  Widget _buildErrorState(String error) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(35),

      decoration: BoxDecoration(
        color: MemoraTheme.surface,

        borderRadius: BorderRadius.circular(22),

        border: Border.all(
          color: MemoraTheme.border,
        ),
      ),

      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFAE302B),
            size: 48,
          ),

          const SizedBox(height: 20),

          Text(
            error,
            textAlign: TextAlign.center,

            style: const TextStyle(
              color: MemoraTheme.textDark,
              fontSize: 17,
            ),
          ),

          const SizedBox(height: 24),

          FilledButton.icon(
            onPressed: () {
              viewModel.loadMemories(widget.patientId);
            },

            icon: const Icon(Icons.refresh_rounded),

            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}
