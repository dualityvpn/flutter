import 'package:duality/core/ui/app_colors.dart';
import 'package:flutter/material.dart';

/// A sentence that names a document, the document's name styled as a link.
///
/// The sentence is one string ("I agree with {link}, …"), so each language puts
/// the name where its grammar needs it.
class LinkedSentence extends StatelessWidget {
  final String sentence;
  final String link;
  final TextStyle? style;

  const LinkedSentence({
    super.key,
    required this.sentence,
    required this.link,
    this.style,
  });

  static const TextStyle _linkStyle = TextStyle(
    decoration: TextDecoration.underline,
    color: AppColors.white,
    decorationColor: AppColors.white,
  );

  @override
  Widget build(BuildContext context) {
    final int start = sentence.indexOf(link);
    if (start < 0) {
      return Text(sentence, style: style);
    }
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: sentence.substring(0, start)),
          TextSpan(text: link, style: _linkStyle),
          TextSpan(text: sentence.substring(start + link.length)),
        ],
      ),
      style: style,
    );
  }
}
