import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Controller for the mention rich text editor
class MentionRichTextController extends TextEditingController {
  final Map<String, String> _mentions = {};

  Map<String, String> get mentions => Map.unmodifiable(_mentions);

  void addMention(String userId, String userName) {
    final mentionText = '@$userName';
    _mentions[userId] = userName;

    final text = this.text;
    final selection = this.selection;

    // Insert mention at current cursor position
    final newText = text.replaceRange(
      selection.start,
      selection.end,
      mentionText,
    );

    this.text = newText;

    // Move cursor after the mention
    final newPosition = selection.start + mentionText.length;
    this.selection = selection.copyWith(
      baseOffset: newPosition,
      extentOffset: newPosition,
    );
  }

  void clearMentions() {
    _mentions.clear();
    clear();
  }

  @override
  void dispose() {
    _mentions.clear();
    super.dispose();
  }
}

/// Widget for rich text editing with mention support
class MentionRichTextEditor extends StatefulWidget {
  final MentionRichTextController controller;
  final FocusNode? focusNode;
  final InputDecoration? decoration;
  final int? maxLines;
  final int? minLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;
  final List<TextInputFormatter>? inputFormatters;
  final TextCapitalization textCapitalization;
  final String? hintText;
  final TextStyle? style;
  final TextStyle? hintStyle;
  final EdgeInsets? padding;
  final bool showMentionButton;
  final VoidCallback? onMentionButtonPressed;

  const MentionRichTextEditor({
    super.key,
    required this.controller,
    this.focusNode,
    this.decoration,
    this.maxLines = 5,
    this.minLines = 1,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.inputFormatters,
    this.textCapitalization = TextCapitalization.sentences,
    this.hintText,
    this.style,
    this.hintStyle,
    this.padding,
    this.showMentionButton = true,
    this.onMentionButtonPressed,
  });

  @override
  State<MentionRichTextEditor> createState() => _MentionRichTextEditorState();
}

class _MentionRichTextEditorState extends State<MentionRichTextEditor> {
  late FocusNode _focusNode;
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  bool _showMentionSuggestions = false;

  @override
  void initState() {
    super.initState();
    _focusNode = widget.focusNode ?? FocusNode();
    _focusNode.addListener(_handleFocusChange);
    widget.controller.addListener(_handleTextChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    widget.controller.removeListener(_handleTextChange);
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    _removeOverlay();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!_focusNode.hasFocus) {
      _removeOverlay();
    }
  }

  void _handleTextChange() {
    widget.onChanged?.call(widget.controller.text);
    _checkForMentionTrigger();
  }

  void _checkForMentionTrigger() {
    final text = widget.controller.text;
    final selection = widget.controller.selection;

    if (selection.baseOffset == -1) return;

    // Check if @ symbol was just typed
    final textBeforeCursor = text.substring(0, selection.baseOffset);
    final lastAtSymbol = textBeforeCursor.lastIndexOf('@');

    if (lastAtSymbol != -1) {
      // Check if there's a space between @ and cursor or it's at the beginning
      final textAfterAt = textBeforeCursor.substring(lastAtSymbol + 1);
      if (textAfterAt.isEmpty || !textAfterAt.contains(' ')) {
        _showMentionOverlay(lastAtSymbol);
        return;
      }
    }

    _removeOverlay();
  }

  void _showMentionOverlay(int atSymbolPosition) {
    if (_overlayEntry != null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: 280,
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 8),
          child: _buildMentionOverlay(context),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    setState(() {
      _showMentionSuggestions = true;
    });
  }

  Widget _buildMentionOverlay(BuildContext context) {
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(
                    Icons.people,
                    size: 16,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.6),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Mention someone',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              color: Theme.of(context).dividerColor.withOpacity(0.1),
            ),
            SizedBox(height: 120, child: _buildMentionSuggestions()),
          ],
        ),
      ),
    );
  }

  Widget _buildMentionSuggestions() {
    // This would be connected to your MentionSuggestionCubit in a real implementation
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.engineering,
              size: 32,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
            ),
            const SizedBox(height: 8),
            Text(
              'Mention suggestions',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Connect to MentionSuggestionCubit',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _removeOverlay() {
    if (_overlayEntry != null) {
      _overlayEntry!.remove();
      _overlayEntry = null;
    }
    setState(() {
      _showMentionSuggestions = false;
    });
  }

  void _handleMentionSelected(String userId, String userName) {
    widget.controller.addMention(userId, userName);
    _removeOverlay();
  }

  void _handleSubmitted(String value) {
    widget.onSubmitted?.call();
    _removeOverlay();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return CompositedTransformTarget(
      link: _layerLink,
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: _focusNode.hasFocus
                ? colorScheme.primary
                : colorScheme.outline.withOpacity(0.3),
            width: _focusNode.hasFocus ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Text field
            Padding(
              padding: widget.padding ?? const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focusNode,
                      maxLines: widget.maxLines,
                      minLines: widget.minLines,
                      enabled: widget.enabled,
                      onSubmitted: _handleSubmitted,
                      inputFormatters: widget.inputFormatters,
                      textCapitalization: widget.textCapitalization,
                      style: widget.style ?? theme.textTheme.bodyMedium,
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: widget.hintText ?? 'Write a message...',
                        hintStyle:
                            widget.hintStyle ??
                            theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurface.withOpacity(0.5),
                            ),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),

                  if (widget.showMentionButton) ...[
                    const SizedBox(width: 8),
                    _buildMentionButton(),
                  ],
                ],
              ),
            ),

            // Mention chips
            if (widget.controller.mentions.isNotEmpty) _buildMentionChips(),
          ],
        ),
      ),
    );
  }

  Widget _buildMentionButton() {
    return IconButton(
      onPressed: () {
        widget.onMentionButtonPressed?.call();
        // Show mention suggestions
        _showMentionOverlay(widget.controller.text.length);
      },
      icon: Icon(
        Icons.alternate_email,
        color: Theme.of(context).colorScheme.primary,
      ),
      tooltip: 'Mention someone',
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
    );
  }

  Widget _buildMentionChips() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: widget.controller.mentions.entries.map((entry) {
          return Chip(
            label: Text('@${entry.value}'),
            onDeleted: () {
              // Remove mention from controller
              // This would need more complex logic to remove from text
              setState(() {
                widget.controller.mentions.remove(entry.key);
              });
            },
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
            backgroundColor: Theme.of(
              context,
            ).colorScheme.primary.withOpacity(0.1),
            labelStyle: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontSize: 12,
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Preview widget for showing formatted text with mentions
class MentionTextPreview extends StatelessWidget {
  final String text;
  final Map<String, String> mentions;
  final TextStyle? style;
  final TextStyle? mentionStyle;
  final int? maxLines;
  final TextOverflow? overflow;

  const MentionTextPreview({
    super.key,
    required this.text,
    required this.mentions,
    this.style,
    this.mentionStyle,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultStyle = style ?? theme.textTheme.bodyMedium;
    final defaultMentionStyle =
        mentionStyle ??
        defaultStyle?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        );

    // Simple implementation - in production you'd want to parse the text
    // and highlight mentions properly
    return RichText(
      text: TextSpan(
        style: defaultStyle,
        children: _parseTextSpans(defaultMentionStyle!),
      ),
      maxLines: maxLines,
      overflow: overflow ?? TextOverflow.clip,
    );
  }

  List<TextSpan> _parseTextSpans(TextStyle mentionStyle) {
    final spans = <TextSpan>[];
    var currentText = text;
    var currentIndex = 0;

    // Find all mentions in the text
    final mentionPattern = RegExp(r'@(\w+)');
    final matches = mentionPattern.allMatches(text);

    for (final match in matches) {
      // Add text before mention
      if (match.start > currentIndex) {
        spans.add(TextSpan(text: text.substring(currentIndex, match.start)));
      }

      // Add mention
      final mentionText = match.group(0)!;
      final userName = mentionText.substring(1); // Remove @

      // Check if this is a valid mention
      final isMention = mentions.values.any((name) => name == userName);

      spans.add(
        TextSpan(text: mentionText, style: isMention ? mentionStyle : null),
      );

      currentIndex = match.end;
    }

    // Add remaining text
    if (currentIndex < text.length) {
      spans.add(TextSpan(text: text.substring(currentIndex)));
    }

    return spans;
  }
}
