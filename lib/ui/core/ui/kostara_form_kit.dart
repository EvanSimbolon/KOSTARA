import 'package:flutter/material.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/data/services/fasilitas_kamar_service.dart';
import 'package:kostara/domain/models/jenis_fasilitas_model.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';

/// Palet & komponen form modern-minimalis seragam untuk seluruh form KOSTARA.
class KostaraFormColors {
  KostaraFormColors._();

  static const Color background = Color(0xFFFFF7D4);
  static const Color cardSurface = Color(0xFFFFFBF3);
  static const Color inputFill = Color(0xFFFFFDF9);
  static const Color inputBorder = Color(0xFFE5D7BF);
  static const Color cardBorder = Color(0xFFDEC9A4);
  static const Color primaryText = Color(0xFF2B1810);
  static const Color labelText = Color(0xFF5D4D42);
  static const Color mutedText = Color(0xFF8A7C6B);
  static const Color brandBrown = Color(0xFF854836);
  static const Color brandAmber = Color(0xFFDF871F);
  static const Color pillUnselected = Color(0xFFFFF0D4);
  static const Color danger = Color(0xFFC63D2F);
  static const Color success = Color(0xFF1F7A45);
}

/// Header form minimalis dengan tombol kembali lingkaran putih tanpa outline.
class KostaraFormHeader extends StatelessWidget {
  const KostaraFormHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Row(
          children: [
            KostaraPressable(
              pressedScale: 0.93,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.07),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onBack ?? () => Navigator.of(context).maybePop(),
                    child: const Center(
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                        color: KostaraFormColors.primaryText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: KostaraFormColors.primaryText,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: KostaraFormColors.mutedText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Kartu grup section minimalis untuk mengelompokkan field form secara logis.
class KostaraFormSectionCard extends StatelessWidget {
  const KostaraFormSectionCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: KostaraFormColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: KostaraFormColors.cardBorder.withValues(alpha: 0.75),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null && title!.isNotEmpty) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    title!,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: KostaraFormColors.primaryText,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
  }
}

/// Label field form yang tenang dan konsisten.
class KostaraFieldLabel extends StatelessWidget {
  const KostaraFieldLabel(
    this.text, {
    super.key,
    this.optional = false,
  });

  final String text;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final optionalText = context.tr('Opsional', 'Optional');
    return Row(
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: KostaraFormColors.labelText,
          ),
        ),
        if (optional) ...[
          const SizedBox(width: 6),
          Text(
            optionalText,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: KostaraFormColors.mutedText,
            ),
          ),
        ],
      ],
    );
  }
}

/// Dekorasi input modern-minimalis selaras palet hangat KOSTARA.
InputDecoration kostaraInputDecoration({
  String? hintText,
  IconData? prefixIcon,
  String? prefixText,
  Widget? suffixIcon,
  EdgeInsetsGeometry? contentPadding,
}) {
  return InputDecoration(
    hintText: hintText,
    hintStyle: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w400,
      color: Color(0xFF9C8D7C),
    ),
    prefixText: prefixText,
    prefixStyle: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: KostaraFormColors.primaryText,
    ),
    prefixIcon: prefixIcon != null
        ? Icon(prefixIcon, size: 19, color: KostaraFormColors.brandBrown)
        : null,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: KostaraFormColors.inputFill,
    contentPadding:
        contentPadding ??
        const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: KostaraFormColors.inputBorder,
        width: 1,
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: KostaraFormColors.inputBorder,
        width: 1,
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: KostaraFormColors.brandAmber,
        width: 1.6,
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: KostaraFormColors.danger,
        width: 1.2,
      ),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(
        color: KostaraFormColors.danger,
        width: 1.6,
      ),
    ),
  );
}

/// Pemilih opsi berbentuk kapsul penuh tanpa outline (1-ketuk).
class KostaraPillSelector<T> extends StatelessWidget {
  const KostaraPillSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
    this.enabled = true,
    this.activeColorBuilder,
  });

  final List<T> options;
  final T selected;
  final String Function(T value) labelBuilder;
  final ValueChanged<T> onSelected;
  final bool enabled;
  final Color Function(T value)? activeColorBuilder;

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    final duration = KostaraMotion.resolveDuration(
      context,
      const Duration(milliseconds: 180),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((option) {
        final isSelected = option == selected;
        final activeBg =
            activeColorBuilder?.call(option) ?? KostaraFormColors.brandBrown;
        return KostaraPressable(
          enabled: enabled,
          pressedScale: 0.96,
          child: GestureDetector(
            onTap: enabled ? () => onSelected(option) : null,
            child: AnimatedContainer(
              duration: duration,
              curve: KostaraMotion.standard,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? activeBg
                    : KostaraFormColors.pillUnselected,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                labelBuilder(option),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white
                      : KostaraFormColors.primaryText,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Chip fasilitas terpilih berbentuk kapsul tanpa outline dengan tombol hapus.
class KostaraRemovablePill extends StatelessWidget {
  const KostaraRemovablePill({
    super.key,
    required this.label,
    required this.onRemove,
    this.enabled = true,
  });

  final String label;
  final VoidCallback onRemove;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 6, 8, 6),
      decoration: BoxDecoration(
        color: KostaraFormColors.pillUnselected,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: KostaraFormColors.primaryText,
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: enabled ? onRemove : null,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: KostaraFormColors.brandBrown.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 13,
                color: KostaraFormColors.brandBrown,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bar tombol aksi utama yang konsisten di bagian bawah form.
class KostaraFormBottomBar extends StatelessWidget {
  const KostaraFormBottomBar({
    super.key,
    required this.primaryLabel,
    required this.onPrimaryPressed,
    this.isLoading = false,
  });

  final String primaryLabel;
  final VoidCallback? onPrimaryPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: KostaraFormColors.background,
        border: Border(
          top: BorderSide(color: Color(0xFFEBDDC6), width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: KostaraPressable(
            enabled: !isLoading && onPrimaryPressed != null,
            pressedScale: 0.98,
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: isLoading ? null : onPrimaryPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: KostaraFormColors.brandBrown,
                  disabledBackgroundColor: KostaraFormColors.brandBrown
                      .withValues(alpha: 0.55),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.2,
                        ),
                      )
                    : Text(
                        primaryLabel,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet modern-minimalis terpusat untuk Tambah & Edit Jenis Fasilitas.
/// Menggantikan 3 duplikasi AlertDialog lama di Daftar Fasilitas, Tambah Kamar,
/// dan Edit Kamar.
Future<JenisFasilitasModel?> showTambahEditFasilitasSheet({
  required BuildContext context,
  required FasilitasKamarService service,
  JenisFasilitasModel? initialData,
}) {
  return showModalBottomSheet<JenisFasilitasModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (_) => _FormFasilitasBottomSheet(
      service: service,
      initialData: initialData,
    ),
  );
}

class _FormFasilitasBottomSheet extends StatefulWidget {
  const _FormFasilitasBottomSheet({
    required this.service,
    this.initialData,
  });

  final FasilitasKamarService service;
  final JenisFasilitasModel? initialData;

  @override
  State<_FormFasilitasBottomSheet> createState() =>
      _FormFasilitasBottomSheetState();
}

class _FormFasilitasBottomSheetState extends State<_FormFasilitasBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _deskripsiController;
  bool _isSaving = false;
  String? _errorText;

  bool get _isEdit => widget.initialData != null;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(
      text: widget.initialData?.namaFasilitas ?? '',
    );
    _deskripsiController = TextEditingController(
      text: widget.initialData?.deskripsi ?? '',
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  String _cleanError(Object error) {
    final raw = error.toString();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length);
    }
    return raw;
  }

  Future<void> _simpan() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    try {
      final JenisFasilitasModel hasil;
      if (_isEdit) {
        hasil = await widget.service.ubahJenisFasilitas(
          id: widget.initialData!.id,
          namaFasilitas: _namaController.text,
          deskripsi: _deskripsiController.text,
        );
      } else {
        hasil = await widget.service.tambahJenisFasilitas(
          namaFasilitas: _namaController.text,
          deskripsi: _deskripsiController.text,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pop(hasil);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorText = _cleanError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: KostaraFormColors.cardSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
          child: Form(
            key: _formKey,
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
                            _isEdit
                                ? context.tr('Edit Fasilitas', 'Edit Facility')
                                : context.tr(
                                    'Tambah Fasilitas',
                                    'Add Facility',
                                  ),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: KostaraFormColors.primaryText,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isEdit
                                ? context.tr(
                                    'Perbarui nama atau keterangan fasilitas kos',
                                    'Update the name or description of the boarding house facility',
                                  )
                                : context.tr(
                                    'Fasilitas baru otomatis tersedia untuk semua kamar',
                                    'New facilities are automatically available for all rooms',
                                  ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: KostaraFormColors.mutedText,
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
                              color: Colors.black.withValues(alpha: 0.05),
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
                            onTap: _isSaving
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: KostaraFormColors.mutedText,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                KostaraFieldLabel(
                  context.tr('Nama Fasilitas', 'Facility Name'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _namaController,
                  enabled: !_isSaving,
                  autofocus: !_isEdit,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: KostaraFormColors.primaryText,
                  ),
                  decoration: kostaraInputDecoration(
                    hintText: context.tr(
                      'Contoh: AC, WiFi, Lemari',
                      'Example: AC, WiFi, Wardrobe',
                    ),
                    prefixIcon: Icons.chair_alt_rounded,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return kostaraTr(
                        'Nama fasilitas wajib diisi.',
                        'Facility name is required.',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                KostaraFieldLabel(
                  context.tr('Deskripsi', 'Description'),
                  optional: true,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _deskripsiController,
                  enabled: !_isSaving,
                  maxLines: 3,
                  minLines: 2,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: KostaraFormColors.primaryText,
                  ),
                  decoration: kostaraInputDecoration(
                    hintText: context.tr(
                      'Keterangan singkat fasilitas (opsional)',
                      'Brief description of the facility (optional)',
                    ),
                    prefixIcon: Icons.notes_rounded,
                  ),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: KostaraFormColors.danger.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _errorText!,
                      style: const TextStyle(
                        color: KostaraFormColors.danger,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                KostaraPressable(
                  enabled: !_isSaving,
                  pressedScale: 0.98,
                  child: SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _simpan,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: KostaraFormColors.brandBrown,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isEdit
                                  ? context.tr(
                                      'Simpan Perubahan',
                                      'Save Changes',
                                    )
                                  : context.tr(
                                      'Simpan Fasilitas',
                                      'Save Facility',
                                    ),
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
