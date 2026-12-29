import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Tạo thẻ trích dẫn sạch đẹp từ đoạn văn bôi đen để chia sẻ vào nhóm/thảo luận.
class QuoteCardSheet extends StatelessWidget {
  const QuoteCardSheet({
    super.key,
    required this.quoteText,
    required this.book,
    required this.chapterTitle,
    required this.palette,
    required this.onShareToDiscussion,
  });

  final String quoteText;
  final Book book;
  final String chapterTitle;
  final ReadingPalette palette;
  final VoidCallback onShareToDiscussion;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.divider,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: palette.scriptureBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: palette.scriptureBorder, width: 1.2),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.format_quote_rounded,
                      size: 32,
                      color: palette.accent,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      quoteText,
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 18,
                        height: 1.55,
                        color: palette.textPrimary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Divider(color: palette.divider),
                    const SizedBox(height: 10),
                    Text(
                      book.title,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${book.author} • $chapterTitle',
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(
                            text:
                                '“$quoteText”\n— ${book.title} (${book.author})',
                          ),
                        );
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Đã sao chép thẻ trích dẫn.'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('Sao chép'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        onShareToDiscussion();
                      },
                      icon: const Icon(Icons.forum_outlined),
                      label: const Text('Chia sẻ nhóm'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
