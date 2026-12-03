part of '../screens.dart';

/// Vertical, collapsible category selector.
///
/// Shows a single box with the currently selected category. When tapped, the
/// full list of categories is revealed vertically (accordion style) and
/// automatically scrolled to the currently selected category.
class CategoryDropdownBar extends StatefulWidget {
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
  State<CategoryDropdownBar> createState() => _CategoryDropdownBarState();
}

class _CategoryDropdownBarState extends State<CategoryDropdownBar> {
  static const double _itemHeight = 44;
  static const double _listPadding = 6;
  static const double _maxListHeight = 320;

  final ScrollController _scrollController = ScrollController();

  int get _safeIndex => (widget.selectedIndex >= 0 &&
          widget.selectedIndex < widget.labels.length)
      ? widget.selectedIndex
      : 0;

  @override
  void initState() {
    super.initState();
    if (widget.expanded) _scheduleScrollToSelected();
  }

  @override
  void didUpdateWidget(covariant CategoryDropdownBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expanded &&
        (!oldWidget.expanded ||
            oldWidget.selectedIndex != widget.selectedIndex)) {
      _scheduleScrollToSelected();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scheduleScrollToSelected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      if (widget.labels.isEmpty) return;

      // Center the selected row inside the visible list area.
      final viewport = _scrollController.position.viewportDimension;
      final target = _listPadding +
          (_safeIndex * _itemHeight) -
          ((viewport - _itemHeight) / 2);
      final offset = target
          .clamp(0.0, _scrollController.position.maxScrollExtent)
          .toDouble();

      _scrollController.jumpTo(offset);
    });
  }

  @override
  Widget build(BuildContext context) {
    final safeIndex = _safeIndex;

    return Column(
      children: [
        // Collapsed box: only the selected category is visible
        GestureDetector(
          onTap: widget.onToggle,
          behavior: HitTestBehavior.opaque,
          child: Container(
            height: 46,
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF10141B),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: widget.expanded
                    ? const Color(0xFFD5B055)
                    : const Color(0x40D5B055),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                if (widget.favoriteFlags.isNotEmpty &&
                    widget.favoriteFlags[safeIndex]) ...[
                  const Icon(
                    FontAwesomeIcons.solidHeart,
                    size: 13,
                    color: Color(0xFFFF4D6D),
                  ),
                  const SizedBox(width: 7),
                ],
                Expanded(
                  child: Text(
                    widget.labels.isNotEmpty ? widget.labels[safeIndex] : "",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: styleTitle.copyWith(
                      fontSize: 13,
                      color: const Color(0xFFFCE38A),
                    ),
                  ),
                ),
                Icon(
                  widget.expanded
                      ? FluentIcons.chevron_up
                      : FluentIcons.chevron_down,
                  size: 12,
                  color: const Color(0xFFD5B055),
                ),
              ],
            ),
          ),
        ),

        // Expanded vertical list
        if (widget.expanded)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            constraints: const BoxConstraints(maxHeight: _maxListHeight),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1217),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: const Color(0x33D5B055),
                width: 1,
              ),
            ),
            child: ListView.builder(
              controller: _scrollController,
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: _listPadding),
              itemCount: widget.labels.length,
              itemBuilder: (_, i) {
                final isSelected = i == safeIndex;
                final isFav =
                    widget.favoriteFlags.isNotEmpty && widget.favoriteFlags[i];
                return GestureDetector(
                  onTap: () => widget.onSelected(i),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    height: _itemHeight,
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
                            widget.labels[i],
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
