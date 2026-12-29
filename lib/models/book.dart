import 'dart:convert';
import 'dart:typed_data';

enum ContentBlockType {
  heading1,
  heading2,
  heading3,
  paragraph,
  blockquote,
  scriptureBox,
  poetry,
  bibliography,
  image,
  divider,
}

class ContentBlock {
  const ContentBlock({
    required this.id,
    required this.type,
    required this.text,
    this.reference,
    this.centered = false,
    this.indentFirstLine = true,
    this.imageAssetPath,
    this.imageBytesBase64,
    this.richSegments,
  });

  final String id;
  final ContentBlockType type;
  final String text;
  final String? reference;
  final bool centered;
  final bool indentFirstLine;
  final String? imageAssetPath;
  final String? imageBytesBase64;
  final List<InlineSegment>? richSegments;

  static final Expando<Uint8List> _decodedImageCache = Expando<Uint8List>();

  Uint8List? get decodedImageBytes {
    final raw = imageBytesBase64;
    if (raw == null || raw.isEmpty) return null;
    final cached = _decodedImageCache[this];
    if (cached != null) return cached;
    final decoded = base64Decode(raw);
    _decodedImageCache[this] = decoded;
    return decoded;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'text': text,
        'reference': reference,
        'centered': centered,
        'indentFirstLine': indentFirstLine,
        'imageAssetPath': imageAssetPath,
        'imageBytesBase64': imageBytesBase64,
        'richSegments': richSegments?.map((e) => e.toJson()).toList(),
      };

  factory ContentBlock.fromJson(Map<String, dynamic> json) => ContentBlock(
        id: json['id'] as String? ?? '',
        type: ContentBlockType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => ContentBlockType.paragraph,
        ),
        text: json['text'] as String? ?? '',
        reference: json['reference'] as String?,
        centered: json['centered'] as bool? ?? false,
        indentFirstLine: json['indentFirstLine'] as bool? ?? true,
        imageAssetPath: json['imageAssetPath'] as String?,
        imageBytesBase64: json['imageBytesBase64'] as String?,
        richSegments: (json['richSegments'] as List<dynamic>?)
            ?.map((e) => InlineSegment.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class InlineSegment {
  const InlineSegment({
    required this.text,
    this.bold = false,
    this.italic = false,
    this.footnoteId,
    this.linkUrl,
  });

  final String text;
  final bool bold;
  final bool italic;
  final String? footnoteId;
  final String? linkUrl;

  Map<String, dynamic> toJson() => {
        'text': text,
        'bold': bold,
        'italic': italic,
        'footnoteId': footnoteId,
        'linkUrl': linkUrl,
      };

  factory InlineSegment.fromJson(Map<String, dynamic> json) => InlineSegment(
        text: json['text'] as String? ?? '',
        bold: json['bold'] as bool? ?? false,
        italic: json['italic'] as bool? ?? false,
        footnoteId: json['footnoteId'] as String?,
        linkUrl: json['linkUrl'] as String?,
      );
}

class BookFootnote {
  const BookFootnote({
    required this.id,
    required this.numberLabel,
    required this.plainText,
    this.italicParts = const [],
  });

  final String id;
  final String numberLabel;
  final String plainText;
  final List<String> italicParts;

  Map<String, dynamic> toJson() => {
        'id': id,
        'numberLabel': numberLabel,
        'plainText': plainText,
        'italicParts': italicParts,
      };

  factory BookFootnote.fromJson(Map<String, dynamic> json) => BookFootnote(
        id: json['id'] as String? ?? '',
        numberLabel: json['numberLabel'] as String? ?? '',
        plainText: json['plainText'] as String? ?? '',
        italicParts: (json['italicParts'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
}

class TocEntry {
  const TocEntry({
    required this.id,
    required this.title,
    required this.chapterIndex,
    this.blockIndex = 0,
    this.level = 0,
    this.children = const [],
  });

  final String id;
  final String title;
  final int chapterIndex;
  final int blockIndex;
  final int level;
  final List<TocEntry> children;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'chapterIndex': chapterIndex,
        'blockIndex': blockIndex,
        'level': level,
        'children': children.map((e) => e.toJson()).toList(),
      };

  factory TocEntry.fromJson(Map<String, dynamic> json) => TocEntry(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        chapterIndex: json['chapterIndex'] as int? ?? 0,
        blockIndex: json['blockIndex'] as int? ?? 0,
        level: json['level'] as int? ?? 0,
        children: (json['children'] as List<dynamic>?)
                ?.map((e) => TocEntry.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );
}

class BookChapter {
  const BookChapter({
    required this.id,
    required this.title,
    this.partTitle,
    required this.blocks,
  });

  final String id;
  final String title;
  final String? partTitle;
  final List<ContentBlock> blocks;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'partTitle': partTitle,
        'blocks': blocks.map((e) => e.toJson()).toList(),
      };

  factory BookChapter.fromJson(Map<String, dynamic> json) => BookChapter(
        id: json['id'] as String? ?? '',
        title: json['title'] as String? ?? '',
        partTitle: json['partTitle'] as String?,
        blocks: (json['blocks'] as List<dynamic>?)
                ?.map((e) => ContentBlock.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );
}

class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.description,
    required this.category,
    required this.chapters,
    required this.toc,
    this.footnotes = const {},
    this.coverAssetPath,
    this.coverBytesBase64,
    this.sourceFormat = 'EPUB',
    this.localFilePath,
    this.isSample = false,
    this.addedAtIso,
  });

  final String id;
  final String title;
  final String author;
  final String description;
  final String category;
  final List<BookChapter> chapters;
  final List<TocEntry> toc;
  final Map<String, BookFootnote> footnotes;
  final String? coverAssetPath;
  final String? coverBytesBase64;
  final String sourceFormat;
  final String? localFilePath;
  final bool isSample;
  final String? addedAtIso;

  static final Expando<Uint8List> _decodedCoverCache = Expando<Uint8List>();

  Uint8List? get decodedCoverBytes {
    final raw = coverBytesBase64;
    if (raw == null || raw.isEmpty) return null;
    final cached = _decodedCoverCache[this];
    if (cached != null) return cached;
    final decoded = base64Decode(raw);
    _decodedCoverCache[this] = decoded;
    return decoded;
  }

  Book copyWith({
    String? localFilePath,
    String? coverBytesBase64,
  }) =>
      Book(
        id: id,
        title: title,
        author: author,
        description: description,
        category: category,
        chapters: chapters,
        toc: toc,
        footnotes: footnotes,
        coverAssetPath: coverAssetPath,
        coverBytesBase64: coverBytesBase64 ?? this.coverBytesBase64,
        sourceFormat: sourceFormat,
        localFilePath: localFilePath ?? this.localFilePath,
        isSample: isSample,
        addedAtIso: addedAtIso,
      );

  int get totalBlocks =>
      chapters.fold<int>(0, (sum, chapter) => sum + chapter.blocks.length);

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'author': author,
        'description': description,
        'category': category,
        'chapters': chapters.map((e) => e.toJson()).toList(),
        'toc': toc.map((e) => e.toJson()).toList(),
        'footnotes': footnotes.map((k, v) => MapEntry(k, v.toJson())),
        'coverAssetPath': coverAssetPath,
        'coverBytesBase64': coverBytesBase64,
        'sourceFormat': sourceFormat,
        'localFilePath': localFilePath,
        'isSample': isSample,
        'addedAtIso': addedAtIso,
      };

  factory Book.fromJson(Map<String, dynamic> json) {
    final rawFootnotes = json['footnotes'] as Map<String, dynamic>? ?? const {};
    return Book(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      author: json['author'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'Tài liệu',
      chapters: (json['chapters'] as List<dynamic>?)
              ?.map((e) => BookChapter.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      toc: (json['toc'] as List<dynamic>?)
              ?.map((e) => TocEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      footnotes: rawFootnotes.map(
        (k, v) => MapEntry(
          k,
          BookFootnote.fromJson(v as Map<String, dynamic>),
        ),
      ),
      coverAssetPath: json['coverAssetPath'] as String?,
      coverBytesBase64: json['coverBytesBase64'] as String?,
      sourceFormat: json['sourceFormat'] as String? ?? 'EPUB',
      localFilePath: json['localFilePath'] as String?,
      isSample: json['isSample'] as bool? ?? false,
      addedAtIso: json['addedAtIso'] as String?,
    );
  }
}

class ReadingProgress {
  const ReadingProgress({
    required this.bookId,
    required this.chapterIndex,
    required this.blockIndex,
    this.sentenceIndex = 0,
    this.scrollFraction = 0.0,
    this.overallProgress = 0.0,
    required this.updatedAtIso,
  });

  final String bookId;
  final int chapterIndex;
  final int blockIndex;
  final int sentenceIndex;
  final double scrollFraction;
  final double overallProgress;
  final String updatedAtIso;

  ReadingProgress copyWith({
    int? chapterIndex,
    int? blockIndex,
    int? sentenceIndex,
    double? scrollFraction,
    double? overallProgress,
    String? updatedAtIso,
  }) {
    return ReadingProgress(
      bookId: bookId,
      chapterIndex: chapterIndex ?? this.chapterIndex,
      blockIndex: blockIndex ?? this.blockIndex,
      sentenceIndex: sentenceIndex ?? this.sentenceIndex,
      scrollFraction: scrollFraction ?? this.scrollFraction,
      overallProgress: overallProgress ?? this.overallProgress,
      updatedAtIso: updatedAtIso ?? this.updatedAtIso,
    );
  }

  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'chapterIndex': chapterIndex,
        'blockIndex': blockIndex,
        'sentenceIndex': sentenceIndex,
        'scrollFraction': scrollFraction,
        'overallProgress': overallProgress,
        'updatedAtIso': updatedAtIso,
      };

  factory ReadingProgress.fromJson(Map<String, dynamic> json) =>
      ReadingProgress(
        bookId: json['bookId'] as String? ?? '',
        chapterIndex: json['chapterIndex'] as int? ?? 0,
        blockIndex: json['blockIndex'] as int? ?? 0,
        sentenceIndex: json['sentenceIndex'] as int? ?? 0,
        scrollFraction: (json['scrollFraction'] as num?)?.toDouble() ?? 0.0,
        overallProgress: (json['overallProgress'] as num?)?.toDouble() ?? 0.0,
        updatedAtIso: json['updatedAtIso'] as String? ?? '',
      );
}
