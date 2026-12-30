import 'package:material_ui/material_ui.dart';

import '../../domain/chapter_info.dart';
import '../../domain/scripture_topic.dart';

class TopicTabBar extends StatelessWidget {
  final List<ScriptureTopic> topics;
  final ScriptureTopic selectedTopic;
  final void Function(ScriptureTopic topic) onTopicSelected;
  final void Function(ChapterInfo chapter) onChapterSelected;
  final String activeReference;

  const TopicTabBar({
    super.key,
    required this.topics,
    required this.selectedTopic,
    required this.onTopicSelected,
    required this.onChapterSelected,
    required this.activeReference,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Topic Selector Chips
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < topics.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _TopicSelectorChip(
                    topic: topics[i],
                    isSelected: selectedTopic.id == topics[i].id,
                    onTap: () => onTopicSelected(topics[i]),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Chapter Chips for Selected Topic
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < selectedTopic.chapters.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _TopicChapterChip(
                    chapter: selectedTopic.chapters[i],
                    isCurrent:
                        selectedTopic.chapters[i].reference.toUpperCase() ==
                        activeReference.toUpperCase(),
                    onTap: () => onChapterSelected(selectedTopic.chapters[i]),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TopicSelectorChip extends StatelessWidget {
  const _TopicSelectorChip({required this.topic, required this.isSelected, required this.onTap});

  final ScriptureTopic topic;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: topic.title,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF6366F1) : const Color(0xFF1E1B4B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF818CF8)
                    : const Color(0xFF3730A3).withValues(alpha: 0.8),
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: Text(
              '${topic.iconEmoji} ${topic.title}',
              softWrap: false,
              overflow: TextOverflow.visible,
              style: TextStyle(
                color: isSelected ? Colors.white : const Color(0xFFF8FAFC),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                fontSize: 12,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopicChapterChip extends StatelessWidget {
  const _TopicChapterChip({required this.chapter, required this.isCurrent, required this.onTap});

  final ChapterInfo chapter;
  final bool isCurrent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isCurrent,
      label: chapter.reference,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isCurrent
                  ? const Color(0xFFFBBF24).withValues(alpha: 0.25)
                  : const Color(0xFF0F0E26),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isCurrent ? const Color(0xFFFBBF24) : Colors.white24,
                width: 1.0,
              ),
            ),
            child: Text(
              chapter.reference,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: TextStyle(
                color: isCurrent ? const Color(0xFFFBBF24) : const Color(0xFFF8FAFC),
                fontSize: 11,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
