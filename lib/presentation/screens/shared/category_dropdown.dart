part of '../screens.dart';

/// Vertical, collapsible category selector.
///
/// Shows a single box with the currently selected category. When tapped, the
/// full list of categories is revealed vertically (accordion style).
class CategoryDropdownBar extends StatelessWidget {
  final List<String> labels;
  final List<bool> favoriteFlags;
  final int selectedIndex;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<int> onSelected;

  const CategoryDropdownBar({
    super.key,
    required this.labels,
    required this.favoriteFlags,
    required this.selectedIndex,
    required this.expanded,
    required this.onToggle,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final safeIndex =
        (selectedIndex >= 0 && selectedIndex < labels.length) ? selectedIndex : 0;

    return Column(
      children: [
        // Collapsed box: only the selected category is visible
        GestureDetector(
          onTap: onToggle,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 46,
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF10141B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: expanded
                    ? const Color(0xFFD5B055)
                    : const Color(0x40D5B055),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                if (favoriteFlags.isNotEmpty && favoriteFlags[safeIndex]) ...[
                  const Icon(
                    FontAwesomeIcons.solidHeart,
                    size: 13,
                    color: Color(0xFFFF4D6D),
                  ),
                  const SizedBox(width: 7),
                ],
                Expanded(
                  child: Text(
                    labels.isNotEmpty ? labels[safeIndex] : "",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: styleTitle.copyWith(
                      fontSize: 13,
                      color: const Color(0xFFFCE38A),
                    ),
                  ),
                ),
                Icon(
                  expanded ? FluentIcons.chevron_up : FluentIcons.chevron_down,
                  size: 12,
                  color: const Color(0xFFD5B055),
                ),
              ],
            ),
          ),
        ),

        // Expanded vertical list
        if (expanded)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            constraints: const BoxConstraints(maxHeight: 320),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1217),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0x33D5B055),
                width: 1,
              ),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: labels.length,
              itemBuilder: (_, i) {
                final isSelected = i == safeIndex;
                final isFav = favoriteFlags.isNotEmpty && favoriteFlags[i];
                return GestureDetector(
                  onTap: () => onSelected(i),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    color: isSelected
                        ? const Color(0x26D5B055)
                        : Colors.transparent,
                    child: Row(
                      children: [
                        if (isFav) ...[
                          const Icon(
                            FontAwesomeIcons.solidHeart,
                            size: 12,
                            color: Color(0xFFFF4D6D),
                          ),
                          const SizedBox(width: 7),
                        ],
                        Expanded(
                          child: Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: styleBody.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? const Color(0xFFFCE38A)
                                  : Colors.white,
                            ),
                          ),
                        ),
                        if (isSelected)
                          const Icon(
                            FluentIcons.check_mark,
                            size: 12,
                            color: Color(0xFFD5B055),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
