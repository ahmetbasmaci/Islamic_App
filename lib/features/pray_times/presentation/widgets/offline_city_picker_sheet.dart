import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/services/offline_cities_catalog.dart';

/// Searchable offline global city picker sheet (works 100% without GPS or internet).
class OfflineCityPickerSheet extends StatefulWidget {
  const OfflineCityPickerSheet({
    super.key,
    required this.currentCityId,
  });

  final String? currentCityId;

  /// Returns:
  /// - `city`: selected [OfflineCity]
  /// - `useGps: true`: user chose automatic GPS location
  /// - `null`: user dismissed sheet without changing
  static Future<({bool useGps, OfflineCity? city})?> show(
    BuildContext context, {
    String? currentCityId,
  }) {
    return showModalBottomSheet<({bool useGps, OfflineCity? city})>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OfflineCityPickerSheet(currentCityId: currentCityId),
    );
  }

  @override
  State<OfflineCityPickerSheet> createState() => _OfflineCityPickerSheetState();
}

class _OfflineCityPickerSheetState extends State<OfflineCityPickerSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<OfflineCity> _filtered = OfflineCitiesCatalog.cities;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _filtered = OfflineCitiesCatalog.search(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = context.localeCode;
    final primary = context.themeColors.primary;
    final sheetBg = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;

    return Container(
      height: context.height * 0.82,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: onBg.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Icon(Icons.location_city_rounded, color: primary, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.prayerLocationSelectCityTitle,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchCtrl,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded, color: primary),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                  hintText: s.prayerLocationSearchCityHint,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Material(
                color: primary.withValues(alpha: context.isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).pop((useGps: true, city: null));
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Icon(Icons.my_location_rounded, color: primary, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.prayerLocationUseGps,
                            style: TextStyle(
                              fontSize: 13.8,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                        if (widget.currentCityId == null)
                          Icon(Icons.check_circle_rounded, color: primary, size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: border),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(
                      child: Text(
                        s.prayerLocationNoCityFound,
                        style: TextStyle(
                          fontSize: 14,
                          color: onBg.withValues(alpha: 0.65),
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) =>
                          Divider(height: 1, indent: 16, endIndent: 16, color: border),
                      itemBuilder: (context, index) {
                        final city = _filtered[index];
                        final selected = city.id == widget.currentCityId;
                        return ListTile(
                          selected: selected,
                          leading: Icon(
                            Icons.location_on_outlined,
                            color: selected ? primary : onBg.withValues(alpha: 0.55),
                          ),
                          title: Text(
                            city.localizedName(locale),
                            style: TextStyle(
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(city.localizedCountry(locale)),
                          trailing: selected
                              ? Icon(Icons.check_circle_rounded, color: primary)
                              : null,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).pop((useGps: false, city: city));
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
