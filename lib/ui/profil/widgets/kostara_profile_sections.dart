import 'package:flutter/material.dart';

import 'package:kostara/config/app_locale.dart';
import 'package:kostara/ui/core/motion/kostara_motion.dart';

/// Palet & komponen halaman Profil minimalis-modern KOSTARA
/// (header bersih di tengah, kartu identitas horizontal, dan section list berkelompok).
class KostaraProfileColors {
  KostaraProfileColors._();

  static const Color background = Color(0xFFFFF7D4);
  static const Color cardSurface = Color(0xFFFFFDF9);
  static const Color cardBorder = Color(0xFFEDE1CC);
  static const Color divider = Color(0xFFF1E6D4);
  static const Color primaryText = Color(0xFF2B1810);
  static const Color secondaryText = Color(0xFF5D4D42);
  static const Color mutedText = Color(0xFF8A7C6B);
  static const Color brandBrown = Color(0xFF854836);
  static const Color pillBackground = Color(0xFFFFF0D4);
  static const Color avatarBackground = Color(0xFFF3E4D2);
  static const Color danger = Color(0xFFC63D2F);
}

/// Header minimalis dengan judul terpusat ('Profil') dan tombol kembali opsional.
class KostaraProfileHeader extends StatelessWidget {
  const KostaraProfileHeader({
    super.key,
    this.title,
    this.onBack,
  });

  final String? title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final defaultTitle = context.tr('Profil', 'Profile');
    final resolvedTitle = title ?? defaultTitle;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: SizedBox(
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (onBack != null)
              Align(
                alignment: Alignment.centerLeft,
                child: KostaraPressable(
                  pressedScale: 0.92,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onBack,
                        child: const Center(
                          child: Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: KostaraProfileColors.primaryText,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Text(
              resolvedTitle,
              style: const TextStyle(
                fontSize: 18.5,
                fontWeight: FontWeight.w700,
                color: KostaraProfileColors.primaryText,
                letterSpacing: -0.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu identitas profil horizontal (foto bulat di kiri, nama + email + badge di kanan).
/// Mengetuk foto profil tetap memicu pratinjau zoom foto profil.
class KostaraProfileIdentityCard extends StatelessWidget {
  const KostaraProfileIdentityCard({
    super.key,
    required this.name,
    required this.email,
    required this.roleBadge,
    this.fotoUrl,
    this.heroTag,
    this.onPhotoTap,
    this.errorMessage,
  });

  final String name;
  final String email;
  final String roleBadge;
  final String? fotoUrl;
  final Object? heroTag;
  final VoidCallback? onPhotoTap;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final defaultName = context.tr('Pengguna KOSTARA', 'KOSTARA User');
    final cleanPhotoUrl = fotoUrl?.trim();
    final hasPhoto = cleanPhotoUrl != null && cleanPhotoUrl.isNotEmpty;

    Widget avatarContent = hasPhoto
        ? Image.network(
            cleanPhotoUrl,
            width: 64,
            height: 64,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Icon(
              Icons.person_rounded,
              size: 32,
              color: KostaraProfileColors.brandBrown,
            ),
          )
        : const Icon(
            Icons.person_rounded,
            size: 32,
            color: KostaraProfileColors.brandBrown,
          );

    if (hasPhoto && heroTag != null) {
      avatarContent = Hero(
        tag: heroTag!,
        child: avatarContent,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: KostaraProfileColors.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: KostaraProfileColors.cardBorder,
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              KostaraPressable(
                enabled: onPhotoTap != null,
                pressedScale: 0.94,
                child: GestureDetector(
                  onTap: onPhotoTap,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: KostaraProfileColors.avatarBackground,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFE6D5B8),
                        width: 1.4,
                      ),
                    ),
                    child: ClipOval(child: avatarContent),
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
                      name.trim().isEmpty ? defaultName : name.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: KostaraProfileColors.primaryText,
                        letterSpacing: -0.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      email.trim().isEmpty ? '-' : email.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: KostaraProfileColors.mutedText,
                      ),
                    ),
                    if (roleBadge.trim().isNotEmpty) ...[
                      const SizedBox(height: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: KostaraProfileColors.pillBackground,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          roleBadge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: KostaraProfileColors.brandBrown,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (errorMessage != null && errorMessage!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              errorMessage!,
              style: const TextStyle(
                fontSize: 11.5,
                color: KostaraProfileColors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Model satu baris di dalam kartu grup menu profil.
class KostaraProfileRowItem {
  const KostaraProfileRowItem({
    required this.icon,
    required this.label,
    this.trailingValue,
    this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String label;
  final String? trailingValue;
  final VoidCallback? onTap;
  final bool isDestructive;
}

/// Grup section menu profil dengan label lembut di atas dan kartu putih membulat.
class KostaraProfileSection extends StatelessWidget {
  const KostaraProfileSection({
    super.key,
    this.title,
    required this.items,
  });

  final String? title;
  final List<KostaraProfileRowItem> items;

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null && title!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title!,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: KostaraProfileColors.mutedText,
              ),
            ),
          ),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: KostaraProfileColors.cardSurface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: KostaraProfileColors.cardBorder,
              width: 0.9,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    thickness: 0.8,
                    indent: 16,
                    endIndent: 16,
                    color: KostaraProfileColors.divider,
                  ),
                _KostaraProfileRowTile(item: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _KostaraProfileRowTile extends StatelessWidget {
  const _KostaraProfileRowTile({required this.item});

  final KostaraProfileRowItem item;

  @override
  Widget build(BuildContext context) {
    KostaraLocaleScope.of(context);
    final textColor = item.isDestructive
        ? KostaraProfileColors.danger
        : KostaraProfileColors.primaryText;
    final iconColor = item.isDestructive
        ? KostaraProfileColors.danger
        : KostaraProfileColors.primaryText;
    final arrowColor = item.isDestructive
        ? KostaraProfileColors.danger
        : KostaraProfileColors.secondaryText;

    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14.5),
      child: Row(
        children: [
          Icon(
            item.icon,
            size: 21,
            color: iconColor,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
          if (item.trailingValue != null &&
              item.trailingValue!.trim().isNotEmpty) ...[
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 148),
              child: Text(
                item.trailingValue!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: KostaraProfileColors.mutedText,
                ),
              ),
            ),
          ],
          if (item.onTap != null) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_rounded,
              size: 17,
              color: arrowColor,
            ),
          ],
        ],
      ),
    );

    if (item.onTap == null) {
      return row;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        splashColor: KostaraProfileColors.brandBrown.withValues(alpha: 0.06),
        highlightColor: KostaraProfileColors.pillBackground.withValues(
          alpha: 0.45,
        ),
        child: row,
      ),
    );
  }
}
