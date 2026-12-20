import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';
import 'doctor_appointments_tab.dart';
import 'doctor_dashboard_tab.dart';
import 'doctor_earnings_tab.dart';
import 'doctor_profile_tab.dart';
import 'doctor_schedule_tab.dart';

class DoctorShell extends StatefulWidget {
  const DoctorShell({super.key});

  @override
  State<DoctorShell> createState() => _DoctorShellState();
}

class _DoctorShellState extends State<DoctorShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final state = HomeCareScope.of(context);
    final doctor = state.currentDoctor ?? state.doctors.first;
    final pendingCount = state
        .appointmentsForDoctor(doctor.id)
        .where((a) => a.status == AppointmentStatus.requested)
        .length;

    final tabs = [
      DoctorDashboardTab(
        onOpenAppointments: () => setState(() => _index = 1),
        onOpenSchedule: () => setState(() => _index = 2),
        onOpenEarnings: () => setState(() => _index = 3),
        onOpenProfile: () => setState(() => _index = 4),
      ),
      const DoctorAppointmentsTab(),
      const DoctorScheduleTab(),
      const DoctorEarningsTab(),
      const DoctorProfileTab(),
    ];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 70,
            child: Row(
              children: [
                _DoctorNavItem(
                  label: 'Home',
                  icon: Icons.dashboard_outlined,
                  activeIcon: Icons.dashboard_rounded,
                  selected: _index == 0,
                  onTap: () => setState(() => _index = 0),
                ),
                _DoctorNavItem(
                  label: 'Visits',
                  icon: Icons.calendar_today_outlined,
                  activeIcon: Icons.calendar_today_rounded,
                  selected: _index == 1,
                  badgeCount: pendingCount,
                  onTap: () => setState(() => _index = 1),
                ),
                _DoctorNavItem(
                  label: 'Schedule',
                  icon: Icons.local_hospital_outlined,
                  activeIcon: Icons.local_hospital_rounded,
                  selected: _index == 2,
                  onTap: () => setState(() => _index = 2),
                ),
                _DoctorNavItem(
                  label: 'Earnings',
                  icon: Icons.payments_outlined,
                  activeIcon: Icons.payments_rounded,
                  selected: _index == 3,
                  onTap: () => setState(() => _index = 3),
                ),
                _DoctorNavItem(
                  label: 'Profile',
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  selected: _index == 4,
                  onTap: () => setState(() => _index = 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DoctorNavItem extends StatelessWidget {
  const _DoctorNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.mutedText;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: selected ? 6 : 0,
              height: selected ? 6 : 0,
              margin: const EdgeInsets.only(bottom: 4),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(selected ? activeIcon : icon, color: color, size: 22),
                if (badgeCount > 0)
                  Positioned(
                    right: -6,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}