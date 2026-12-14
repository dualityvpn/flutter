import 'package:equatable/equatable.dart';

class WebViewParams extends Equatable {
  final String url;
  final String? title;

  const WebViewParams({
    required this.url,
    this.title,
  });

  @override
  List<Object?> get props => [url, title];
}
