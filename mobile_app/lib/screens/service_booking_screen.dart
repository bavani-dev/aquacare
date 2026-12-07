import 'package:flutter/material.dart';

import '../models/service_request.dart';
import '../models/user_profile.dart';
import '../services/firestore_service.dart';
import 'map_picker_screen.dart';

class ServiceBookingScreen extends StatefulWidget {
  final UserProfile profile;

  const ServiceBookingScreen({super.key, required this.profile});

  @override
  State<ServiceBookingScreen> createState() => _ServiceBookingScreenState();
}

class _ServiceBookingScreenState extends State<ServiceBookingScreen> {
  final _firestore = FirestoreService();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _productCtrl = TextEditingController(text: 'AquaPure RO+UV Water Purifier');
  final _notesCtrl = TextEditingController();

  String _serviceType = 'RO Filter Replacement';
  DateTime _preferredDate = DateTime.now().add(const Duration(days: 1));
  bool _submitting = false;

  static const _serviceTypes = [
    'New RO Installation',
    'RO Filter Replacement',
    'Membrane & TDS Checkup',
    'Leakage / Pump Repair',
    'Annual Maintenance (AMC)',
  ];

  @override
  void initState() {
    super.initState();
    _phoneCtrl.text = widget.profile.phone;
    _addressCtrl.text = widget.profile.address;
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _productCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitBooking() async {
    if (_addressCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter or pick a service address.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final dateStr = _preferredDate.toIso8601String().split('T').first;
      await _firestore.bookService(
        user: widget.profile,
        serviceType: _serviceType,
        productName: _productCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        preferredDate: dateStr,
        notes: _notesCtrl.text.trim(),
      );

      if (!mounted) return;
      _notesCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Service request submitted & synced with Admin Desk!'),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Booking failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Book Technician Visit',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _serviceType,
                  decoration: const InputDecoration(labelText: 'Service Type'),
                  items: _serviceTypes
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (val) => setState(() => _serviceType = val!),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _productCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Purifier / Dispenser Model',
                    prefixIcon: Icon(Icons.water_drop_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Contact Phone',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Visit Address',
                    suffixIcon: IconButton(
                      tooltip: 'Pick on OpenStreetMap',
                      onPressed: () async {
                        final res = await Navigator.push<MapPickerResult>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MapPickerScreen(
                              initialAddress: _addressCtrl.text,
                            ),
                          ),
                        );
                        if (res != null) {
                          setState(() => _addressCtrl.text = res.address);
                        }
                      },
                      icon: const Icon(Icons.map_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: const Text('Preferred Visit Date'),
                  subtitle: Text(
                    _preferredDate.toIso8601String().split('T').first,
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _preferredDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 60)),
                      );
                      if (picked != null) {
                        setState(() => _preferredDate = picked);
                      }
                    },
                    child: const Text('Change'),
                  ),
                ),
                TextField(
                  controller: _notesCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Issue Notes (Optional)',
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _submitting ? null : _submitBooking,
                  icon: const Icon(Icons.build_circle_outlined),
                  label: Text(
                    _submitting ? 'Submitting...' : 'Confirm Service Booking',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Your Service Requests (Live)',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<ServiceRequestModel>>(
          stream: _firestore.streamUserServices(widget.profile.uid),
          builder: (ctx, snap) {
            final list = snap.data ?? [];
            if (list.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No service bookings yet.'),
                ),
              );
            }
            return Column(
              children: list.map((req) {
                final color = req.status == 'Completed'
                    ? Colors.green
                    : req.status == 'Scheduled'
                        ? Colors.blue
                        : Colors.orange;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.15),
                      child: Icon(Icons.home_repair_service, color: color),
                    ),
                    title: Text(req.service,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      '${req.preferredDate} · ${req.productName}'
                      '${req.technician.isNotEmpty ? '\nTech: ${req.technician}' : ''}',
                    ),
                    trailing: Chip(
                      label: Text(req.status, style: TextStyle(color: color, fontSize: 12)),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
