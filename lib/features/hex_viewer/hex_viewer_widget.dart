import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/hex_utils.dart';

/// Affichage hexadecimal façon HxD (module Hex Viewer, section 5) :
/// offsets / hex / ASCII, surlignage des octets modifies, selection
/// interactive d'un octet.
class HexViewerWidget extends StatefulWidget {
  const HexViewerWidget({
    super.key,
    required this.bytes,
    this.highlightedOffsets = const {},
    this.onByteSelected,
  });

  final List<int> bytes;

  /// Offsets a surligner (ex. octets differents lors d'une comparaison).
  final Set<int> highlightedOffsets;

  final ValueChanged<int>? onByteSelected;

  @override
  State<HexViewerWidget> createState() => _HexViewerWidgetState();
}

class _HexViewerWidgetState extends State<HexViewerWidget> {
  int? _selectedOffset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const bytesPerRow = AppConstants.hexViewerBytesPerRow;
    final rowCount = (widget.bytes.length / bytesPerRow).ceil();
    final monospace = theme.textTheme.bodyMedium!.copyWith(
      fontFamily: 'monospace',
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeaderRow(theme, monospace, bytesPerRow),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: rowCount,
              itemBuilder: (context, rowIndex) {
                final start = rowIndex * bytesPerRow;
                final end = (start + bytesPerRow > widget.bytes.length)
                    ? widget.bytes.length
                    : start + bytesPerRow;
                final row = widget.bytes.sublist(start, end);
                return _HexRow(
                  offset: start,
                  row: row,
                  monospace: monospace,
                  highlighted: widget.highlightedOffsets,
                  selectedOffset: _selectedOffset,
                  bytesPerRow: bytesPerRow,
                  onSelect: (offset) {
                    setState(() => _selectedOffset = offset);
                    widget.onByteSelected?.call(offset);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderRow(ThemeData theme, TextStyle monospace, int bytesPerRow) {
    final columns = List.generate(
      bytesPerRow,
      (i) => i.toRadixString(16).padLeft(2, '0').toUpperCase(),
    ).join(' ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text('Offset', style: monospace.copyWith(fontWeight: FontWeight.bold)),
          ),
          Expanded(
            child: Text(columns, style: monospace.copyWith(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 16),
          Text('ASCII', style: monospace.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _HexRow extends StatelessWidget {
  const _HexRow({
    required this.offset,
    required this.row,
    required this.monospace,
    required this.highlighted,
    required this.selectedOffset,
    required this.bytesPerRow,
    required this.onSelect,
  });

  final int offset;
  final List<int> row;
  final TextStyle monospace;
  final Set<int> highlighted;
  final int? selectedOffset;
  final int bytesPerRow;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Text(HexUtils.offsetToHex(offset), style: monospace),
          ),
          Expanded(
            child: Wrap(
              spacing: 4,
              children: List.generate(row.length, (i) {
                final byteOffset = offset + i;
                final isHighlighted = highlighted.contains(byteOffset);
                final isSelected = selectedOffset == byteOffset;
                return GestureDetector(
                  onTap: () => onSelect(byteOffset),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primary.withValues(alpha: 0.25)
                          : isHighlighted
                              ? theme.colorScheme.errorContainer
                              : null,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(HexUtils.byteToHex(row[i]), style: monospace),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(width: 16),
          Text(
            row.map(HexUtils.byteToAscii).join(),
            style: monospace,
          ),
        ],
      ),
    );
  }
}
