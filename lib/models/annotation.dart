import 'package:material_ui/material_ui.dart';

/// 5 màu tô sáng chuẩn Apple Books (Vàng, Xanh lá, Xanh dương, Hồng, Tím).
enum HighlightColor {
  yellow,
  green,
  blue,
  pink,
  purple,
}

extension HighlightColorX on HighlightColor {
  String get label {
    switch (this) {
      case HighlightColor.yellow:
        return 'Vàng ấm';
      case HighlightColor.green:
        return 'Xanh lá';
      case HighlightColor.blue:
        return 'Xanh biển';
      case HighlightColor.pink:
        return 'Hồng đào';
      case HighlightColor.purple:
        return 'Tím dịu';
    }
  }

  Color swatchColor(bool isDark) {
    switch (this) {
      case HighlightColor.yellow:
        return isDark ? const Color(0x66FFD166) : const Color(0x70FFE066);
      case HighlightColor.green:
        return isDark ? const Color(0x5E6EE7B7) : const Color(0x66A7F3D0);
      case HighlightColor.blue:
        return isDark ? const Color(0x5E7DD3FC) : const Color(0x66BAE6FD);
      case HighlightColor.pink:
        return isDark ? const Color(0x5EF9A8D4) : const Color(0x66FBCFE8);
      case HighlightColor.purple:
        return isDark ? const Color(0x5EC4B5FD) : const Color(0x66DDD6FE);
    }
  }

  Color solidDotColor() {
    switch (this) {
      case HighlightColor.yellow:
        return const Color(0xFFF4C430);
      case HighlightColor.green:
        return const Color(0xFF34B37E);
      case HighlightColor.blue:
        return const Color(0xFF3B9AE1);
      case HighlightColor.pink:
        return const Color(0xFFE86A92);
      case HighlightColor.purple:
        return const Color(0xFF9B72CF);
    }
  }
}

class TextHighlight {
  const TextHighlight({
    required this.id,
    required this.bookId,
    required this.chapterIndex,
    required this.blockIndex,
    required this.selectedText,
    required this.color,
    this.note,
    required this.createdAtIso,
  });

  final String id;
  final String bookId;
  final int chapterIndex;
  final int blockIndex;
  final String selectedText;
  final HighlightColor color;
  final String? note;
  final String createdAtIso;

  TextHighlight copyWith({
    HighlightColor? color,
    String? note,
  }) =>
      TextHighlight(
        id: id,
        bookId: bookId,
        chapterIndex: chapterIndex,
        blockIndex: blockIndex,
        selectedText: selectedText,
        color: color ?? this.color,
        note: note ?? this.note,
        createdAtIso: createdAtIso,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'chapterIndex': chapterIndex,
        'blockIndex': blockIndex,
        'selectedText': selectedText,
        'color': color.name,
        'note': note,
        'createdAtIso': createdAtIso,
      };

  factory TextHighlight.fromJson(Map<String, dynamic> json) => TextHighlight(
        id: json['id'] as String? ?? '',
        bookId: json['bookId'] as String? ?? '',
        chapterIndex: json['chapterIndex'] as int? ?? 0,
        blockIndex: json['blockIndex'] as int? ?? 0,
        selectedText: json['selectedText'] as String? ?? '',
        color: HighlightColor.values.firstWhere(
          (e) => e.name == json['color'],
          orElse: () => HighlightColor.yellow,
        ),
        note: json['note'] as String?,
        createdAtIso: json['createdAtIso'] as String? ?? '',
      );
}

class BookBookmark {
  const BookBookmark({
    required this.id,
    required this.bookId,
    required this.chapterIndex,
    required this.blockIndex,
    required this.chapterTitle,
    required this.excerpt,
    required this.createdAtIso,
  });

  final String id;
  final String bookId;
  final int chapterIndex;
  final int blockIndex;
  final String chapterTitle;
  final String excerpt;
  final String createdAtIso;

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'chapterIndex': chapterIndex,
        'blockIndex': blockIndex,
        'chapterTitle': chapterTitle,
        'excerpt': excerpt,
        'createdAtIso': createdAtIso,
      };

  factory BookBookmark.fromJson(Map<String, dynamic> json) => BookBookmark(
        id: json['id'] as String? ?? '',
        bookId: json['bookId'] as String? ?? '',
        chapterIndex: json['chapterIndex'] as int? ?? 0,
        blockIndex: json['blockIndex'] as int? ?? 0,
        chapterTitle: json['chapterTitle'] as String? ?? '',
        excerpt: json['excerpt'] as String? ?? '',
        createdAtIso: json['createdAtIso'] as String? ?? '',
      );
}
