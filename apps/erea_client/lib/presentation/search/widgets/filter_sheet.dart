import 'package:flutter/material.dart';
import 'package:erea_ui/erea_ui.dart';
import '../../../core/widgets/rea_button.dart';
import '../bloc/search_state.dart';

class FilterSheet extends StatefulWidget {
  final SearchFilters initialFilters;
  final ValueChanged<SearchFilters> onApply;

  const FilterSheet({
    super.key,
    required this.initialFilters,
    required this.onApply,
  });

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late SearchFilters _filters;

  @override
  void initState() {
    super.initState();
    _filters = widget.initialFilters;
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: ReaColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Filtres', style: ReaTextStyles.h3),
                    TextButton(
                      onPressed: () =>
                          setState(() => _filters = const SearchFilters()),
                      child: Text(
                        'Réinitialiser',
                        style: ReaTextStyles.bodyMedium.copyWith(
                          color: ReaColors.yellow,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    // Distance
                    const _SectionTitle('Distance maximale'),
                    const SizedBox(height: 8),
                    _DistanceFilter(
                      value: _filters.maxDistanceKm,
                      onChanged: (v) => setState(
                          () => _filters = _filters.copyWith(maxDistanceKm: v)),
                    ),
                    const SizedBox(height: 24),

                    // Note
                    const _SectionTitle('Note minimale'),
                    const SizedBox(height: 8),
                    _RatingFilter(
                      value: _filters.minRating,
                      onChanged: (v) => setState(
                          () => _filters = _filters.copyWith(minRating: v)),
                    ),
                    const SizedBox(height: 24),

                    // Disponibilité
                    const _SectionTitle('Disponibilité'),
                    const SizedBox(height: 8),
                    _AvailabilityFilter(
                      value: _filters.availabilityFilter,
                      onChanged: (v) => setState(() =>
                          _filters = _filters.copyWith(availabilityFilter: v)),
                    ),
                    const SizedBox(height: 24),

                    // Mode
                    const _SectionTitle('Mode de prestation'),
                    const SizedBox(height: 8),
                    _ModeFilter(
                      value: _filters.modeFilter,
                      onChanged: (v) => setState(
                          () => _filters = _filters.copyWith(modeFilter: v)),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: ReaButton(
                  text: 'Appliquer les filtres',
                  onPressed: () {
                    widget.onApply(_filters);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) =>
      Text(title, style: ReaTextStyles.labelLarge);
}

class _DistanceFilter extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  const _DistanceFilter({required this.value, required this.onChanged});

  static const _options = [1.0, 3.0, 5.0, 10.0, 25.0, 50.0];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: _options.map((d) {
        final isSelected = value == d;
        return GestureDetector(
          onTap: () => onChanged(d),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? ReaColors.black : ReaColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? ReaColors.black : const Color(0xFFE5E7EB),
              ),
            ),
            child: Text(
              d >= 50 ? '+50 km' : '${d.toInt()} km',
              style: ReaTextStyles.bodySmall.copyWith(
                color: isSelected ? ReaColors.white : ReaColors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _RatingFilter extends StatelessWidget {
  final double? value;
  final ValueChanged<double?> onChanged;
  const _RatingFilter({required this.value, required this.onChanged});

  static const _options = [3.0, 4.0, 4.5, 4.8];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: _options.map((r) {
        final isSelected = value == r;
        return GestureDetector(
          onTap: () => onChanged(isSelected ? null : r),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? ReaColors.yellow : ReaColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? ReaColors.yellow : const Color(0xFFE5E7EB),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star_rounded,
                    size: 14, color: Color(0xFF4B5563)),
                const SizedBox(width: 4),
                Text(
                  '${r.toString()} et +',
                  style: ReaTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _AvailabilityFilter extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  const _AvailabilityFilter({required this.value, required this.onChanged});

  static const _options = [
    ('now', 'Maintenant'),
    ('today', "Aujourd'hui"),
    ('tomorrow', 'Demain'),
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: _options.map((opt) {
        final isSelected = value == opt.$1;
        return GestureDetector(
          onTap: () => onChanged(isSelected ? null : opt.$1),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? ReaColors.black : ReaColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? ReaColors.black : const Color(0xFFE5E7EB),
              ),
            ),
            child: Text(
              opt.$2,
              style: ReaTextStyles.bodySmall.copyWith(
                color: isSelected ? ReaColors.white : ReaColors.black,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ModeFilter extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;
  const _ModeFilter({required this.value, required this.onChanged});

  static const _options = [
    ('at_provider', '🏠 Chez le pro', Icons.store_rounded),
    ('at_home', '🚗 À domicile', Icons.home_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _options.map((opt) {
        final isSelected = value == opt.$1;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(isSelected ? null : opt.$1),
            child: Container(
              margin: EdgeInsets.only(
                right: opt.$1 == _options.last.$1 ? 0 : 8,
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? ReaColors.black : ReaColors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? ReaColors.black : const Color(0xFFE5E7EB),
                ),
              ),
              child: Column(
                children: [
                  Icon(opt.$3,
                      color: isSelected
                          ? ReaColors.yellow
                          : const Color(0xFF9CA3AF),
                      size: 24),
                  const SizedBox(height: 6),
                  Text(
                    opt.$2,
                    style: ReaTextStyles.bodySmall.copyWith(
                      color: isSelected ? ReaColors.white : ReaColors.black,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
