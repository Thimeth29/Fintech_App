import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_theme.dart';

class XaiMarkdownResponse extends StatelessWidget {
  const XaiMarkdownResponse({super.key, required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    final body = AppFonts.text(
      fontSize: 14,
      color: AppColors.onGlass,
      height: 1.45,
    );
    final heading = body.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w700,
      height: 1.25,
    );

    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        a: body.copyWith(
          color: AppColors.accentCyan,
          decoration: TextDecoration.underline,
        ),
        p: body,
        h1: heading.copyWith(fontSize: 20),
        h2: heading.copyWith(fontSize: 18),
        h3: heading.copyWith(fontSize: 16),
        h4: heading.copyWith(fontSize: 14),
        h5: heading.copyWith(fontSize: 14),
        h6: heading.copyWith(fontSize: 14),
        strong: body.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w700,
        ),
        em: body.copyWith(fontStyle: FontStyle.italic),
        listBullet: body.copyWith(color: AppColors.accentCyan),
        code: body.copyWith(
          fontFamily: 'monospace',
          fontSize: 12,
          color: AppColors.accentCyan,
        ),
        blockquote: body.copyWith(color: AppColors.onGlassMuted),
        pPadding: EdgeInsets.zero,
        h1Padding: EdgeInsets.zero,
        h2Padding: EdgeInsets.zero,
        h3Padding: EdgeInsets.zero,
        h4Padding: EdgeInsets.zero,
        h5Padding: EdgeInsets.zero,
        h6Padding: EdgeInsets.zero,
        blockSpacing: 8,
        listIndent: 18,
        blockquotePadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        blockquoteDecoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: AppColors.accentCyan.withValues(alpha: 0.65),
              width: 2,
            ),
          ),
        ),
        codeblockPadding: const EdgeInsets.all(10),
        codeblockDecoration: BoxDecoration(
          color: AppColors.glassFillStrong,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
