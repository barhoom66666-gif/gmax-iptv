part of '../screens.dart';

/// Search field shown at the top of the movies / series / live sections.
class SectionSearchBar extends StatelessWidget {
  const SectionSearchBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final hasText = controller.text.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: AppPalette.cardDark,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x33D5B055), width: 1),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            Icon(
              FluentIcons.search,
              size: 18,
              color: AppPalette.subtext,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: material.TextField(
                controller: controller,
                onChanged: onChanged,
                textInputAction: material.TextInputAction.search,
                style: styleBody.copyWith(
                  fontSize: 13,
                  color: AppPalette.text,
                ),
                cursorColor: const Color(0xFFD5B055),
                decoration: material.InputDecoration(
                  hintText: hint,
                  hintStyle: styleBody.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.normal,
                    color: AppPalette.hint,
                  ),
                  border: material.InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            if (hasText)
              IconButton(
                icon: Icon(
                  FluentIcons.clear,
                  size: 16,
                  color: AppPalette.subtext,
                ),
                onPressed: () {
                  controller.clear();
                  onChanged("");
                },
              )
            else
              const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}
