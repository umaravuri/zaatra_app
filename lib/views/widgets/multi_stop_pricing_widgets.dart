import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../models/multi_stop_pricing_model.dart';

/// Semantic price feedback colors aligned with the blueprint and Zaatra theme.
Color priceStatusColor(PriceStatus status) {
  switch (status) {
    case PriceStatus.optimal:
      return const Color(0xFF0B8A4B); // Emerald Green
    case PriceStatus.high:
      return const Color(0xFFD9480F); // Warm Amber-Red
    case PriceStatus.error:
      return const Color(0xFFD92D20); // Crimson Red
  }
}

Color priceStatusBgColor(PriceStatus status) {
  switch (status) {
    case PriceStatus.optimal:
      return const Color(0xFFEAF7F0);
    case PriceStatus.high:
      return const Color(0xFFFFF1EB);
    case PriceStatus.error:
      return const Color(0xFFFDECEC);
  }
}

/// Crisp vertical connector (`○—○`) aligned beside origin and destination labels.
class RouteConnectorPainter extends CustomPainter {
  final Color color;

  const RouteConnectorPainter({this.color = AppColors.textPrimary});

  @override
  void paint(Canvas canvas, Size size) {
    const double radius = 4.0;
    const double strokeWidth = 2.0;
    final double cx = size.width / 2;
    const double topY = radius + strokeWidth;
    final double bottomY = size.height - radius - strokeWidth;

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final circlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    if (bottomY - topY > radius * 2) {
      canvas.drawLine(
        Offset(cx, topY + radius),
        Offset(cx, bottomY - radius),
        linePaint,
      );
    }

    canvas.drawCircle(Offset(cx, topY), radius, circlePaint);
    canvas.drawCircle(Offset(cx, bottomY), radius, circlePaint);
  }

  @override
  bool shouldRepaint(covariant RouteConnectorPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Circular outlined `−` / `+` stepper wrapping a tappable price pill.
class PriceStepperControl extends StatelessWidget {
  final int price;
  final bool canDecrement;
  final bool canIncrement;
  final PriceStatus priceStatus;
  final bool isUpdating;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final VoidCallback? onTapPrice;

  const PriceStepperControl({
    super.key,
    required this.price,
    required this.canDecrement,
    required this.canIncrement,
    required this.priceStatus,
    this.isUpdating = false,
    this.onDecrement,
    this.onIncrement,
    this.onTapPrice,
  });

  Widget _stepButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback? onTap,
    required String tooltip,
  }) {
    final color = enabled ? AppColors.primary : const Color(0xFFC2CBD6);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled && !isUpdating ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 1.5),
            color: enabled ? Colors.white : const Color(0xFFF5F7FA),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fg = priceStatusColor(priceStatus);
    final bg = priceStatusBgColor(priceStatus);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _stepButton(
          icon: Icons.remove_rounded,
          enabled: canDecrement,
          onTap: onDecrement,
          tooltip: 'Decrease by ₹10',
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: isUpdating ? null : onTapPrice,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minWidth: 68, minHeight: 34),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: fg.withValues(alpha: 0.35)),
            ),
            alignment: Alignment.center,
            child: isUpdating
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: fg,
                    ),
                  )
                : Text(
                    '₹$price',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: fg,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 6),
        _stepButton(
          icon: Icons.add_rounded,
          enabled: canIncrement,
          onTap: onIncrement,
          tooltip: 'Increase by ₹10',
        ),
      ],
    );
  }
}

/// Single origin–destination fare row with route connector, labels, stepper,
/// optional recommended range caption, warning message, and Custom · Reset tag.
class SegmentPriceRow extends StatelessWidget {
  final SegmentPriceDto segment;
  final bool isUpdating;
  final bool showRecommendedRange;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onTapPrice;
  final VoidCallback? onReset;

  const SegmentPriceRow({
    super.key,
    required this.segment,
    this.isUpdating = false,
    this.showRecommendedRange = false,
    required this.onDecrement,
    required this.onIncrement,
    required this.onTapPrice,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(
                width: 16,
                height: 44,
                child: CustomPaint(painter: RouteConnectorPainter()),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      segment.fromName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      segment.toName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PriceStepperControl(
                price: segment.price,
                canDecrement: segment.canDecrement,
                canIncrement: segment.canIncrement,
                priceStatus: segment.priceStatus,
                isUpdating: isUpdating,
                onDecrement: onDecrement,
                onIncrement: onIncrement,
                onTapPrice: onTapPrice,
              ),
            ],
          ),
          if (showRecommendedRange || segment.isCustom || (segment.warningMessage?.isNotEmpty ?? false)) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 26),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (showRecommendedRange)
                    Text(
                      'Recommended: ₹${segment.minPrice} – ₹${segment.maxPrice}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  if (segment.isCustom)
                    InkWell(
                      onTap: isUpdating ? null : onReset,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Text(
                          'Custom · Reset',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (segment.warningMessage?.isNotEmpty ?? false)
              Padding(
                padding: const EdgeInsets.only(left: 26, top: 4),
                child: Text(
                  segment.warningMessage!,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: priceStatusColor(segment.priceStatus),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Collapsible section card grouping all destination fares from one origin stop.
class OriginGroupSection extends StatefulWidget {
  final OriginSegmentGroup group;
  final bool initiallyExpanded;
  final String? updatingSegmentId;
  final void Function(SegmentPriceDto) onDecrement;
  final VoidCallback Function(SegmentPriceDto) buildOnIncrement;
  final void Function(SegmentPriceDto) onTapPrice;
  final void Function(SegmentPriceDto) onReset;

  const OriginGroupSection({
    super.key,
    required this.group,
    required this.initiallyExpanded,
    required this.updatingSegmentId,
    required this.onDecrement,
    required this.buildOnIncrement,
    required this.onTapPrice,
    required this.onReset,
  });

  @override
  State<OriginGroupSection> createState() => _OriginGroupSectionState();
}

class _OriginGroupSectionState extends State<OriginGroupSection> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.group.segments.length;
    final dropLabel = count == 1 ? '1 drop' : '$count drops';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
            child: Row(
              children: [
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_down_rounded
                      : Icons.keyboard_arrow_right_rounded,
                  size: 20,
                  color: AppColors.textPrimary,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'From ${widget.group.fromName} ($dropLabel)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                for (var i = 0; i < widget.group.segments.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: Color(0xFFE8ECF2),
                    ),
                  SegmentPriceRow(
                    segment: widget.group.segments[i],
                    isUpdating: widget.updatingSegmentId ==
                        widget.group.segments[i].segmentId,
                    onDecrement: () =>
                        widget.onDecrement(widget.group.segments[i]),
                    onIncrement:
                        widget.buildOnIncrement(widget.group.segments[i]),
                    onTapPrice: () =>
                        widget.onTapPrice(widget.group.segments[i]),
                    onReset: () => widget.onReset(widget.group.segments[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Modal bottom sheet allowing direct integer fare entry for any segment.
class DirectPriceEditSheet extends StatefulWidget {
  final SegmentPriceDto segment;
  final Future<String?> Function(int newPrice) onApply;

  const DirectPriceEditSheet({
    super.key,
    required this.segment,
    required this.onApply,
  });

  static Future<void> show(
    BuildContext context, {
    required SegmentPriceDto segment,
    required Future<String?> Function(int newPrice) onApply,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DirectPriceEditSheet(segment: segment, onApply: onApply),
    );
  }

  @override
  State<DirectPriceEditSheet> createState() => _DirectPriceEditSheetState();
}

class _DirectPriceEditSheetState extends State<DirectPriceEditSheet> {
  late final TextEditingController _controller;
  String? _errorText;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.segment.price}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final value = int.tryParse(_controller.text.trim());
    if (value == null || value <= 0) {
      setState(() => _errorText = 'Please enter a valid whole amount.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final error = await widget.onApply(value);
    if (!mounted) return;
    if (error != null && error.isNotEmpty) {
      setState(() {
        _isSubmitting = false;
        _errorText = error;
      });
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final seg = widget.segment;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Set price: ${seg.fromName} → ${seg.toName}',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Recommended: ₹${seg.recommendedPrice} · Range: ₹${seg.minPrice} – ₹${seg.maxPrice}',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              prefixText: '₹ ',
              prefixStyle: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
              errorText: _errorText,
              filled: true,
              fillColor: AppColors.inputBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.5),
              ),
            ),
            onSubmitted: (_) => _isSubmitting ? null : _submit(),
          ),
          const SizedBox(height: 12),
          ActionChip(
            label: Text(
              'Use recommended (₹${seg.recommendedPrice})',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            backgroundColor: AppColors.primaryBackground,
            side: BorderSide(color: AppColors.primary.withValues(alpha: 0.3)),
            onPressed: _isSubmitting
                ? null
                : () {
                    setState(() {
                      _controller.text = '${seg.recommendedPrice}';
                      _controller.selection = TextSelection.fromPosition(
                        TextPosition(offset: _controller.text.length),
                      );
                      _errorText = null;
                    });
                  },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _submit,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Apply',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Persistent bottom bar with final-price warning and primary pill CTA.
class StickyConfirmFooter extends StatelessWidget {
  final bool isConfirming;
  final VoidCallback? onConfirm;

  const StickyConfirmFooter({
    super.key,
    required this.isConfirming,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: Color(0xFFE8ECF2))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Color(0xFFD9480F),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "The price you set is final. Asking for extra money during the ride isn't allowed and will lead to account sanctions.",
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  onPressed: isConfirming ? null : onConfirm,
                  child: isConfirming
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Confirm prices',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
