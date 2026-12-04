import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'translation_service.dart';

/// Helper to connect paired Arabic & English fields for smooth auto-translation
class AutoTranslateController extends ChangeNotifier {
  final TextEditingController arCtrl;
  final TextEditingController enCtrl;
  final TranslationService translationService;
  final VoidCallback? onTranslated;
  void Function(VoidCallback fn)? notifyState;

  Timer? _debounceTimer;
  bool isTranslating = false;
  bool isManuallyModified = false;

  AutoTranslateController({
    required this.arCtrl,
    required this.enCtrl,
    WidgetRef? ref,
    TranslationService? translationService,
    this.onTranslated,
    this.notifyState,
  })  : translationService = translationService ?? (ref != null ? ref.read(translationServiceProvider) : TranslationService.instance),
        isManuallyModified = enCtrl.text.trim().isNotEmpty {
    arCtrl.addListener(_onArabicChanged);
    enCtrl.addListener(_onEnglishChanged);
  }

  void _onArabicChanged() {
    if (!translationService.isAutoTranslateEnabled) return;

    _debounceTimer?.cancel();
    final arText = arCtrl.text.trim();
    if (arText.isEmpty) return;

    if (enCtrl.text.trim().isEmpty || !isManuallyModified) {
      _debounceTimer = Timer(const Duration(milliseconds: 700), () {
        translateNow();
      });
    }
  }

  void _onEnglishChanged() {
    if (!isTranslating) {
      isManuallyModified = enCtrl.text.trim().isNotEmpty;
    }
  }

  Future<void> translateNow({bool force = false}) async {
    final arText = arCtrl.text.trim();
    if (arText.isEmpty) return;

    _setTranslating(true);

    try {
      final translated = await translationService.translate(arText, source: 'ar', target: 'en');
      if (translated.isNotEmpty) {
        enCtrl.text = translated;
        isManuallyModified = false;
        onTranslated?.call();
      }
    } catch (_) {} finally {
      _setTranslating(false);
    }
  }

  void _setTranslating(bool val) {
    isTranslating = val;
    notifyListeners();
    if (notifyState != null) {
      notifyState!(() {});
    }
  }

  Widget buildSuffixIcon({Color? color}) {
    return ListenableBuilder(
      listenable: this,
      builder: (context, _) {
        if (isTranslating) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        return IconButton(
          icon: const Icon(Icons.translate_rounded, size: 18),
          tooltip: 'ترجمة تلقائية من العربي',
          color: color ?? const Color(0xFF1B2A4A),
          onPressed: () => translateNow(force: true),
        );
      },
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    arCtrl.removeListener(_onArabicChanged);
    enCtrl.removeListener(_onEnglishChanged);
    super.dispose();
  }
}
