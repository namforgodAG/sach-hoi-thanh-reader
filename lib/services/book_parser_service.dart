import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:church_reading_app/models/book.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

class BookImportException implements Exception {
  const BookImportException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Bộ phân tích đa định dạng: .epub, .pdf, .docx, .md, .txt.
/// Trích xuất ảnh bìa gốc, mục lục nhiều cấp, chú thích, đoạn văn và hình ảnh PNG.
class BookParserService {
  const BookParserService();

  Future<Book> parseBytes({
    required Uint8List bytes,
    required String fileName,
    String? savedLocalPath,
  }) async {
    final ext = _extensionOf(fileName);
    final baseTitle = _stripExtension(fileName);
    final bookId = 'user_${DateTime.now().millisecondsSinceEpoch}';

    switch (ext) {
      case 'epub':
        return _parseEpub(
          bytes: bytes,
          bookId: bookId,
          fallbackTitle: baseTitle,
          localPath: savedLocalPath,
        );
      case 'pdf':
        return _parsePdf(
          bytes: bytes,
          bookId: bookId,
          fallbackTitle: baseTitle,
          localPath: savedLocalPath,
        );
      case 'docx':
        return _parseDocx(
          bytes: bytes,
          bookId: bookId,
          fallbackTitle: baseTitle,
          localPath: savedLocalPath,
        );
      case 'md':
        return _parseMarkdownOrText(
          content: utf8.decode(bytes, allowMalformed: true),
          bookId: bookId,
          fallbackTitle: baseTitle,
          format: 'MD',
          localPath: savedLocalPath,
          isMarkdown: true,
        );
      case 'txt':
        return _parseMarkdownOrText(
          content: utf8.decode(bytes, allowMalformed: true),
          bookId: bookId,
          fallbackTitle: baseTitle,
          format: 'TXT',
          localPath: savedLocalPath,
          isMarkdown: false,
        );
      default:
        throw BookImportException(
          'Định dạng .$ext chưa được hỗ trợ. Vui lòng chọn tệp .epub, .pdf, .docx, .md hoặc .txt.',
        );
    }
  }

  Book _parseEpub({
    required Uint8List bytes,
    required String bookId,
    required String fallbackTitle,
    String? localPath,
  }) {
    late Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const BookImportException(
        'Tệp EPUB bị lỗi cấu trúc hoặc không thể giải nén. Vui lòng kiểm tra lại tệp gốc.',
      );
    }

    final fileMap = <String, ArchiveFile>{};
    for (final file in archive.files) {
      if (file.isFile) {
        fileMap[file.name.replaceAll('\\', '/')] = file;
      }
    }

    // 1. Locate OPF path from META-INF/container.xml
    String? opfPath;
    final containerFile = fileMap['META-INF/container.xml'];
    if (containerFile != null) {
      try {
        final containerXml = XmlDocument.parse(
          utf8.decode(containerFile.content as List<int>, allowMalformed: true),
        );
        final rootfile = containerXml.findAllElements('rootfile').firstOrNull;
        opfPath = rootfile?.getAttribute('full-path');
      } catch (_) {}
    }
    opfPath ??= fileMap.keys.firstWhere(
      (k) => k.toLowerCase().endsWith('.opf'),
      orElse: () => '',
    );

    if (opfPath.isEmpty || !fileMap.containsKey(opfPath)) {
      throw const BookImportException(
        'Tệp EPUB không chứa thông tin mục lục chuẩn (.opf).',
      );
    }

    final opfDir = opfPath.contains('/')
        ? opfPath.substring(0, opfPath.lastIndexOf('/') + 1)
        : '';

    final opfXml = XmlDocument.parse(
      utf8.decode(fileMap[opfPath]!.content as List<int>, allowMalformed: true),
    );

    final title = _firstElementText(opfXml, 'title') ?? fallbackTitle;
    final author = _firstElementText(opfXml, 'creator') ?? 'Tác giả chưa rõ';
    final description = _firstElementText(opfXml, 'description') ??
        'Sách điện tử được nhập từ tệp EPUB cục bộ.';

    // 2. Manifest & cover extraction
    final manifest = <String, String>{};
    final manifestMediaTypes = <String, String>{};
    String? coverHref;
    String? ncxHref;
    String? navHref;

    String? metaCoverId;
    for (final meta in opfXml.findAllElements('meta')) {
      if (meta.getAttribute('name')?.toLowerCase() == 'cover') {
        metaCoverId = meta.getAttribute('content');
      }
    }

    for (final item in opfXml.findAllElements('item')) {
      final id = item.getAttribute('id') ?? '';
      final href = item.getAttribute('href') ?? '';
      final mediaType = item.getAttribute('media-type') ?? '';
      final props = item.getAttribute('properties') ?? '';
      final fullHref = _resolvePath(opfDir, href);

      if (id.isNotEmpty && href.isNotEmpty) {
        manifest[id] = fullHref;
        manifestMediaTypes[id] = mediaType;
      }
      if (props.contains('cover-image') ||
          (metaCoverId != null && id == metaCoverId)) {
        coverHref = fullHref;
      }
      if (mediaType == 'application/x-dtbncx+xml') {
        ncxHref = fullHref;
      }
      if (props.contains('nav')) {
        navHref = fullHref;
      }
    }

    coverHref ??= fileMap.keys.firstWhere(
      (k) =>
          k.toLowerCase().contains('cover') &&
          (k.toLowerCase().endsWith('.png') ||
              k.toLowerCase().endsWith('.jpg') ||
              k.toLowerCase().endsWith('.jpeg')),
      orElse: () => '',
    );

    String? coverBase64;
    if (coverHref.isNotEmpty && fileMap.containsKey(coverHref)) {
      coverBase64 = base64Encode(fileMap[coverHref]!.content as List<int>);
    }

    // 3. Collect footnotes across ALL HTML/XHTML files (including endnotes files outside spine)
    final htmlFiles = fileMap.entries
        .where((e) {
          final lower = e.key.toLowerCase();
          return lower.endsWith('.xhtml') ||
              lower.endsWith('.html') ||
              lower.endsWith('.htm');
        })
        .toList();

    final referencedTargets = <String>{};
    final htmlStrings = <String, String>{};
    final hrefAnchorRe = RegExp(
      r'''href\s*=\s*["']([^"']*#([^"'#\s]+))["']''',
      caseSensitive: false,
    );
    for (final entry in htmlFiles) {
      final raw = utf8.decode(entry.value.content as List<int>, allowMalformed: true);
      htmlStrings[entry.key] = raw;
      for (final m in hrefAnchorRe.allMatches(raw)) {
        final targetId = Uri.decodeFull(m.group(2) ?? '').trim();
        if (targetId.isNotEmpty) {
          referencedTargets.add(targetId);
          referencedTargets.add(targetId.toLowerCase());
        }
      }
    }

    final footnotes = <String, BookFootnote>{};
    for (final entry in htmlStrings.entries) {
      final fileBase = entry.key.split('/').last;
      _extractFootnotesFromHtmlDocument(
        html: entry.value,
        fileBaseName: fileBase,
        referencedTargets: referencedTargets,
        out: footnotes,
      );
    }

    // 4. Spine order -> Chapters
    final spineHrefs = <String>[];
    for (final itemref in opfXml.findAllElements('itemref')) {
      final idref = itemref.getAttribute('idref');
      if (idref != null && manifest.containsKey(idref)) {
        spineHrefs.add(manifest[idref]!);
      }
    }

    final chapters = <BookChapter>[];
    final hrefToChapterIndex = <String, int>{};

    for (var i = 0; i < spineHrefs.length; i++) {
      final href = spineHrefs[i];
      final file = fileMap[href];
      if (file == null) continue;
      final html = htmlStrings[href] ??
          utf8.decode(file.content as List<int>, allowMalformed: true);
      final parsed = _parseXhtmlChapter(
        html: html,
        chapterIndex: chapters.length,
        chapterDir: href.contains('/')
            ? href.substring(0, href.lastIndexOf('/') + 1)
            : '',
        fileMap: fileMap,
        footnotesOut: footnotes,
        referencedTargets: referencedTargets,
      );
      if (parsed.blocks.isEmpty) continue;
      hrefToChapterIndex[href] = chapters.length;
      hrefToChapterIndex[href.split('/').last] = chapters.length;
      chapters.add(parsed);
    }

    if (chapters.isEmpty) {
      throw const BookImportException(
        'Không tìm thấy nội dung chữ có thể đọc trong tệp EPUB này.',
      );
    }

    // 5. Multi-level TOC from NCX or NAV
    var toc = <TocEntry>[];
    if (ncxHref != null && fileMap.containsKey(ncxHref)) {
      toc = _parseNcxToc(
        utf8.decode(fileMap[ncxHref]!.content as List<int>, allowMalformed: true),
        opfDir,
        hrefToChapterIndex,
      );
    } else if (navHref != null && fileMap.containsKey(navHref)) {
      toc = _parseNavToc(
        utf8.decode(fileMap[navHref]!.content as List<int>, allowMalformed: true),
        opfDir,
        hrefToChapterIndex,
      );
    }
    if (toc.isEmpty) {
      toc = [
        for (var i = 0; i < chapters.length; i++)
          TocEntry(
            id: 'toc_$i',
            title: chapters[i].title,
            chapterIndex: i,
            level: 0,
          ),
      ];
    }

    return Book(
      id: bookId,
      title: title.trim(),
      author: author.trim(),
      description: _stripHtmlTags(description).trim(),
      category: 'Sách đã nhập',
      chapters: chapters,
      toc: toc,
      footnotes: footnotes,
      coverBytesBase64: coverBase64,
      sourceFormat: 'EPUB',
      localFilePath: localPath,
      isSample: false,
      addedAtIso: DateTime.now().toIso8601String(),
    );
  }

  BookChapter _parseXhtmlChapter({
    required String html,
    required int chapterIndex,
    required String chapterDir,
    required Map<String, ArchiveFile> fileMap,
    required Map<String, BookFootnote> footnotesOut,
    required Set<String> referencedTargets,
  }) {
    final blocks = <ContentBlock>[];
    String? chapterTitle;

    // Try XML parser first; gracefully fallback to tag regex if malformed HTML
    try {
      final doc = XmlDocument.parse(html);
      final body = doc.findAllElements('body').firstOrNull ?? doc.rootElement;
      _collectFootnotesFromXml(body, footnotesOut, referencedTargets: referencedTargets);
      _walkXmlBlocks(
        element: body,
        chapterIndex: chapterIndex,
        chapterDir: chapterDir,
        fileMap: fileMap,
        blocksOut: blocks,
        onTitle: (t) => chapterTitle ??= t,
      );
    } catch (_) {
      final cleaned = html
          .replaceAll(RegExp(r'<script[\s\S]*?</script>', caseSensitive: false), '')
          .replaceAll(RegExp(r'<style[\s\S]*?</style>', caseSensitive: false), '');
      final pMatches = RegExp(
        r'<(h1|h2|h3|p|blockquote|li)([^>]*)>([\s\S]*?)</\1>',
        caseSensitive: false,
      ).allMatches(cleaned);
      var bIdx = 0;
      for (final m in pMatches) {
        final tag = (m.group(1) ?? 'p').toLowerCase();
        final attrs = (m.group(2) ?? '').toLowerCase();
        final innerHtml = m.group(3) ?? '';
        if (attrs.contains('footnote') || attrs.contains('endnote')) {
          continue;
        }
        final richSegs = _extractInlineSegmentsFromRawHtml(innerHtml);
        final text = _decodeHtmlEntities(_stripHtmlTags(innerHtml)).trim();
        if (text.isEmpty) continue;
        final type = switch (tag) {
          'h1' => ContentBlockType.heading1,
          'h2' => ContentBlockType.heading2,
          'h3' => ContentBlockType.heading3,
          'blockquote' => ContentBlockType.blockquote,
          _ => ContentBlockType.paragraph,
        };
        if (tag == 'h1' || tag == 'h2') {
          chapterTitle ??= text;
        }
        blocks.add(
          ContentBlock(
            id: 'ep_${chapterIndex}_${bIdx++}',
            type: type,
            text: text,
            centered: tag == 'h1',
            indentFirstLine: type == ContentBlockType.paragraph,
            richSegments: richSegs.any((s) => s.footnoteId != null || s.italic || s.bold)
                ? richSegs
                : null,
          ),
        );
      }
    }

    return BookChapter(
      id: 'ep_ch_$chapterIndex',
      title: chapterTitle ?? 'Chương ${chapterIndex + 1}',
      blocks: blocks,
    );
  }

  void _extractFootnotesFromHtmlDocument({
    required String html,
    required String fileBaseName,
    required Set<String> referencedTargets,
    required Map<String, BookFootnote> out,
  }) {
    try {
      final doc = XmlDocument.parse(html);
      final body = doc.findAllElements('body').firstOrNull ?? doc.rootElement;
      _collectFootnotesFromXml(
        body,
        out,
        fileBaseName: fileBaseName,
        referencedTargets: referencedTargets,
      );
      return;
    } catch (_) {
      // Malformed HTML fallback: extract elements with id="..." or <a id="..."> inside <p>/<li>/<aside>/<div>
      final blockRe = RegExp(
        r'<(aside|li|p|div|dd)([^>]*)>([\s\S]*?)</\1>',
        caseSensitive: false,
      );
      final idRe = RegExp(r'''(?:id|name)\s*=\s*["']([^"']+)["']''', caseSensitive: false);
      for (final m in blockRe.allMatches(html)) {
        final attrs = m.group(2) ?? '';
        final inner = m.group(3) ?? '';
        final blockIds = <String>[
          for (final im in idRe.allMatches(attrs)) (im.group(1) ?? '').trim(),
          for (final im in idRe.allMatches(inner)) (im.group(1) ?? '').trim(),
        ].where((id) => id.isNotEmpty).toList();
        if (blockIds.isEmpty) continue;

        final lowerAttrs = attrs.toLowerCase();
        final isFnBlock = lowerAttrs.contains('footnote') ||
            lowerAttrs.contains('endnote') ||
            lowerAttrs.contains('rearnote') ||
            blockIds.any((id) =>
                referencedTargets.contains(id) ||
                referencedTargets.contains(id.toLowerCase()) ||
                _looksLikeFootnoteId(id));
        if (!isFnBlock) continue;

        // Avoid capturing huge container divs holding multiple paragraphs
        if ((m.group(1) ?? '').toLowerCase() == 'div' &&
            RegExp(r'<(p|li|aside)\b', caseSensitive: false).hasMatch(inner)) {
          continue;
        }

        final txt = _cleanFootnoteText(_decodeHtmlEntities(_stripHtmlTags(inner)));
        if (txt.isEmpty) continue;

        final italics = RegExp(r'<(?:em|i)[^>]*>([\s\S]*?)</(?:em|i)>', caseSensitive: false)
            .allMatches(inner)
            .map((im) => _decodeHtmlEntities(_stripHtmlTags(im.group(1) ?? '')).trim())
            .where((e) => e.isNotEmpty)
            .toList();

        for (final id in blockIds) {
          _registerFootnote(
            out: out,
            id: id,
            fileBaseName: fileBaseName,
            plainText: txt,
            italics: italics,
          );
        }
      }
    }
  }

  bool _looksLikeFootnoteId(String id) {
    final l = id.toLowerCase();
    return l.startsWith('fn') ||
        l.startsWith('_fn') ||
        l.startsWith('ftn') ||
        l.startsWith('_ftn') ||
        l.startsWith('note') ||
        l.startsWith('endnote') ||
        l.startsWith('footnote') ||
        RegExp(r'^(en|n|c\d+n|ch\d+[_-]?n)\d+$').hasMatch(l) ||
        l.contains('footnote') ||
        l.contains('endnote');
  }

  String _cleanFootnoteText(String raw) {
    var txt = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    // Bỏ mũi tên quay lại ở đầu/cuối (↑, ↩, ⤴) và dấu lặp số chú thích đầu dòng như "[1] " hoặc "1. "
    txt = txt.replaceFirst(RegExp(r'^[↑↩⤴^]+\s*'), '');
    txt = txt.replaceFirst(RegExp(r'^\[?\d{1,3}\]?[\.\)\:]?\s+'), '');
    txt = txt.replaceFirst(RegExp(r'\s*[↑↩⤴]+$'), '').trim();
    return txt;
  }

  void _registerFootnote({
    required Map<String, BookFootnote> out,
    required String id,
    required String plainText,
    required List<String> italics,
    String fileBaseName = '',
  }) {
    if (id.isEmpty || plainText.isEmpty) return;
    final numMatch = RegExp(r'(\d+)').firstMatch(id);
    final numLabel = numMatch?.group(1) ?? '${out.length + 1}';
    final fn = BookFootnote(
      id: id,
      numberLabel: numLabel,
      plainText: plainText,
      italicParts: italics,
    );
    out[id] = fn;
    out.putIfAbsent(id.toLowerCase(), () => fn);
    if (fileBaseName.isNotEmpty) {
      out.putIfAbsent('$fileBaseName#$id', () => fn);
    }
    if (numMatch != null) {
      out.putIfAbsent('fn$numLabel', () => fn);
    }
  }

  void _collectFootnotesFromXml(
    XmlElement root,
    Map<String, BookFootnote> out, {
    String fileBaseName = '',
    Set<String> referencedTargets = const {},
  }) {
    const blockTags = {'p', 'li', 'aside', 'dd', 'blockquote', 'div'};

    for (final el in root.descendants.whereType<XmlElement>()) {
      final id = (el.getAttribute('id') ?? el.getAttribute('name') ?? '').trim();
      if (id.isEmpty) continue;

      final tag = el.name.local.toLowerCase();
      final epubType = (el.getAttribute('epub:type') ?? el.getAttribute('type') ?? '').toLowerCase();
      final role = (el.getAttribute('role') ?? '').toLowerCase();
      final cls = (el.getAttribute('class') ?? '').toLowerCase();

      final isReferenced = referencedTargets.contains(id) ||
          referencedTargets.contains(id.toLowerCase());
      final isExplicitFootnote = epubType.contains('footnote') ||
          epubType.contains('endnote') ||
          epubType.contains('rearnote') ||
          epubType.contains('note') ||
          role.contains('footnote') ||
          role.contains('endnote') ||
          cls.contains('footnote') ||
          cls.contains('endnote') ||
          cls.contains('ftn') ||
          _looksLikeFootnoteId(id);

      if (!isExplicitFootnote && !isReferenced) continue;
      // Ignore back-reference anchors in the body text (e.g. id="fnref1" or epub:type="noteref")
      if (epubType.contains('noteref') ||
          role.contains('noteref') ||
          id.toLowerCase().contains('ref')) {
        continue;
      }

      // If the id is placed on an inline anchor (<a id="ftn1">1</a> or <span id="fn1">),
      // climb up to the enclosing paragraph/list-item/aside to extract the FULL footnote text!
      XmlElement contentEl = el;
      final ownText = el.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();
      final isTinyMarker = ownText.isEmpty ||
          ownText.length <= 8 &&
              RegExp(r'^[\[\(\s]*[\d\*†‡a-zA-Z↑↩\.\)\]]*[\]\)\s]*$').hasMatch(ownText);

      if (!blockTags.contains(tag) || isTinyMarker) {
        XmlNode? parent = el.parent;
        while (parent is XmlElement) {
          final pTag = parent.name.local.toLowerCase();
          if (pTag == 'body' || pTag == 'html') break;
          if (blockTags.contains(pTag)) {
            final hasNestedBlocks = pTag == 'div' &&
                parent.children.whereType<XmlElement>().any(
                      (c) => const {'p', 'li', 'aside', 'div'}.contains(c.name.local.toLowerCase()),
                    );
            if (!hasNestedBlocks) {
              contentEl = parent;
              break;
            }
          }
          parent = parent.parent;
        }
      }

      // Skip huge section containers that wrap multiple paragraphs/headings
      if (contentEl.name.local.toLowerCase() == 'div' &&
          contentEl.findAllElements('p').length > 3) {
        continue;
      }

      final txt = _cleanFootnoteText(contentEl.innerText);
      if (txt.isEmpty) continue;

      final italics = contentEl
          .findAllElements('em')
          .followedBy(contentEl.findAllElements('i'))
          .map((e) => e.innerText.replaceAll(RegExp(r'\s+'), ' ').trim())
          .where((e) => e.isNotEmpty)
          .toList();

      _registerFootnote(
        out: out,
        id: id,
        fileBaseName: fileBaseName,
        plainText: txt,
        italics: italics,
      );
    }
  }

  List<InlineSegment> _extractInlineSegmentsFromRawHtml(String rawHtml) {
    final segments = <InlineSegment>[];
    final tokenRe = RegExp(
      r'<(sup|a)([^>]*)>([\s\S]*?)</\1>|<(em|i|strong|b)[^>]*>([\s\S]*?)</\4>',
      caseSensitive: false,
    );
    var cursor = 0;
    for (final m in tokenRe.allMatches(rawHtml)) {
      if (m.start > cursor) {
        final plain = _decodeHtmlEntities(_stripHtmlTags(rawHtml.substring(cursor, m.start)));
        if (plain.isNotEmpty) {
          segments.add(InlineSegment(text: plain));
        }
      }
      final tag = (m.group(1) ?? m.group(4) ?? '').toLowerCase();
      if (tag == 'sup' || tag == 'a') {
        final attrs = m.group(2) ?? '';
        final inner = m.group(3) ?? '';
        final label = _decodeHtmlEntities(_stripHtmlTags(inner))
            .trim()
            .replaceAll('[', '')
            .replaceAll(']', '');
        final hrefMatch = RegExp(
          r'''href\s*=\s*["']([^"']*#([^"'#\s]+))["']''',
          caseSensitive: false,
        ).firstMatch('$attrs $inner');
        if (hrefMatch != null && label.isNotEmpty) {
          final targetId = Uri.decodeFull(hrefMatch.group(2) ?? '');
          segments.add(InlineSegment(text: label, footnoteId: targetId));
        } else if (tag == 'sup' && label.isNotEmpty) {
          segments.add(InlineSegment(text: label, footnoteId: 'fn$label'));
        } else if (label.isNotEmpty) {
          segments.add(InlineSegment(text: label));
        }
      } else {
        final inner = _decodeHtmlEntities(_stripHtmlTags(m.group(5) ?? ''));
        if (inner.isNotEmpty) {
          segments.add(
            InlineSegment(
              text: inner,
              bold: tag == 'strong' || tag == 'b',
              italic: tag == 'em' || tag == 'i',
            ),
          );
        }
      }
      cursor = m.end;
    }
    if (cursor < rawHtml.length) {
      final tail = _decodeHtmlEntities(_stripHtmlTags(rawHtml.substring(cursor)));
      if (tail.isNotEmpty) {
        segments.add(InlineSegment(text: tail));
      }
    }
    return segments;
  }

  void _walkXmlBlocks({
    required XmlElement element,
    required int chapterIndex,
    required String chapterDir,
    required Map<String, ArchiveFile> fileMap,
    required List<ContentBlock> blocksOut,
    required void Function(String title) onTitle,
  }) {
    for (final child in element.children.whereType<XmlElement>()) {
      final tag = child.name.local.toLowerCase();
      final cls = (child.getAttribute('class') ?? '').toLowerCase();
      final epubType = (child.getAttribute('epub:type') ?? '').toLowerCase();
      final role = (child.getAttribute('role') ?? '').toLowerCase();
      if (epubType.contains('footnote') ||
          epubType.contains('endnote') ||
          role.contains('footnote') ||
          cls.contains('footnote') ||
          cls.contains('endnote')) {
        continue;
      }

      if (tag == 'img' || tag == 'image') {
        final src = child.getAttribute('src') ??
            child.getAttribute('xlink:href') ??
            child.getAttribute('href') ??
            '';
        final full = _resolvePath(chapterDir, src);
        final imgFile = fileMap[full];
        if (imgFile != null) {
          blocksOut.add(
            ContentBlock(
              id: 'ep_${chapterIndex}_${blocksOut.length}',
              type: ContentBlockType.image,
              text: '',
              indentFirstLine: false,
              imageBytesBase64: base64Encode(imgFile.content as List<int>),
            ),
          );
        }
        continue;
      }

      if (tag == 'hr') {
        blocksOut.add(
          ContentBlock(
            id: 'ep_${chapterIndex}_${blocksOut.length}',
            type: ContentBlockType.divider,
            text: '',
            indentFirstLine: false,
          ),
        );
        continue;
      }

      if (tag == 'h1' ||
          tag == 'h2' ||
          tag == 'h3' ||
          tag == 'p' ||
          tag == 'blockquote' ||
          tag == 'li') {
        final segments = _extractInlineSegments(child);
        final plainText =
            child.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (plainText.isEmpty) {
          _walkXmlBlocks(
            element: child,
            chapterIndex: chapterIndex,
            chapterDir: chapterDir,
            fileMap: fileMap,
            blocksOut: blocksOut,
            onTitle: onTitle,
          );
          continue;
        }

        ContentBlockType type;
        if (tag == 'h1') {
          type = ContentBlockType.heading1;
          onTitle(plainText);
        } else if (tag == 'h2') {
          type = ContentBlockType.heading2;
          onTitle(plainText);
        } else if (tag == 'h3') {
          type = ContentBlockType.heading3;
        } else if (cls.contains('scripture') || cls.contains('bible')) {
          type = ContentBlockType.scriptureBox;
        } else if (cls.contains('biblio') || cls.contains('reference')) {
          type = ContentBlockType.bibliography;
        } else if (cls.contains('poem') || cls.contains('poetry')) {
          type = ContentBlockType.poetry;
        } else if (tag == 'blockquote' || cls.contains('quote')) {
          type = ContentBlockType.blockquote;
        } else {
          type = ContentBlockType.paragraph;
        }

        final styleAttr = (child.getAttribute('style') ?? '').toLowerCase();
        final isCentered =
            tag == 'h1' || styleAttr.contains('text-align: center') || cls.contains('center');

        blocksOut.add(
          ContentBlock(
            id: 'ep_${chapterIndex}_${blocksOut.length}',
            type: type,
            text: plainText,
            centered: isCentered,
            indentFirstLine: type == ContentBlockType.paragraph && !isCentered,
            richSegments: segments.isEmpty ? null : segments,
          ),
        );
        continue;
      }

      _walkXmlBlocks(
        element: child,
        chapterIndex: chapterIndex,
        chapterDir: chapterDir,
        fileMap: fileMap,
        blocksOut: blocksOut,
        onTitle: onTitle,
      );
    }
  }

  List<InlineSegment> _extractInlineSegments(XmlElement element) {
    final segments = <InlineSegment>[];
    void visit(XmlNode node, {bool bold = false, bool italic = false}) {
      if (node is XmlText) {
        final t = node.value.replaceAll(RegExp(r'\s+'), ' ');
        if (t.isNotEmpty) {
          segments.add(InlineSegment(text: t, bold: bold, italic: italic));
        }
      } else if (node is XmlElement) {
        final tag = node.name.local.toLowerCase();
        final nextBold = bold || tag == 'strong' || tag == 'b';
        final nextItalic = italic || tag == 'em' || tag == 'i';
        if (tag == 'a') {
          final href = node.getAttribute('href') ?? '';
          final text = node.innerText.trim();
          if (href.contains('#')) {
            final targetId = href.substring(href.indexOf('#') + 1);
            if (text.isNotEmpty) {
              segments.add(
                InlineSegment(
                  text: text.replaceAll('[', '').replaceAll(']', ''),
                  footnoteId: targetId,
                ),
              );
              return;
            }
          } else if (href.startsWith('http')) {
            segments.add(
              InlineSegment(
                text: text.isEmpty ? href : text,
                linkUrl: href,
                bold: nextBold,
                italic: nextItalic,
              ),
            );
            return;
          }
        }
        if (tag == 'sup') {
          final text = node.innerText.trim().replaceAll('[', '').replaceAll(']', '');
          final anchor = node.findElements('a').firstOrNull;
          final href = anchor?.getAttribute('href') ?? '';
          final fnId = href.contains('#')
              ? href.substring(href.indexOf('#') + 1)
              : 'fn$text';
          if (text.isNotEmpty) {
            segments.add(InlineSegment(text: text, footnoteId: fnId));
            return;
          }
        }
        for (final c in node.children) {
          visit(c, bold: nextBold, italic: nextItalic);
        }
      }
    }

    for (final c in element.children) {
      visit(c);
    }
    return segments;
  }

  List<TocEntry> _parseNcxToc(
    String ncxContent,
    String opfDir,
    Map<String, int> hrefToChapterIndex,
  ) {
    try {
      final doc = XmlDocument.parse(ncxContent);
      final navMap = doc.findAllElements('navMap').firstOrNull;
      if (navMap == null) return const [];

      List<TocEntry> parsePoints(Iterable<XmlElement> points, int level) {
        final entries = <TocEntry>[];
        for (final p in points) {
          final label = p
                  .findElements('navLabel')
                  .firstOrNull
                  ?.findElements('text')
                  .firstOrNull
                  ?.innerText
                  .trim() ??
              '';
          final src = p.findElements('content').firstOrNull?.getAttribute('src') ?? '';
          final cleanSrc = src.split('#').first;
          final resolved = _resolvePath(opfDir, cleanSrc);
          final chIdx = hrefToChapterIndex[resolved] ??
              hrefToChapterIndex[cleanSrc.split('/').last] ??
              0;
          final children = parsePoints(p.findElements('navPoint'), level + 1);
          if (label.isNotEmpty) {
            entries.add(
              TocEntry(
                id: p.getAttribute('id') ?? 'ncx_${level}_${entries.length}',
                title: label,
                chapterIndex: chIdx,
                level: level,
                children: children,
              ),
            );
          }
        }
        return entries;
      }

      return parsePoints(navMap.findElements('navPoint'), 0);
    } catch (_) {
      return const [];
    }
  }

  List<TocEntry> _parseNavToc(
    String navContent,
    String opfDir,
    Map<String, int> hrefToChapterIndex,
  ) {
    try {
      final doc = XmlDocument.parse(navContent);
      final nav = doc.findAllElements('nav').firstOrNull;
      final rootOl = nav?.findElements('ol').firstOrNull;
      if (rootOl == null) return const [];

      List<TocEntry> parseList(XmlElement ol, int level) {
        final entries = <TocEntry>[];
        for (final li in ol.findElements('li')) {
          final a = li.findElements('a').firstOrNull;
          final label = a?.innerText.trim() ?? '';
          final href = (a?.getAttribute('href') ?? '').split('#').first;
          final resolved = _resolvePath(opfDir, href);
          final chIdx = hrefToChapterIndex[resolved] ??
              hrefToChapterIndex[href.split('/').last] ??
              0;
          final childOl = li.findElements('ol').firstOrNull;
          final children =
              childOl != null ? parseList(childOl, level + 1) : const <TocEntry>[];
          if (label.isNotEmpty) {
            entries.add(
              TocEntry(
                id: 'nav_${level}_${entries.length}',
                title: label,
                chapterIndex: chIdx,
                level: level,
                children: children,
              ),
            );
          }
        }
        return entries;
      }

      return parseList(rootOl, 0);
    } catch (_) {
      return const [];
    }
  }

  Book _parsePdf({
    required Uint8List bytes,
    required String bookId,
    required String fallbackTitle,
    String? localPath,
  }) {
    PdfDocument? document;
    try {
      document = PdfDocument(inputBytes: bytes);
      final extractor = PdfTextExtractor(document);
      final chapters = <BookChapter>[];
      final toc = <TocEntry>[];
      var totalTextLength = 0;

      final pageCount = document.pages.count;
      const pagesPerSection = 5;
      for (var start = 0; start < pageCount; start += pagesPerSection) {
        final end = (start + pagesPerSection - 1).clamp(0, pageCount - 1);
        final text = extractor.extractText(
          startPageIndex: start,
          endPageIndex: end,
        );
        totalTextLength += text.trim().length;
        final paragraphs = text
            .split(RegExp(r'\n\s*\n+'))
            .map((e) => e.replaceAll(RegExp(r'\s+'), ' ').trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (paragraphs.isEmpty) continue;

        final sectionTitle = start == end
            ? 'Trang ${start + 1}'
            : 'Trang ${start + 1} – ${end + 1}';
        final blocks = [
          ContentBlock(
            id: 'pdf_${chapters.length}_h',
            type: ContentBlockType.heading2,
            text: sectionTitle,
            indentFirstLine: false,
          ),
          for (var i = 0; i < paragraphs.length; i++)
            ContentBlock(
              id: 'pdf_${chapters.length}_$i',
              type: ContentBlockType.paragraph,
              text: paragraphs[i],
            ),
        ];
        toc.add(
          TocEntry(
            id: 'pdf_toc_${chapters.length}',
            title: sectionTitle,
            chapterIndex: chapters.length,
          ),
        );
        chapters.add(
          BookChapter(
            id: 'pdf_ch_${chapters.length}',
            title: sectionTitle,
            blocks: blocks,
          ),
        );
      }

      if (totalTextLength < 20 || chapters.isEmpty) {
        throw const BookImportException(
          'Tệp PDF này là bản scan dạng ảnh (không có lớp chữ văn bản) nên chưa thể trích xuất chữ để đọc và nghe.',
        );
      }

      final title = document.documentInformation.title.trim().isNotEmpty
          ? document.documentInformation.title.trim()
          : fallbackTitle;
      final author = document.documentInformation.author.trim().isNotEmpty
          ? document.documentInformation.author.trim()
          : 'Tài liệu PDF';

      return Book(
        id: bookId,
        title: title,
        author: author,
        description: 'Tài liệu PDF gồm $pageCount trang, đã lưu ngoại tuyến.',
        category: 'Sách đã nhập',
        chapters: chapters,
        toc: toc,
        sourceFormat: 'PDF',
        localFilePath: localPath,
        isSample: false,
        addedAtIso: DateTime.now().toIso8601String(),
      );
    } on BookImportException {
      rethrow;
    } catch (_) {
      throw const BookImportException(
        'Không thể đọc tệp PDF này. Có thể tệp bị hỏng hoặc có mật khẩu bảo vệ.',
      );
    } finally {
      document?.dispose();
    }
  }

  Book _parseDocx({
    required Uint8List bytes,
    required String bookId,
    required String fallbackTitle,
    String? localPath,
  }) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final docFile = archive.files.firstWhere(
        (f) => f.name == 'word/document.xml',
        orElse: () => throw const BookImportException(
          'Tệp Word (.docx) không đúng định dạng chuẩn.',
        ),
      );

      // Thu thập chú thích từ word/footnotes.xml và word/endnotes.xml nếu có
      final footnotes = <String, BookFootnote>{};
      for (final noteFileName in ['word/footnotes.xml', 'word/endnotes.xml']) {
        final noteFile = archive.files.where((f) => f.name == noteFileName).firstOrNull;
        if (noteFile == null) continue;
        try {
          final nXml = XmlDocument.parse(
            utf8.decode(noteFile.content as List<int>, allowMalformed: true),
          );
          final noteTag = noteFileName.contains('endnotes') ? 'endnote' : 'footnote';
          for (final noteEl in nXml.findAllElements(noteTag)) {
            final noteId = noteEl.getAttribute('w:id') ?? noteEl.getAttribute('id') ?? '';
            if (noteId.isEmpty || noteId == '-1' || noteId == '0') continue;
            final txt = noteEl
                .findAllElements('t')
                .map((e) => e.innerText)
                .join()
                .replaceAll(RegExp(r'\s+'), ' ')
                .trim();
            if (txt.isEmpty) continue;
            _registerFootnote(
              out: footnotes,
              id: 'fn$noteId',
              plainText: txt,
              italics: const [],
            );
          }
        } catch (_) {}
      }

      final xml = XmlDocument.parse(
        utf8.decode(docFile.content as List<int>, allowMalformed: true),
      );
      final blocks = <ContentBlock>[];
      var idx = 0;
      for (final p in xml.findAllElements('p')) {
        final segments = <InlineSegment>[];
        final textBuf = StringBuffer();
        for (final r in p.findElements('r')) {
          final rPr = r.findElements('rPr').firstOrNull;
          final isBold = rPr?.findElements('b').isNotEmpty ?? false;
          final isItalic = rPr?.findElements('i').isNotEmpty ?? false;
          final fnRef = r.findElements('footnoteReference').firstOrNull ??
              r.findElements('endnoteReference').firstOrNull;
          if (fnRef != null) {
            final refId = fnRef.getAttribute('w:id') ?? fnRef.getAttribute('id') ?? '';
            if (refId.isNotEmpty) {
              segments.add(InlineSegment(text: refId, footnoteId: 'fn$refId'));
              textBuf.write('[$refId]');
              continue;
            }
          }
          final t = r.findAllElements('t').map((e) => e.innerText).join();
          if (t.isNotEmpty) {
            segments.add(InlineSegment(text: t, bold: isBold, italic: isItalic));
            textBuf.write(t);
          }
        }
        final text = textBuf.toString().trim();
        if (text.isEmpty) continue;
        final pStyle = p
                .findAllElements('pStyle')
                .firstOrNull
                ?.getAttribute('w:val')
                ?.toLowerCase() ??
            '';
        final type = pStyle.contains('heading1')
            ? ContentBlockType.heading1
            : pStyle.contains('heading2')
                ? ContentBlockType.heading2
                : ContentBlockType.paragraph;
        blocks.add(
          ContentBlock(
            id: 'docx_${idx++}',
            type: type,
            text: text,
            indentFirstLine: type == ContentBlockType.paragraph,
            richSegments: segments.any((s) => s.footnoteId != null || s.bold || s.italic)
                ? segments
                : null,
          ),
        );
      }
      if (blocks.isEmpty) {
        throw const BookImportException('Tệp Word không có nội dung văn bản.');
      }
      return Book(
        id: bookId,
        title: fallbackTitle,
        author: 'Tài liệu Word',
        description: 'Nhập từ tệp .docx, sẵn sàng đọc và nghe ngoại tuyến.',
        category: 'Sách đã nhập',
        chapters: [
          BookChapter(id: 'docx_ch_0', title: fallbackTitle, blocks: blocks),
        ],
        toc: [TocEntry(id: 'docx_toc_0', title: fallbackTitle, chapterIndex: 0)],
        footnotes: footnotes,
        sourceFormat: 'DOCX',
        localFilePath: localPath,
        isSample: false,
        addedAtIso: DateTime.now().toIso8601String(),
      );
    } on BookImportException {
      rethrow;
    } catch (_) {
      throw const BookImportException(
        'Không thể mở tệp .docx. Vui lòng kiểm tra lại tệp nguồn.',
      );
    }
  }

  Book _parseMarkdownOrText({
    required String content,
    required String bookId,
    required String fallbackTitle,
    required String format,
    required bool isMarkdown,
    String? localPath,
  }) {
    final normalized = content.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) {
      throw const BookImportException('Tệp văn bản trống, không có nội dung.');
    }

    final chapters = <BookChapter>[];
    final toc = <TocEntry>[];
    final footnotes = <String, BookFootnote>{};
    var currentTitle = fallbackTitle;
    var currentBlocks = <ContentBlock>[];

    void flushChapter() {
      if (currentBlocks.isEmpty) return;
      toc.add(
        TocEntry(
          id: 'txt_toc_${chapters.length}',
          title: currentTitle,
          chapterIndex: chapters.length,
        ),
      );
      chapters.add(
        BookChapter(
          id: 'txt_ch_${chapters.length}',
          title: currentTitle,
          blocks: List.unmodifiable(currentBlocks),
        ),
      );
      currentBlocks = [];
    }

    final fnDefRe = RegExp(r'^\[\^?(\d{1,3})\]:\s*(.+)$', dotAll: true);
    final chunks = normalized.split(RegExp(r'\n\s*\n+'));
    var idx = 0;
    for (final raw in chunks) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final fnMatch = fnDefRe.firstMatch(trimmed);
      if (fnMatch != null) {
        final numStr = fnMatch.group(1)!;
        final fnText = fnMatch.group(2)!.replaceAll('\n', ' ').trim();
        _registerFootnote(
          out: footnotes,
          id: 'fn$numStr',
          plainText: fnText,
          italics: const [],
        );
        continue;
      }
      if (isMarkdown && trimmed.startsWith('# ')) {
        flushChapter();
        currentTitle = trimmed.substring(2).trim();
        currentBlocks.add(
          ContentBlock(
            id: 'md_${idx++}',
            type: ContentBlockType.heading1,
            text: currentTitle,
            centered: true,
            indentFirstLine: false,
          ),
        );
      } else if (isMarkdown && trimmed.startsWith('## ')) {
        currentBlocks.add(
          ContentBlock(
            id: 'md_${idx++}',
            type: ContentBlockType.heading2,
            text: trimmed.substring(3).trim(),
            indentFirstLine: false,
          ),
        );
      } else if (isMarkdown && trimmed.startsWith('> ')) {
        currentBlocks.add(
          ContentBlock(
            id: 'md_${idx++}',
            type: ContentBlockType.blockquote,
            text: trimmed.replaceAll(RegExp(r'^>\s?', multiLine: true), ''),
            indentFirstLine: false,
          ),
        );
      } else {
        currentBlocks.add(
          ContentBlock(
            id: 'txt_${idx++}',
            type: ContentBlockType.paragraph,
            text: trimmed.replaceAll('\n', ' '),
          ),
        );
      }
    }
    flushChapter();

    return Book(
      id: bookId,
      title: fallbackTitle,
      author: 'Tài liệu cá nhân',
      description: 'Tệp $format đã được lưu trữ cục bộ để đọc và nghe ngoại tuyến.',
      category: 'Sách đã nhập',
      chapters: chapters,
      toc: toc,
      footnotes: footnotes,
      sourceFormat: format,
      localFilePath: localPath,
      isSample: false,
      addedAtIso: DateTime.now().toIso8601String(),
    );
  }

  String _extensionOf(String fileName) {
    final dot = fileName.lastIndexOf('.');
    return dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  }

  String _stripExtension(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final name = dot < 0 ? fileName : fileName.substring(0, dot);
    return name.replaceAll('_', ' ').replaceAll('-', ' ').trim();
  }

  String? _firstElementText(XmlDocument doc, String localName) {
    for (final el in doc.descendants.whereType<XmlElement>()) {
      if (el.name.local.toLowerCase() == localName.toLowerCase()) {
        final t = el.innerText.trim();
        if (t.isNotEmpty) return t;
      }
    }
    return null;
  }

  String _resolvePath(String baseDir, String relative) {
    final cleanRel = Uri.decodeFull(relative).replaceAll('\\', '/');
    if (baseDir.isEmpty || cleanRel.startsWith('/')) {
      return cleanRel.replaceFirst(RegExp(r'^/'), '');
    }
    final parts = '$baseDir$cleanRel'.split('/');
    final normalized = <String>[];
    for (final part in parts) {
      if (part.isEmpty || part == '.') continue;
      if (part == '..' && normalized.isNotEmpty) {
        normalized.removeLast();
      } else {
        normalized.add(part);
      }
    }
    return normalized.join('/');
  }

  String _stripHtmlTags(String raw) =>
      raw.replaceAll(RegExp(r'<[^>]*>'), ' ').replaceAll(RegExp(r'\s+'), ' ');

  String _decodeHtmlEntities(String raw) => raw
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'");
}
