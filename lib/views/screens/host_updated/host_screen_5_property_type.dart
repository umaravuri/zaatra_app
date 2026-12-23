import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../models/host_updated_property_draft_model.dart';
import '../../../services/api_service.dart';
import '../../../services/host_api_service.dart';
import 'widgets/host_components.dart';
import 'host_screen_6_property_count.dart';

/// Figma: frame 1228744500 (node 1:897)
class HostScreen5PropertyType extends StatefulWidget {
  final HostUpdatedPropertyDraft? draft;

  const HostScreen5PropertyType({
    super.key,
    this.draft,
  });

  @override
  State<HostScreen5PropertyType> createState() => _HostScreen5PropertyTypeState();
}

class _HostScreen5PropertyTypeState extends State<HostScreen5PropertyType> {
  late HostUpdatedPropertyDraft _draft;
  String _selectedType = '';
  bool _isSaving = false;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _propertyTypes = [];

  @override
  void initState() {
    super.initState();
    _draft = widget.draft ?? const HostUpdatedPropertyDraft();
    _selectedType = _draft.propertyType;
    _loadPropertyTypes();
  }

  Future<void> _loadPropertyTypes() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await HostApiService.getPropertyTypes();
    if (!mounted) return;
    if (res['success'] == true && res['propertyTypes'] is List) {
      final list = (res['propertyTypes'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((e) => (e['name'] ?? '').toString().trim().isNotEmpty)
          .toList();
      if (list.isEmpty) {
        setState(() {
          _loading = false;
          _error = 'No property types available right now.';
        });
        return;
      }
      final names = list.map((e) => e['name'].toString().trim()).toList();
      final selected = names.contains(_selectedType) ? _selectedType : names.first;
      setState(() {
        _propertyTypes = list;
        _selectedType = selected;
        _loading = false;
      });
    } else {
      setState(() {
        _loading = false;
        _error = res['message']?.toString() ?? 'Could not load property types.';
      });
    }
  }

  String _resolveIconUrl(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    final base = ApiService.serverBaseUrl.replaceAll(RegExp(r'/+$'), '');
    final path = s.startsWith('/') ? s : '/$s';
    return '$base$path';
  }

  Widget _buildTypeIcon(Map<String, dynamic> item) {
    final iconUrl = _resolveIconUrl((item['iconUrl'] ?? '').toString());
    final iconKey = (item['icon'] ?? '').toString();
    final name = (item['name'] ?? '').toString();
    final fallback = Icon(
      _mapIcon(iconKey, name),
      color: const Color(0xFF5E42C2),
      size: 24,
    );
    if (iconUrl.isNotEmpty && !iconUrl.toLowerCase().endsWith('.svg')) {
      return Image.network(
        iconUrl,
        width: 24,
        height: 24,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => fallback,
      );
    }
    return fallback;
  }

  IconData _mapIcon(String iconKey, String name) {
    switch (iconKey.trim().toLowerCase()) {
      case 'hotel':
        return Icons.apartment_rounded;
      case 'villa':
        return Icons.holiday_village_rounded;
      case 'flats':
        return Icons.grid_view_rounded;
      case 'room':
        return Icons.bed_rounded;
      case 'apartments':
        return Icons.location_city_rounded;
      case 'farm_stay':
        return Icons.cottage_rounded;
      case 'resort':
        return Icons.beach_access_rounded;
      case 'guest_house':
      case 'guest_houses':
        return Icons.home_work_rounded;
      case 'hall':
        return Icons.account_balance_rounded;
      case 'convention':
      case 'convention_hall':
        return Icons.stadium_rounded;
      case 'garden':
      case 'gardens_lawns':
        return Icons.park_rounded;
      case 'function_hall':
        return Icons.celebration_rounded;
    }
    final lower = name.toLowerCase();
    if (lower.contains('hotel')) return Icons.apartment_rounded;
    if (lower.contains('villa')) return Icons.holiday_village_rounded;
    if (lower.contains('flat')) return Icons.grid_view_rounded;
    if (lower.contains('room')) return Icons.bed_rounded;
    if (lower.contains('apartment')) return Icons.location_city_rounded;
    if (lower.contains('farm')) return Icons.cottage_rounded;
    if (lower.contains('resort')) return Icons.beach_access_rounded;
    if (lower.contains('guest')) return Icons.home_work_rounded;
    if (lower.contains('convention')) return Icons.stadium_rounded;
    if (lower.contains('function')) return Icons.celebration_rounded;
    if (lower.contains('hall')) return Icons.account_balance_rounded;
    if (lower.contains('garden') || lower.contains('lawn')) return Icons.park_rounded;
    return Icons.apartment_outlined;
  }

  void _onContinue() async {
    if (_isSaving || _selectedType.isEmpty) return;
    setState(() => _isSaving = true);

    var updated = _draft.copyWith(propertyType: _selectedType);

    final res = await HostApiService.saveWizardStep(
      step: 1,
      propertyId: updated.propertyId,
      hostPhone: updated.hostPhone,
      payload: {
        'type': _selectedType,
        'category': _selectedType,
      },
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (res['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message']?.toString() ?? 'Could not save property category. Please try again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final newPropId = (res['propertyId'] ??
            (res['property'] is Map ? res['property']['propertyId'] : null))
        ?.toString()
        .trim() ??
        '';
    if (newPropId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Server did not return a valid property ID. Please try again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    updated = updated.copyWith(propertyId: newPropId);
    _draft = updated;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HostScreen6PropertyCount(draft: updated),
      ),
    );

    if (result != null && result is HostUpdatedPropertyDraft && mounted) {
      setState(() {
        _draft = result;
        _selectedType = _draft.propertyType;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            const HostBackgroundGraphic(),
            Column(
          children: [
            HostTopBar(
              title: 'Select Your Property',
              onBack: () => Navigator.pop(context, _draft),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    Text(
                      'List your property on zatara and start your bookings?',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E1E24),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'To get started, choose the type of property you want to list',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF757585),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(color: Color(0xFF5E42C2)),
                        ),
                      )
                    else if (_error != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Column(
                            children: [
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Color(0xFF757585), fontSize: 14),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _loadPropertyTypes,
                                icon: const Icon(Icons.refresh, size: 18),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 2.7,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: _propertyTypes.length,
                        itemBuilder: (context, index) {
                          final item = _propertyTypes[index];
                          final title = item['name'].toString().trim();
                          final isSelected = _selectedType == title;

                          return InkWell(
                            onTap: () {
                              setState(() {
                                _selectedType = title;
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFFF4F0FD) : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? const Color(0xFF5E42C2) : const Color(0xFFE5E4ED),
                                  width: isSelected ? 1.8 : 1.0,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFF5E42C2).withValues(alpha: 0.08),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        )
                                      ]
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  _buildTypeIcon(item),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _AutoScrollText(
                                      text: title,
                                      active: isSelected,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                        color: const Color(0xFF1E1E24),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: HostBottomButton(
                text: 'Continue',
                onPressed: (!_loading && _error == null && _selectedType.isNotEmpty) ? _onContinue : null,
              ),
            ),
          ],
        ),
          ],
        ),
      ),
    );
  }
}

class _AutoScrollText extends StatefulWidget {
  const _AutoScrollText({required this.text, required this.active, required this.style});
  final String text;
  final bool active;
  final TextStyle style;

  @override
  State<_AutoScrollText> createState() => _AutoScrollTextState();
}

class _AutoScrollTextState extends State<_AutoScrollText> {
  final _ctrl = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loop());
    }
  }

  @override
  void didUpdateWidget(covariant _AutoScrollText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loop());
    } else if (!widget.active && oldWidget.active && _ctrl.hasClients) {
      _ctrl.jumpTo(0);
    }
  }

  Future<void> _loop() async {
    while (mounted && widget.active) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted || !widget.active || !_ctrl.hasClients) break;
      final max = _ctrl.position.maxScrollExtent;
      if (max <= 0) break;
      await _ctrl.animateTo(
        max,
        duration: Duration(milliseconds: (max * 28).round().clamp(1200, 5000)),
        curve: Curves.linear,
      );
      if (!mounted || !widget.active || !_ctrl.hasClients) break;
      _ctrl.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tp = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout();
        final overflows = tp.width > constraints.maxWidth;
        if (!overflows) {
          return Text(widget.text, maxLines: 1, style: widget.style);
        }
        return SingleChildScrollView(
          controller: _ctrl,
          scrollDirection: Axis.horizontal,
          child: Text(
            widget.active ? '${widget.text}     ${widget.text}' : widget.text,
            maxLines: 1,
            style: widget.style,
          ),
        );
      },
    );
  }
}

