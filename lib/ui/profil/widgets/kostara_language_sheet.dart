import 'package:flutter/material.dart';

import 'package:belajar_dart/config/app_locale.dart';
import 'package:belajar_dart/ui/core/motion/kostara_motion.dart';
import 'package:belajar_dart/ui/profil/widgets/kostara_profile_sections.dart';

/// Membuka bottom sheet pemilih bahasa nyata (Indonesia ↔ English) yang
/// langsung menyimpan preferensi dan mengubah teks aplikasi secara real-time.
Future<KostaraLanguage?> showKostaraLanguagePickerSheet(BuildContext context) {
  return showModalBottomSheet<KostaraLanguage>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (_) => const _KostaraLanguagePickerSheet(),
  );
}

class _KostaraLanguagePickerSheet extends StatefulWidget {
  const _KostaraLanguagePickerSheet();

  @override
  State<_KostaraLanguagePickerSheet> createState() =>
      _KostaraLanguagePickerSheetState();
}

class _KostaraLanguagePickerSheetState
    extends State<_KostaraLanguagePickerSheet> {
  final KostaraLocaleService _localeService = KostaraLocaleService.instance;
  bool _saving = false;

  Future<void> _pilih(KostaraLanguage lang) async {
    if (_saving) return;
    setState(() => _saving = true);
    await _localeService.setLanguage(lang);
    if (!mounted) return;
    Navigator.of(context).pop(lang);
  }

  @override
  Widget build(BuildContext context) {
    final active = _localeService.language;
    final tr = _localeService.tr;

    return Container(
      decoration: const BoxDecoration(
        color: KostaraProfileColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8C5A5),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr('Pilih Bahasa', 'Choose Language'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: KostaraProfileColors.primaryText,
                            letterSpacing: -0.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr(
                            'Perubahan langsung diterapkan ke seluruh aplikasi',
                            'Changes apply immediately across the app',
                          ),
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: KostaraProfileColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  KostaraPressable(
                    pressedScale: 0.92,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.06),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          child: const Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: KostaraProfileColors.mutedText,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: KostaraProfileColors.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: KostaraProfileColors.cardBorder,
                    width: 0.9,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < KostaraLanguage.values.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          thickness: 0.8,
                          indent: 16,
                          endIndent: 16,
                          color: KostaraProfileColors.divider,
                        ),
                      _LanguageOptionTile(
                        language: KostaraLanguage.values[i],
                        selected: KostaraLanguage.values[i] == active,
                        enabled: !_saving,
                        onTap: () => _pilih(KostaraLanguage.values[i]),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.language,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final KostaraLanguage language;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? KostaraProfileColors.pillBackground.withValues(alpha: 0.55)
          : Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: selected
                      ? KostaraProfileColors.brandBrown
                      : KostaraProfileColors.pillBackground,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    language.code.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: selected
                          ? Colors.white
                          : KostaraProfileColors.brandBrown,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      language.label,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: KostaraProfileColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      language.nativeSubtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: KostaraProfileColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 22,
                  color: KostaraProfileColors.brandBrown,
                )
              else
                const Icon(
                  Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color: Color(0xFFCBBBA0),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
