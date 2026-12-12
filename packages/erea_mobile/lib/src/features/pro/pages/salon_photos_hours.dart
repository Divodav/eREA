part of 'salon_page.dart';

class _PhotosGrid extends StatelessWidget {
  final List<String> photos;
  final bool isDark;
  final bool uploading;
  final bool disabled;
  final VoidCallback onAdd;
  final ValueChanged<String> onRemove;

  const _PhotosGrid({
    required this.photos,
    required this.isDark,
    required this.uploading,
    required this.disabled,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = (constraints.maxWidth - 16) / 3;
        final cacheSize = (size * MediaQuery.devicePixelRatioOf(context))
            .round();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final path in photos)
                  SizedBox(
                    width: size,
                    height: size,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.network(
                            app(context).repository.salonPhoto(path),
                            cacheWidth: cacheSize,
                            cacheHeight: cacheSize,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stack) => Container(
                              color: isDark
                                  ? ReaColors.darkRaised
                                  : ReaColors.grey,
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: isDark
                                    ? ReaColors.textSubtle
                                    : ReaColors.textSubtle,
                              ),
                            ),
                          ),
                        ),
                        if (!disabled)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: InkWell(
                              onTap: () => onRemove(path),
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (photos.length < 5)
                  SizedBox(
                    width: size,
                    height: size,
                    child: Material(
                      color: isDark ? ReaColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(11),
                      child: InkWell(
                        onTap: disabled || uploading ? null : onAdd,
                        borderRadius: BorderRadius.circular(11),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: isDark
                                  ? ReaColors.darkBorder
                                  : _SalonPageState._hairline,
                            ),
                          ),
                          child: uploading
                              ? const Center(
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.add_photo_alternate_outlined,
                                  color: isDark
                                      ? ReaColors.yellow
                                      : _SalonPageState._accentInk,
                                  size: 24,
                                ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${photos.length}/5 · ${tr('JPG, PNG ou WebP')}',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DayHours extends StatelessWidget {
  final String dayKey;
  final String label;
  final Map<String, dynamic> value;
  final bool isDark;
  final ValueChanged<bool> onToggle;
  final VoidCallback onStart;
  final VoidCallback onEnd;

  const _DayHours({
    super.key,
    required this.dayKey,
    required this.label,
    required this.value,
    required this.isDark,
    required this.onToggle,
    required this.onStart,
    required this.onEnd,
  });

  @override
  Widget build(BuildContext context) {
    final open = value['open'] == true;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : _SalonPageState._hairline,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(label),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark ? ReaColors.white : ReaColors.black,
                  ),
                ),
              ),
              Switch(
                value: open,
                onChanged: onToggle,
                activeThumbColor: ReaColors.yellow,
                activeTrackColor: ReaColors.yellow.withValues(alpha: 0.35),
              ),
            ],
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: _TimePill(
                      value: '${value['start']}',
                      label: 'Ouverture',
                      isDark: isDark,
                      onTap: onStart,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: _TimePill(
                      value: '${value['end']}',
                      label: 'Fermeture',
                      isDark: isDark,
                      onTap: onEnd,
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 8, right: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  tr('Fermé'),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimePill extends StatelessWidget {
  final String value;
  final String label;
  final bool isDark;
  final VoidCallback onTap;

  const _TimePill({
    required this.value,
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: isDark ? ReaColors.darkRaised : ReaColors.grey,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(label),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? ReaColors.textSubtle : ReaColors.textSubtle,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Montserrat',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareHours extends StatelessWidget {
  final bool value;
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const _ShareHours({
    required this.value,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 2, 6, 2),
      decoration: BoxDecoration(
        color: isDark ? ReaColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isDark ? ReaColors.darkBorder : _SalonPageState._hairline,
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.share_outlined, size: 17, color: ReaColors.yellow),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              tr('Partager mes horaires d’ouverture'),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: isDark ? ReaColors.white : ReaColors.black,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: ReaColors.yellow,
            activeTrackColor: ReaColors.yellow.withValues(alpha: 0.35),
          ),
        ],
      ),
    );
  }
}
