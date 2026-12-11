import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/hex_utils.dart';

/// Zone coloree du Hex Viewer (ex. champ decode "UUID").
class HexRegion {
  const HexRegion({
    required this.start,
    required this.length,
    required this.color,
    required this.label,
  });

  final int start;
  final int length;
  final Color color;
  final String label;

  bool contains(int offset) => offset >= start && offset < start + length;
}

/// Affichage hexadecimal façon HxD (module Hex Viewer, section 5) :
/// offsets / hex / ASCII, zones colorees, octets modifies surlignes,
/// survol avec infobulle et selection d'un octet (detail en pied).
class HexViewerWidget extends StatefulWidget {
  const HexViewerWidget({
    super.key,
    required this.bytes,
    this.highlightedOffsets = const {},
    this.regions = const [],
    this.compareBytes,
    this.onByteSelected,
  });

  final List<int> bytes;

  /// Offsets a surligner (ex. octets differents lors d'une comparaison).
  final Set<int> highlightedOffsets;

  /// Zones connues a colorer, avec legende.
  final List<HexRegion> regions;

  /// Octets de reference (dump A) : affiches dans le detail de selection.
  final List<int>? compareBytes;

  final ValueChanged<int>? onByteSelected;

  @override
  State<HexViewerWidget> createState() => _HexViewerWidgetState();
}

class _HexViewerWidgetState extends State<HexViewerWidget> {
  int? _selectedOffset;

  static const double _offsetWidth = 56;
  static const double _cellWidth = 26;
  static const double _asciiWidth = 10;
  static const double _gap = 16;

  HexRegion? _regionAt(int offset) {
    for (final r in widget.regions) {
      if (r.contains(offset)) return r;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const bytesPerRow = AppConstants.hexViewerBytesPerRow;
    final rowCount = (widget.bytes.length / bytesPerRow).ceil();
    final mono = AppTheme.mono(theme.textTheme.bodyMedium);
    const contentWidth =
        _offsetWidth + bytesPerRow * _cellWidth + _gap + bytesPerRow * _asciiWidth + 24;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width =
                    constraints.maxWidth > contentWidth ? constraints.maxWidth : contentWidth;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          color: theme.colorScheme.surfaceContainerLow,
                          child: _buildHeaderRow(theme, mono, bytesPerRow),
                        ),
                        const Divider(height: 1),
                        Expanded(
                          child: ListView.builder(
                            itemCount: rowCount,
                            itemExtent: 26,
                            itemBuilder: (context, rowIndex) =>
                                _buildRow(theme, mono, rowIndex, bytesPerRow),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          _buildFooter(theme, mono),
        ],
      ),
    );
  }

  Widget _buildHeaderRow(ThemeData theme, TextStyle mono, int bytesPerRow) {
    final header = mono.copyWith(
      fontWeight: FontWeight.bold,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(width: _offsetWidth, child: Text('Offset', style: header)),
          for (var i = 0; i < bytesPerRow; i++)
            SizedBox(
              width: _cellWidth,
              child: Text(HexUtils.byteToHex(i), style: header, textAlign: TextAlign.center),
            ),
          const SizedBox(width: _gap),
          Text('ASCII', style: header),
        ],
      ),
    );
  }

  Widget _buildRow(ThemeData theme, TextStyle mono, int rowIndex, int bytesPerRow) {
    final start = rowIndex * bytesPerRow;
    final end =
        (start + bytesPerRow > widget.bytes.length) ? widget.bytes.length : start + bytesPerRow;
    final muted = mono.copyWith(color: theme.colorScheme.onSurfaceVariant);

    Color? background(int offset) {
      if (_selectedOffset == offset) return theme.colorScheme.primary.withValues(alpha: 0.35);
      if (widget.highlightedOffsets.contains(offset)) return theme.colorScheme.errorContainer;
      final region = _regionAt(offset);
      return region?.color.withValues(alpha: 0.22);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          SizedBox(
            width: _offsetWidth,
            child: Text(HexUtils.offsetToHex(start), style: muted),
          ),
          for (var offset = start; offset < end; offset++)
            _ByteCell(
              width: _cellWidth,
              text: HexUtils.byteToHex(widget.bytes[offset]),
              style: widget.bytes[offset] == 0 ? muted : mono,
              background: background(offset),
              tooltip: _tooltipFor(offset),
              onTap: () => _select(offset),
            ),
          const SizedBox(width: _gap),
          for (var offset = start; offset < end; offset++)
            _ByteCell(
              width: _asciiWidth,
              text: HexUtils.byteToAscii(widget.bytes[offset]),
              style: mono,
              background: background(offset),
              onTap: () => _select(offset),
              radius: 2,
            ),
        ],
      ),
    );
  }

  String _tooltipFor(int offset) {
    final value = widget.bytes[offset];
    final region = _regionAt(offset);
    final buffer = StringBuffer('0x${HexUtils.offsetToHex(offset)} : '
        '0x${HexUtils.byteToHex(value)} ($value)');
    if (region != null) buffer.write('\n${region.label}');
    return buffer.toString();
  }

  void _select(int offset) {
    setState(() => _selectedOffset = _selectedOffset == offset ? null : offset);
    if (_selectedOffset != null) widget.onByteSelected?.call(offset);
  }

  Widget _buildFooter(ThemeData theme, TextStyle mono) {
    final small = theme.textTheme.bodySmall;
    final selected = _selectedOffset;
    final children = <Widget>[];

    if (selected != null && selected < widget.bytes.length) {
      final value = widget.bytes[selected];
      final region = _regionAt(selected);
      final ref = widget.compareBytes;
      final before = (ref != null && selected < ref.length) ? ref[selected] : null;
      children.add(Text(
        'Offset 0x${HexUtils.offsetToHex(selected)} · '
        '${before != null && before != value ? '0x${HexUtils.byteToHex(before)} → ' : ''}'
        '0x${HexUtils.byteToHex(value)} · déc. $value · '
        '« ${HexUtils.byteToAscii(value)} »'
        '${region != null ? ' · ${region.label}' : ''}',
        style: AppTheme.mono(small),
      ));
    } else {
      children.add(Text('Cliquez sur un octet pour voir son détail.',
          style: small?.copyWith(color: theme.colorScheme.onSurfaceVariant)));
    }

    final legend = <Widget>[
      for (final r in _uniqueRegions()) _LegendDot(color: r.color, label: r.label),
      if (widget.highlightedOffsets.isNotEmpty)
        _LegendDot(color: theme.colorScheme.error, label: 'Modifié'),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [...children, ...legend],
      ),
    );
  }

  Iterable<HexRegion> _uniqueRegions() {
    final seen = <String>{};
    return widget.regions.where((r) => seen.add(r.label));
  }
}

class _ByteCell extends StatelessWidget {
  const _ByteCell({
    required this.width,
    required this.text,
    required this.style,
    required this.background,
    required this.onTap,
    this.tooltip,
    this.radius = 4,
  });

  final double width;
  final String text;
  final TextStyle style;
  final Color? background;
  final VoidCallback onTap;
  final String? tooltip;
  final double radius;

  @override
  Widget build(BuildContext context) {
    Widget cell = MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: width,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Text(text, style: style),
        ),
      ),
    );
    if (tooltip != null) cell = Tooltip(message: tooltip!, child: cell);
    return cell;
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
