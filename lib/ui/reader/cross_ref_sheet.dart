import 'package:church_reading_app/core/theme/app_theme.dart';
import 'package:church_reading_app/models/resource_models.dart';
import 'package:church_reading_app/services/library_repository.dart';
import 'package:church_reading_app/services/resources_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Bảng tìm kiếm trong sách, tham chiếu chéo toàn thư viện & tra cứu Wikipedia tích hợp.
class CrossRefAndSearchSheet extends StatefulWidget {
  const CrossRefAndSearchSheet({
    super.key,
    required this.initialQuery,
    required this.library,
    required this.resources,
    required this.palette,
    required this.onJumpToResult,
  });

  final String initialQuery;
  final LibraryRepository library;
  final ResourcesRepository resources;
  final ReadingPalette palette;
  final void Function(String bookId, int chapterIndex, int blockIndex)
      onJumpToResult;

  @override
  State<CrossRefAndSearchSheet> createState() => _CrossRefAndSearchSheetState();
}

class _CrossRefAndSearchSheetState extends State<CrossRefAndSearchSheet> {
  late final TextEditingController _controller;
  List<CrossReferenceItem> _results = [];
  String? _wikiSummary;
  bool _loadingWiki = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    if (widget.initialQuery.trim().isNotEmpty) {
      _runSearch(widget.initialQuery);
    }
  }

  Future<void> _runSearch(String query) async {
    final matches = widget.library.searchAcrossLibrary(query);
    setState(() {
      _results = matches;
      _wikiSummary = null;
      _loadingWiki = query.trim().length >= 3;
    });
    if (query.trim().length >= 3) {
      final summary = await widget.resources.fetchWikipediaSummary(query);
      if (mounted) {
        setState(() {
          _wikiSummary = summary;
          _loadingWiki = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      decoration: BoxDecoration(
        color: palette.elevatedSurface,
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
                color: palette.divider,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      autofocus: widget.initialQuery.isEmpty,
                      onSubmitted: _runSearch,
                      onChanged: (v) {
                        setState(() {
                          _results = widget.library.searchAcrossLibrary(v);
                        });
                      },
                      style: TextStyle(color: palette.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Tìm trong sách, tham chiếu chéo, Wikipedia...',
                        hintStyle: TextStyle(color: palette.textSecondary),
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: palette.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: palette.divider),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close_rounded, color: palette.textSecondary),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  // Wikipedia panel
                  if (_loadingWiki)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: LinearProgressIndicator(),
                    )
                  else if (_wikiSummary != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.public_rounded,
                                  size: 18, color: palette.accent),
                              const SizedBox(width: 6),
                              Text(
                                'Tóm tắt Wikipedia',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: palette.accent,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () {
                                  final url = Uri.parse(
                                    'https://vi.wikipedia.org/wiki/${Uri.encodeComponent(_controller.text.trim())}',
                                  );
                                  launchUrl(url,
                                      mode: LaunchMode.inAppBrowserView);
                                },
                                child: const Text('Mở bài viết'),
                              ),
                            ],
                          ),
                          Text(
                            _wikiSummary!,
                            maxLines: 5,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textPrimary,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),

                  Text(
                    'Tham chiếu trong thư viện (${_results.length})',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: palette.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_results.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'Nhập ít nhất 2 ký tự để tìm trong sách và toàn thư viện.',
                          style: TextStyle(color: palette.textSecondary),
                        ),
                      ),
                    )
                  else
                    ..._results.map(
                      (item) => Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(
                            '${item.bookTitle} • ${item.chapterTitle}',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: palette.accent,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              item.snippet,
                              style: TextStyle(
                                color: palette.textPrimary,
                                height: 1.45,
                              ),
                            ),
                          ),
                          onTap: () {
                            Navigator.pop(context);
                            widget.onJumpToResult(
                              item.bookId,
                              item.chapterIndex,
                              item.blockIndex,
                            );
                          },
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
