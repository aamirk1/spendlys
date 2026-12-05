import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/core/services/voice_assistant_service.dart';

/// Compact YouTube-style microphone button for search bars.
/// Tapping opens a focused listening bottom sheet and calls [onSearchText]
/// with the spoken search query.
class VoiceSearchMicButton extends StatelessWidget {
  final ValueChanged<String> onSearchText;
  final String hintTitle;
  final Color? iconColor;

  const VoiceSearchMicButton({
    super.key,
    required this.onSearchText,
    this.hintTitle = 'Speak to Search',
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      tooltip: hintTitle,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      icon: Icon(
        Icons.mic_rounded,
        size: 20,
        color: iconColor ?? (isDark ? Colors.white70 : const Color(0xFF5F33E1)),
      ),
      onPressed: () => _openVoiceSearchSheet(context),
    );
  }

  void _openVoiceSearchSheet(BuildContext context) {
    final voiceSvc = Get.isRegistered<VoiceAssistantService>()
        ? Get.find<VoiceAssistantService>()
        : Get.put(VoiceAssistantService());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _VoiceSearchSheet(
        voiceSvc: voiceSvc,
        hintTitle: hintTitle,
        onResultAccepted: (text) {
          onSearchText(text);
        },
      ),
    );
  }
}

class _VoiceSearchSheet extends StatefulWidget {
  final VoiceAssistantService voiceSvc;
  final String hintTitle;
  final ValueChanged<String> onResultAccepted;

  const _VoiceSearchSheet({
    required this.voiceSvc,
    required this.hintTitle,
    required this.onResultAccepted,
  });

  @override
  State<_VoiceSearchSheet> createState() => _VoiceSearchSheetState();
}

class _VoiceSearchSheetState extends State<_VoiceSearchSheet> {
  String _liveText = '';
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _beginListening());
  }

  @override
  void dispose() {
    widget.voiceSvc.cancelListening();
    super.dispose();
  }

  Future<void> _beginListening() async {
    _submitted = false;
    setState(() => _liveText = '');
    await widget.voiceSvc.startListening(
      listenFor: const Duration(seconds: 12),
      pauseFor: const Duration(seconds: 2),
      onResult: (text, isFinal) {
        if (!mounted) return;
        setState(() => _liveText = text);
        if (isFinal && text.trim().isNotEmpty && !_submitted) {
          _submitted = true;
          final parsed = widget.voiceSvc.parseCommand(text);
          final query = (parsed.searchQuery != null &&
                  parsed.searchQuery!.trim().isNotEmpty)
              ? parsed.searchQuery!.trim()
              : text.trim();
          Navigator.of(context).pop();
          widget.onResultAccepted(query);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.hintTitle,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.titleLarge?.color,
              ),
            ),
            const SizedBox(height: 8),
            Obx(() {
              final activeLocale = widget.voiceSvc.selectedLocaleId.value;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: VoiceAssistantService.supportedVoiceLanguages
                      .map((lang) {
                    final selected = lang.localeId == activeLocale;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(
                          lang.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : (isDark ? Colors.white70 : Colors.black87),
                          ),
                        ),
                        selected: selected,
                        selectedColor: const Color(0xFF5F33E1),
                        onSelected: (_) async {
                          widget.voiceSvc.setVoiceLocale(lang.localeId);
                          await widget.voiceSvc.cancelListening();
                          _beginListening();
                        },
                      ),
                    );
                  }).toList(),
                ),
              );
            }),
            const SizedBox(height: 20),
            Obx(() {
              final listening = widget.voiceSvc.isListening.value;
              final level =
                  widget.voiceSvc.soundLevel.value.clamp(0.0, 10.0) / 10.0;
              return GestureDetector(
                onTap: () {
                  if (listening) {
                    widget.voiceSvc.stopListening();
                  } else {
                    _beginListening();
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  width: 82 + (listening ? level * 14 : 0),
                  height: 82 + (listening ? level * 14 : 0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: listening
                        ? Colors.redAccent.withValues(alpha: 0.14)
                        : const Color(0xFF5F33E1).withValues(alpha: 0.12),
                  ),
                  child: Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: listening
                            ? Colors.redAccent
                            : const Color(0xFF5F33E1),
                        boxShadow: [
                          BoxShadow(
                            color: (listening
                                    ? Colors.redAccent
                                    : const Color(0xFF5F33E1))
                                .withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            Obx(() {
              final err = widget.voiceSvc.errorMessage.value;
              final listening = widget.voiceSvc.isListening.value;
              if (err.isNotEmpty && _liveText.isEmpty) {
                return Text(
                  'Tap the mic and speak clearly',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                );
              }
              return Text(
                _liveText.isNotEmpty
                    ? '"$_liveText"'
                    : (listening
                        ? 'Listening... speak a name, category, or item'
                        : 'Tap mic to try again'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight:
                      _liveText.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
                  color: _liveText.isNotEmpty
                      ? theme.textTheme.bodyLarge?.color
                      : Colors.grey.shade500,
                ),
              );
            }),
            if (_liveText.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5F33E1),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    final parsed = widget.voiceSvc.parseCommand(_liveText);
                    final query = (parsed.searchQuery != null &&
                            parsed.searchQuery!.trim().isNotEmpty)
                        ? parsed.searchQuery!.trim()
                        : _liveText.trim();
                    Navigator.of(context).pop();
                    widget.onResultAccepted(query);
                  },
                  icon: const Icon(Icons.search_rounded),
                  label: const Text(
                    'Search This',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
