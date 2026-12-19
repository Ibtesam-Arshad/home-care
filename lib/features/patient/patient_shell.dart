import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/models/home_care_models.dart';
import 'doctor_profile_screen.dart';
import 'doctor_search_tab.dart';
import 'patient_appointments_tab.dart';
import 'patient_home_tab.dart';
import 'patient_profile_tab.dart';

class PatientShell extends StatefulWidget {
  const PatientShell({super.key});

  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  int _currentIndex = 0;
  String? _pendingSearchQuery;
  String? _pendingSearchSpecialty;
  int _searchFilterToken = 0;

  void _openSearchTab({String? query, String? specialty}) {
    setState(() {
      _pendingSearchQuery = query;
      _pendingSearchSpecialty = specialty;
      _searchFilterToken += 1;
      _currentIndex = 1;
    });
  }

  Future<void> _openDoctorProfile(DoctorProfile doctor) async {
    final goToAppointments = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => DoctorProfileScreen(doctor: doctor),
      ),
    );
    if (goToAppointments == true && mounted) {
      setState(() => _currentIndex = 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      PatientHomeTab(
        onOpenSearch: _openSearchTab,
        onOpenProfile: () => setState(() => _currentIndex = 3),
        onOpenDoctor: _openDoctorProfile,
      ),
      DoctorSearchTab(
        onOpenDoctor: _openDoctorProfile,
        initialQuery: _pendingSearchQuery,
        initialSpecialty: _pendingSearchSpecialty,
        filterTriggerToken: _searchFilterToken,
      ),
      PatientAppointmentsTab(
        onFindDoctor: () => _openSearchTab(),
      ),
      PatientProfileTab(
        onOpenDoctor: _openDoctorProfile,
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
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
                _NavTabItem(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  selected: _currentIndex == 0,
                  onTap: () => setState(() => _currentIndex = 0),
                ),
                _NavTabItem(
                  label: 'Search',
                  icon: Icons.search_rounded,
                  activeIcon: Icons.search_rounded,
                  selected: _currentIndex == 1,
                  onTap: () => setState(() => _currentIndex = 1),
                ),
                _NavTabItem(
                  label: 'Appointments',
                  icon: Icons.calendar_today_outlined,
                  activeIcon: Icons.calendar_today_rounded,
                  selected: _currentIndex == 2,
                  onTap: () => setState(() => _currentIndex = 2),
                ),
                _NavTabItem(
                  label: 'Profile',
                  icon: Icons.person_outline_rounded,
                  activeIcon: Icons.person_rounded,
                  selected: _currentIndex == 3,
                  onTap: () => setState(() => _currentIndex = 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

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
            Icon(selected ? activeIcon : icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}