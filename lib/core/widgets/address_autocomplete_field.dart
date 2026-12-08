import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_theme.dart';
import '../../models/address_suggestion.dart';
import '../../services/portal_api.dart';

/// Location input field with debounced Photon OpenStreetMap address autocomplete.
class AddressAutocompleteField extends StatefulWidget {
  const AddressAutocompleteField({
    super.key,
    required this.controller,
    this.labelText = 'Service Address',
    this.hintText = 'Search street, landmark, or area...',
    this.validator,
    this.onSuggestionSelected,
    this.enableSearch = true,
  });

  final TextEditingController controller;
  final String labelText;
  final String hintText;
  final String? Function(String?)? validator;
  final void Function(AddressSuggestion suggestion)? onSuggestionSelected;
  final bool enableSearch;

  @override
  State<AddressAutocompleteField> createState() => _AddressAutocompleteFieldState();
}

class _AddressAutocompleteFieldState extends State<AddressAutocompleteField> {
  Timer? _debounce;
  List<AddressSuggestion> _suggestions = const [];
  bool _searching = false;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    if (!widget.enableSearch) return;
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 3) {
      if (_suggestions.isNotEmpty) {
        setState(() => _suggestions = const []);
      }
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() => _searching = true);
      try {
        final api = context.read<PortalApi>();
        final results = await api.searchLocations(trimmed);
        if (!mounted) return;
        setState(() {
          _suggestions = results;
          _searching = false;
        });
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _suggestions = const [];
          _searching = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.paletteOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          controller: widget.controller,
          onChanged: _onChanged,
          minLines: 1,
          maxLines: 2,
          validator: widget.validator,
          decoration: InputDecoration(
            labelText: widget.labelText,
            hintText: widget.hintText,
            prefixIcon: const Icon(Icons.location_on_outlined),
            suffixIcon: _searching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : widget.controller.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear address',
                        onPressed: () {
                          widget.controller.clear();
                          setState(() => _suggestions = const []);
                        },
                        icon: const Icon(Icons.clear, size: 18),
                      )
                    : null,
          ),
        ),
        if (_suggestions.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.border),
            ),
            child: Column(
              children: _suggestions.map((item) {
                return ListTile(
                  dense: true,
                  leading: Icon(Icons.place_rounded, size: 18, color: p.primary),
                  title: Text(
                    item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                  subtitle: Text(
                    '${item.latitude.toStringAsFixed(4)}, ${item.longitude.toStringAsFixed(4)}',
                    style: AppTheme.monoStyle(context, size: 11, color: p.mutedFg),
                  ),
                  onTap: () {
                    widget.controller.text = item.label;
                    setState(() => _suggestions = const []);
                    widget.onSuggestionSelected?.call(item);
                  },
                );
              }).toList(),
            ),
          ),
        ],
      ],
    );
  }
}
