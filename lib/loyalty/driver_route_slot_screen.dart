import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:whippy_bois/loyalty/loyalty_models.dart';
import 'package:whippy_bois/loyalty/loyalty_service.dart';
import 'package:whippy_bois/loyalty/loyalty_widgets.dart';
import 'package:whippy_bois/utlis/app_theme.dart';

class StreetChoice {
  final String id;
  final String name;
  final String area;

  const StreetChoice({
    required this.id,
    required this.name,
    required this.area,
  });
}

class DriverRouteSlotScreen extends StatefulWidget {
  const DriverRouteSlotScreen({super.key});

  @override
  State<DriverRouteSlotScreen> createState() => _DriverRouteSlotScreenState();
}

class _DriverRouteSlotScreenState extends State<DriverRouteSlotScreen> {
  StreetChoice? _street;
  TimeOfDay _start = const TimeOfDay(hour: 14, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 14, minute: 30);
  bool _saving = false;
  late final Future<List<StreetChoice>> _streetsFuture = _loadStreets();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Route & Timing',
                          style: GoogleFonts.poppins(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Set a window, notify the whole street',
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  loyaltyChip(shortDateOf(DateTime.now())),
                ],
              ),
              const SizedBox(height: 20),
              loyaltySectionTitle('Plan your next stop'),
              _planCard(),
              const SizedBox(height: 26),
              loyaltySectionTitle('Active time slots'),
              _activeSlots(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _planCard() {
    return loyaltyPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<List<StreetChoice>>(
            future: _streetsFuture,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(
                    child: CircularProgressIndicator(color: LoyaltyTheme.gold),
                  ),
                );
              }
              final streets = snap.data ?? const <StreetChoice>[];
              if (streets.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.card2,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    'No active streets found. Ask admin to add a street first.',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                );
              }
              _street ??= streets.first;
              return DropdownButtonFormField<StreetChoice>(
                initialValue: _street,
                isExpanded: true,
                dropdownColor: AppColors.card,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: LoyaltyTheme.gold,
                ),
                decoration: const InputDecoration(
                  labelText: 'Street',
                  prefixIcon: Icon(
                    Icons.place_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                ),
                items: [
                  for (final street in streets)
                    DropdownMenuItem<StreetChoice>(
                      value: street,
                      child: Text(
                        street.area.isEmpty
                            ? street.name
                            : '${street.name} · ${street.area}',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _street = value),
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _timeButton(
                  label: 'From',
                  time: _start,
                  onTap: () => _pickTime(isStart: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _timeButton(
                  label: 'To',
                  time: _end,
                  onTap: () => _pickTime(isStart: false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: LoyaltyTheme.gold.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: LoyaltyTheme.gold.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: LoyaltyTheme.gold,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Customers on this street get a push with your exact time window.',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: _saving
                ? const Center(
                    child: CircularProgressIndicator(color: LoyaltyTheme.gold),
                  )
                : Container(
                    decoration: BoxDecoration(
                      gradient: LoyaltyTheme.goldGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TextButton.icon(
                      onPressed: _schedule,
                      icon: const Icon(
                        Icons.notifications_active_rounded,
                        color: Colors.black,
                      ),
                      label: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Notify customers & start route',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _timeButton({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card2,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 10,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  size: 16,
                  color: LoyaltyTheme.gold,
                ),
                const SizedBox(width: 6),
                Text(
                  time.format(context),
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _activeSlots() {
    final driverId = FirebaseAuth.instance.currentUser?.uid;
    return StreamBuilder<List<RouteTimeSlot>>(
      stream: LoyaltyService.routeSlotsStream(
        driverId: driverId,
        dateKey: dayKeyOf(DateTime.now()),
      ),
      builder: (context, snap) {
        final slots = snap.data ?? const <RouteTimeSlot>[];
        if (slots.isEmpty) {
          return loyaltyEmpty(
            icon: Icons.event_available_outlined,
            title: 'No active slots',
            message: 'Start a route above and it will appear here.',
          );
        }
        return Column(
          children: [
            for (final slot in slots)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: loyaltyPanel(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: LoyaltyTheme.mint.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.route_rounded,
                          color: LoyaltyTheme.mint,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              slot.streetName,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              slot.windowLabel,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _complete(slot),
                        child: Text(
                          'Finish',
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: LoyaltyTheme.gold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Future<List<StreetChoice>> _loadStreets() async {
    final snap = await FirebaseFirestore.instance
        .collection('streets')
        .where('status', isEqualTo: 'active')
        .get()
        .timeout(const Duration(seconds: 15));
    final list = snap.docs.map((doc) {
      final data = doc.data();
      return StreetChoice(
        id: doc.id,
        name: stringOf(data['name'], 'Street'),
        area: stringOf(data['area'] ?? data['city']),
      );
    }).toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<void> _pickTime({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(
            primary: LoyaltyTheme.gold,
            surface: AppColors.card,
          ),
        ),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _schedule() async {
    final street = _street;
    if (street == null) {
      _message('Pick a street first', 'Choose the street you are visiting.');
      return;
    }
    final startMinutes = _start.hour * 60 + _start.minute;
    final endMinutes = _end.hour * 60 + _end.minute;
    if (endMinutes <= startMinutes) {
      _message(
        'Check the time window',
        'The end time must be after the start time.',
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await LoyaltyService.scheduleRoute(
        streetId: street.id,
        streetName: street.name,
        area: street.area,
        windowStart: _timeToStorage(_start),
        windowEnd: _timeToStorage(_end),
        dateKey: dayKeyOf(DateTime.now()),
      );
      if (!mounted) return;
      _message(
        'Route started',
        'Customers on ${street.name} were notified for ${_start.format(context)} – ${_end.format(context)}.',
      );
    } catch (e) {
      if (!mounted) return;
      _message('Could not start route', e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _complete(RouteTimeSlot slot) async {
    try {
      await LoyaltyService.completeSlot(slot.id, routeId: slot.routeId);
    } catch (e) {
      if (!mounted) return;
      _message('Could not finish route', e.toString());
    }
  }

  String _timeToStorage(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  void _message(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          message,
          style: GoogleFonts.poppins(fontSize: 12, color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'OK',
              style: GoogleFonts.poppins(color: LoyaltyTheme.gold),
            ),
          ),
        ],
      ),
    );
  }
}
