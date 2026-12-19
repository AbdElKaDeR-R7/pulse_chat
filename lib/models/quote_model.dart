class QuoteItem {
  final int id;
  final String quote;
  final String author;

  const QuoteItem({
    required this.id,
    required this.quote,
    required this.author,
  });

  factory QuoteItem.fromJson(Map<String, dynamic> json) {
    return QuoteItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      quote: (json['quote'] as String?)?.trim() ?? '',
      author: (json['author'] as String?)?.trim() ?? 'Unknown',
    );
  }

  String toChatText() => '"$quote" — $author';
}
