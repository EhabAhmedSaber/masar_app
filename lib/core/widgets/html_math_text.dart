import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// A robust, lightweight HTML and Math widget that renders:
/// - Basic HTML formatting: <p>, <br>, <strong>, <b>, <em>, <i>, <u>, <ul>, <ol>, <li>, <span>, <sup>, <sub>
/// - Fractions: <span class="math-fraction" dir="ltr"><span class="numerator">A</span><span class="denominator">B</span></span>
/// - Powers: <span class="math-power" dir="ltr"><span class="base">X</span><sup>Y</sup></span>
class HtmlMathText extends StatelessWidget {
  final String html;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const HtmlMathText({
    super.key,
    required this.html,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    if (html.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final defaultStyle = DefaultTextStyle.of(context).style;
    final effectiveStyle = defaultStyle.merge(style);

    final root = _HtmlParser.parse(html);
    final spans = _buildSpans(root.children, effectiveStyle);

    return Text.rich(
      TextSpan(children: spans),
      textAlign: textAlign ?? TextAlign.start,
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
    );
  }

  List<InlineSpan> _buildSpans(List<_HtmlNode> nodes, TextStyle parentStyle) {
    final spans = <InlineSpan>[];

    for (int i = 0; i < nodes.length; i++) {
      final node = nodes[i];
      if (node is _HtmlTextNode) {
        if (node.text.isNotEmpty) {
          spans.add(TextSpan(text: node.text, style: parentStyle));
        }
      } else if (node is _HtmlElementNode) {
        final tag = node.tag;
        final classes = node.className?.toLowerCase() ?? '';

        // 1. Math Fraction: <span class="math-fraction" dir="ltr">...</span>
        if (tag == 'span' && classes.contains('math-fraction')) {
          spans.add(_buildFractionSpan(node, parentStyle));
          continue;
        }

        // 2. Math Power: <span class="math-power" dir="ltr">...</span>
        if (tag == 'span' && classes.contains('math-power')) {
          spans.add(_buildPowerSpan(node, parentStyle));
          continue;
        }

        // 3. Regular tags
        switch (tag) {
          case 'strong':
          case 'b':
            spans.addAll(
              _buildSpans(
                node.children,
                parentStyle.copyWith(fontWeight: FontWeight.bold),
              ),
            );
            break;

          case 'em':
          case 'i':
            spans.addAll(
              _buildSpans(
                node.children,
                parentStyle.copyWith(fontStyle: FontStyle.italic),
              ),
            );
            break;

          case 'u':
            spans.addAll(
              _buildSpans(
                node.children,
                parentStyle.copyWith(decoration: TextDecoration.underline),
              ),
            );
            break;

          case 'sup':
            final supFontSize =
                ((parentStyle.fontSize ?? 14.0) * 0.72).clamp(9.0, 22.0);
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Transform.translate(
                    offset: const Offset(0, -6),
                    child: Text.rich(
                      TextSpan(
                        children: _buildSpans(
                          node.children,
                          parentStyle.copyWith(
                            fontSize: supFontSize,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            break;

          case 'sub':
            final subFontSize =
                ((parentStyle.fontSize ?? 14.0) * 0.72).clamp(9.0, 22.0);
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Transform.translate(
                    offset: const Offset(0, 4),
                    child: Text.rich(
                      TextSpan(
                        children: _buildSpans(
                          node.children,
                          parentStyle.copyWith(fontSize: subFontSize),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            break;

          case 'br':
            spans.add(const TextSpan(text: '\n'));
            break;

          case 'p':
            spans.addAll(_buildSpans(node.children, parentStyle));
            // Add a line break after paragraph if not the last element
            if (i < nodes.length - 1) {
              spans.add(const TextSpan(text: '\n'));
            }
            break;

          case 'ul':
            for (final child in node.children) {
              if (child is _HtmlElementNode && child.tag == 'li') {
                spans.add(const TextSpan(text: ' •  '));
                spans.addAll(_buildSpans(child.children, parentStyle));
                spans.add(const TextSpan(text: '\n'));
              }
            }
            break;

          case 'ol':
            int count = 1;
            for (final child in node.children) {
              if (child is _HtmlElementNode && child.tag == 'li') {
                spans.add(TextSpan(text: ' $count.  '));
                spans.addAll(_buildSpans(child.children, parentStyle));
                spans.add(const TextSpan(text: '\n'));
                count++;
              }
            }
            break;

          case 'li':
            spans.add(const TextSpan(text: ' •  '));
            spans.addAll(_buildSpans(node.children, parentStyle));
            spans.add(const TextSpan(text: '\n'));
            break;

          case 'span':
          default:
            spans.addAll(_buildSpans(node.children, parentStyle));
            break;
        }
      }
    }

    return spans;
  }

  InlineSpan _buildFractionSpan(_HtmlElementNode node, TextStyle parentStyle) {
    final numNode = node.findChildByClass('numerator') ??
        (node.children.isNotEmpty ? node.children[0] : null);
    final denNode = node.findChildByClass('denominator') ??
        (node.children.length > 1 ? node.children[1] : null);

    final numChildren = numNode is _HtmlElementNode
        ? numNode.children
        : (numNode != null ? [numNode] : <_HtmlNode>[]);
    final denChildren = denNode is _HtmlElementNode
        ? denNode.children
        : (denNode != null ? [denNode] : <_HtmlNode>[]);

    final baseFontSize = parentStyle.fontSize ?? 15.0;
    final fractionFontSize = (baseFontSize * 0.82).clamp(11.0, 24.0);
    final fractionStyle = parentStyle.copyWith(
      fontSize: fractionFontSize,
      height: 1.15,
    );
    final lineColor = parentStyle.color ?? AppColors.textPrimary;

    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4.0),
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text.rich(
                  TextSpan(children: _buildSpans(numChildren, fractionStyle)),
                  textAlign: TextAlign.center,
                ),
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 2.0),
                  height: 1.4,
                  constraints: const BoxConstraints(minWidth: 16),
                  color: lineColor,
                ),
                Text.rich(
                  TextSpan(children: _buildSpans(denChildren, fractionStyle)),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InlineSpan _buildPowerSpan(_HtmlElementNode node, TextStyle parentStyle) {
    final baseNode = node.findChildByClass('base') ??
        (node.children.isNotEmpty ? node.children[0] : null);
    final expNode = node.findChildByTag('sup') ??
        (node.children.length > 1 ? node.children[1] : null);

    final baseChildren = baseNode is _HtmlElementNode
        ? baseNode.children
        : (baseNode != null ? [baseNode] : <_HtmlNode>[]);
    final expChildren = expNode is _HtmlElementNode
        ? expNode.children
        : (expNode != null ? [expNode] : <_HtmlNode>[]);

    final baseFontSize = parentStyle.fontSize ?? 15.0;
    final expFontSize = (baseFontSize * 0.72).clamp(9.0, 20.0);
    final expStyle = parentStyle.copyWith(
      fontSize: expFontSize,
      fontWeight: FontWeight.bold,
    );

    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(children: _buildSpans(baseChildren, parentStyle)),
              ),
              Transform.translate(
                offset: const Offset(1, -6),
                child: Text.rich(
                  TextSpan(children: _buildSpans(expChildren, expStyle)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// Internal Lightweight HTML AST & Parser
// ==========================================

abstract class _HtmlNode {}

class _HtmlTextNode extends _HtmlNode {
  final String text;
  _HtmlTextNode(this.text);
}

class _HtmlElementNode extends _HtmlNode {
  final String tag;
  final Map<String, String> attributes;
  final List<_HtmlNode> children;

  _HtmlElementNode({
    required this.tag,
    this.attributes = const {},
    List<_HtmlNode>? children,
  }) : children = children ?? [];

  String? get className => attributes['class'];

  _HtmlElementNode? findChildByClass(String cls) {
    for (final child in children) {
      if (child is _HtmlElementNode &&
          (child.className?.contains(cls) ?? false)) {
        return child;
      }
    }
    return null;
  }

  _HtmlElementNode? findChildByTag(String t) {
    for (final child in children) {
      if (child is _HtmlElementNode && child.tag == t) {
        return child;
      }
    }
    return null;
  }
}

class _HtmlParser {
  static final RegExp _tagRegex =
      RegExp(r'<(?:\/([a-zA-Z0-9]+)|([a-zA-Z0-9]+)([^>]*)(\/)?)>');
  static final RegExp _attrRegex = RegExp(
      r'''([a-zA-Z0-9_-]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+)))?''');

  static _HtmlElementNode parse(String html) {
    final root = _HtmlElementNode(tag: 'root');
    final stack = <_HtmlElementNode>[root];

    int lastIndex = 0;
    for (final match in _tagRegex.allMatches(html)) {
      // 1. Text before this tag
      if (match.start > lastIndex) {
        final rawText = html.substring(lastIndex, match.start);
        final text = _unescapeHtml(rawText);
        if (text.isNotEmpty) {
          stack.last.children.add(_HtmlTextNode(text));
        }
      }
      lastIndex = match.end;

      final closingTag = match.group(1)?.toLowerCase();
      final openingTag = match.group(2)?.toLowerCase();
      final attrsRaw = match.group(3) ?? '';
      final isSelfClosing =
          (match.group(4) != null && match.group(4)!.isNotEmpty) ||
              openingTag == 'br' ||
              openingTag == 'hr' ||
              openingTag == 'img';

      if (closingTag != null) {
        // Pop stack until matching tag
        int matchIdx = -1;
        for (int i = stack.length - 1; i > 0; i--) {
          if (stack[i].tag == closingTag) {
            matchIdx = i;
            break;
          }
        }
        if (matchIdx > 0) {
          while (stack.length > matchIdx) {
            stack.removeLast();
          }
        }
      } else if (openingTag != null) {
        final attrs = <String, String>{};
        for (final attrMatch in _attrRegex.allMatches(attrsRaw)) {
          final key = attrMatch.group(1)!.toLowerCase();
          final val = attrMatch.group(2) ??
              attrMatch.group(3) ??
              attrMatch.group(4) ??
              '';
          attrs[key] = val;
        }

        final node = _HtmlElementNode(tag: openingTag, attributes: attrs);
        stack.last.children.add(node);

        if (!isSelfClosing) {
          stack.add(node);
        }
      }
    }

    // Trailing text
    if (lastIndex < html.length) {
      final rawText = html.substring(lastIndex);
      final text = _unescapeHtml(rawText);
      if (text.isNotEmpty) {
        stack.last.children.add(_HtmlTextNode(text));
      }
    }

    return root;
  }

  static String _unescapeHtml(String text) {
    return text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&times;', '×')
        .replaceAll('&divide;', '÷')
        .replaceAll('&plusmn;', '±')
        .replaceAll('&le;', '≤')
        .replaceAll('&ge;', '≥')
        .replaceAll('&ne;', '≠')
        .replaceAll('&infin;', '∞')
        .replaceAll('&pi;', 'π')
        .replaceAll('&deg;', '°');
  }
}

