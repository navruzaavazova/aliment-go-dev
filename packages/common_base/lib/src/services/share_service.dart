import 'dart:ui';

import 'package:share_plus/share_plus.dart';

/// Системный share-sheet.
abstract interface class ShareService {
  Future<void> share(String text, {String? subject});

  /// [sharePositionOrigin] обязателен для iPad (якорь поповера).
  Future<void> shareFiles(
    List<String> paths, {
    String? subject,
    String? text,
    Rect? sharePositionOrigin,
  });
}

class SharePlusServiceImpl implements ShareService {
  const SharePlusServiceImpl();

  @override
  Future<void> share(String text, {String? subject}) =>
      SharePlus.instance.share(ShareParams(text: text, subject: subject));

  @override
  Future<void> shareFiles(
    List<String> paths, {
    String? subject,
    String? text,
    Rect? sharePositionOrigin,
  }) => SharePlus.instance.share(
    ShareParams(
      files: paths.map(XFile.new).toList(),
      subject: subject,
      text: text,
      sharePositionOrigin: sharePositionOrigin,
    ),
  );
}
