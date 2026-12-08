import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../core/services/device_location_service.dart';
import '../../core/widgets/address_autocomplete_field.dart';
import '../../core/widgets/civic_ui.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/ticket.dart';
import '../../services/portal_api.dart';

/// Bottom sheet for creating or editing a waste pickup report (`Screen 09`).
class ReportWasteSheet extends StatefulWidget {
  const ReportWasteSheet({super.key, this.existingTicket, this.defaultAddress = ''});

  final Ticket? existingTicket;
  final String defaultAddress;

  static Future<bool?> show(
    BuildContext context, {
    Ticket? existingTicket,
    String defaultAddress = '',
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => ReportWasteSheet(
        existingTicket: existingTicket,
        defaultAddress: defaultAddress,
      ),
    );
  }

  @override
  State<ReportWasteSheet> createState() => _ReportWasteSheetState();
}

class _ReportWasteSheetState extends State<ReportWasteSheet> {
  static const _wasteCategories = [
    'Plastic',
    'Organic',
    'E-Waste',
    'Construction',
    'Hazardous',
    'Mixed Bulk',
  ];

  static const _timeSlots = [
    '07:00 - 10:00',
    '10:00 - 13:00',
    '14:00 - 17:00',
    '17:00 - 20:00',
  ];

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final TextEditingController _description;
  late final TextEditingController _address;

  String _wasteType = 'Plastic';
  String _priority = 'medium';
  String? _mediaData;
  double? _lat;
  double? _lng;
  bool _schedulePickup = false;
  DateTime? _scheduledDate;
  String _scheduledSlot = _timeSlots.first;
  bool _saving = false;
  bool _locatingGps = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final t = widget.existingTicket;
    _description = TextEditingController(text: t?.description ?? '');
    _address = TextEditingController(text: t?.locationAddress ?? widget.defaultAddress);
    if (t != null) {
      _wasteType = _wasteCategories.contains(t.wasteType) ? t.wasteType : _wasteCategories.first;
      _priority = t.priority;
      _mediaData = t.mediaData;
      _lat = t.locationLatitude;
      _lng = t.locationLongitude;
      if (t.scheduledFor != null && t.scheduledFor!.isNotEmpty) {
        _schedulePickup = true;
        _scheduledDate = DateTime.tryParse(t.scheduledFor!);
        if (t.scheduledSlot != null && _timeSlots.contains(t.scheduledSlot)) {
          _scheduledSlot = t.scheduledSlot!;
        }
      }
    }
  }

  @override
  void dispose() {
    _description.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _useCurrentGps() async {
    setState(() {
      _locatingGps = true;
      _error = '';
    });
    try {
      final fix = await context.read<DeviceLocationService>().getCurrentLocation();
      if (!mounted) return;
      if (fix == null) {
        setState(() => _error = 'Device GPS is only available on Android hardware.');
        return;
      }
      setState(() {
        _lat = fix.latitude;
        _lng = fix.longitude;
        if (_address.text.trim().isEmpty) {
          _address.text =
              'GPS Pin (${fix.latitude.toStringAsFixed(5)}, ${fix.longitude.toStringAsFixed(5)})';
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _locatingGps = false);
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 78,
      );
      if (file == null) return;
      final dataUrl = await ImageDataHelper.xFileToDataUrl(file);
      if (!mounted) return;
      setState(() {
        _mediaData = dataUrl;
        _error = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final chosen = await showDatePicker(
      context: context,
      initialDate: _scheduledDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (chosen != null && mounted) {
      setState(() => _scheduledDate = chosen);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = '';
    });

    try {
      final api = context.read<PortalApi>();
      final payload = <String, dynamic>{
        'wasteType': _wasteType,
        'description': _description.text.trim(),
        'locationAddress': _address.text.trim(),
        'priority': _priority,
        if (_mediaData != null) 'mediaData': _mediaData,
        if (_lat != null && _lng != null) ...{
          'locationLatitude': _lat,
          'locationLongitude': _lng,
        },
        if (_schedulePickup && _scheduledDate != null) ...{
          'scheduledFor': DateFormat('yyyy-MM-dd').format(_scheduledDate!),
          'scheduledSlot': _scheduledSlot,
        },
      };

      if (widget.existingTicket == null) {
        await api.createTicket(payload);
      } else {
        await api.updateTicket(widget.existingTicket!.id, payload);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    final isEdit = widget.existingTicket != null;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isEdit ? 'Edit Pickup Ticket' : 'Report Waste Pickup',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Pin an accurate street address so dispatch assigns the closest online operative.',
                style: TextStyle(fontSize: 13, color: p.mutedFg),
              ),
              const SizedBox(height: 16),
              if (_error.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: p.dangerSoft, borderRadius: BorderRadius.circular(12)),
                  child: Text(_error, style: TextStyle(color: p.dangerInk, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 12),
              ],
              Text('Waste Category', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.mutedFg)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _wasteCategories.map((cat) {
                  return ChoiceChip(
                    label: Text(cat),
                    selected: _wasteType == cat,
                    onSelected: (_) => setState(() => _wasteType = cat),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text('Urgency & SLA Target', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.mutedFg)),
              const SizedBox(height: 8),
              Row(
                children: [
                  _priorityChip('low', 'Low · 24h', p),
                  const SizedBox(width: 8),
                  _priorityChip('medium', 'Medium · 8h', p),
                  const SizedBox(width: 8),
                  _priorityChip('high', 'High · 2h', p),
                ],
              ),
              const SizedBox(height: 16),
              AddressAutocompleteField(
                controller: _address,
                labelText: 'Collection Location',
                onSuggestionSelected: (s) {
                  setState(() {
                    _lat = s.latitude;
                    _lng = s.longitude;
                  });
                },
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter or pick a pickup address.' : null,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _locatingGps ? null : _useCurrentGps,
                    icon: _locatingGps
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded, size: 17),
                    label: const Text('Use GPS Pin'),
                  ),
                  const SizedBox(width: 10),
                  if (_lat != null && _lng != null)
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: p.successSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Pinned ${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.monoStyle(context, size: 11, color: p.successInk),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Notes / Description',
                  hintText: 'Describe volume, access gate instructions, or bin overflow details...',
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Describe the waste issue.' : null,
              ),
              const SizedBox(height: 12),
              if (!isEdit) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Schedule Specific Pickup Window', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: Text(
                    _schedulePickup && _scheduledDate != null
                        ? '${DateFormat('EEE, MMM d').format(_scheduledDate!)} · $_scheduledSlot'
                        : 'Optional — leave off for immediate auto-dispatch',
                    style: TextStyle(fontSize: 12, color: p.mutedFg),
                  ),
                  value: _schedulePickup,
                  onChanged: (val) {
                    setState(() {
                      _schedulePickup = val;
                      _scheduledDate ??= DateTime.now().add(const Duration(days: 1));
                    });
                  },
                ),
                if (_schedulePickup) ...[
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_outlined, size: 17),
                        label: Text(
                          _scheduledDate == null
                              ? 'Pick Date'
                              : DateFormat('MMM d, yyyy').format(_scheduledDate!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _timeSlots.map((slot) {
                      return ChoiceChip(
                        label: Text(slot),
                        selected: _scheduledSlot == slot,
                        onSelected: (_) => setState(() => _scheduledSlot = slot),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              const SizedBox(height: 6),
              Text('Evidence Photo (Optional, < 2 MB)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.mutedFg)),
              const SizedBox(height: 8),
              if (_mediaData != null) ...[
                Stack(
                  children: [
                    SmartMediaImage(source: _mediaData!, height: 150),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        backgroundColor: Colors.black54,
                        child: IconButton(
                          onPressed: () => setState(() => _mediaData = null),
                          icon: const Icon(Icons.close, color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickPhoto(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickPhoto(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Gallery'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: isEdit ? 'Save Ticket Changes' : 'Submit Pickup Report',
                icon: Icons.send_rounded,
                loading: _saving,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _priorityChip(String value, String label, AppPalette p) {
    final active = _priority == value;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _priority = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? p.primarySoft : p.subtleCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? p.primary : p.border),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: active ? p.primary : p.mutedFg,
            ),
          ),
        ),
      ),
    );
  }
}
