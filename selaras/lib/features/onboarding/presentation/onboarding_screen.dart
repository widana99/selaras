import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/shared_widgets.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;
  bool _isLoading = false;

  // Form data
  final _nameController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _ageController = TextEditingController();
  final _incomeController = TextEditingController();
  String _gender = 'male';
  String _activityLevel = 'moderate';

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _ageController.dispose();
    _incomeController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _prevPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _isLoading = true);
    try {
      try {
        final user = Supabase.instance.client.auth.currentUser;
        if (user != null) {
          await Supabase.instance.client.from('users_profile').upsert({
            'id': user.id,
            'full_name': _nameController.text.trim().isEmpty
                ? 'Pengguna Selaras'
                : _nameController.text.trim(),
            'weight_kg': double.tryParse(_weightController.text) ?? 60,
            'height_cm': double.tryParse(_heightController.text) ?? 165,
            'age': int.tryParse(_ageController.text) ?? 25,
            'gender': _gender,
            'activity_level': _activityLevel,
            'monthly_income': double.tryParse(
                    _incomeController.text.replaceAll('.', '').replaceAll(',', '')) ??
                0,
            'updated_at': DateTime.now().toIso8601String(),
          });
        }
      } catch (e) {
        debugPrint('Supabase profile save note: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
        context.go('/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (_currentPage > 0)
                        GestureDetector(
                          onTap: _prevPage,
                          child: const Icon(Icons.arrow_back_rounded,
                              color: AppColors.ink),
                        ),
                      if (_currentPage > 0) const SizedBox(width: 12),
                      Text(
                        'Langkah ${_currentPage + 1} dari 4',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (_currentPage + 1) / 4,
                      backgroundColor: AppColors.divider,
                      color: AppColors.teal,
                      minHeight: 4,
                    ),
                  ),
                ],
              ),
            ),

            // Pages
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _buildNamePage(),
                  _buildPhysicalPage(),
                  _buildActivityPage(),
                  _buildIncomePage(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // === Page 1: Nama ===
  Widget _buildNamePage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          Text('Halo! 👋', style: AppTypography.h1),
          const SizedBox(height: 8),
          Text(
            'Sebelum mulai, kenalan dulu yuk.\nSiapa nama kamu?',
            style: AppTypography.bodyLarge.copyWith(color: AppColors.inkLight),
          ),
          const SizedBox(height: 32),
          SelarasTextField(
            controller: _nameController,
            hint: 'Nama lengkap',
            prefixIcon: Icons.person_outline_rounded,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: () {
              if (_nameController.text.trim().isNotEmpty) _nextPage();
            },
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
  }

  // === Page 2: Data Fisik ===
  Widget _buildPhysicalPage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          Text('Data Fisik', style: AppTypography.h1),
          const SizedBox(height: 8),
          Text(
            'Data ini digunakan untuk menghitung kebutuhan\nkalori dan air minum harianmu.',
            style: AppTypography.bodyLarge.copyWith(color: AppColors.inkLight),
          ),
          const SizedBox(height: 32),

          // Gender
          Text('Jenis Kelamin', style: AppTypography.bodyBold),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _GenderOption(
                  label: 'Laki-laki',
                  icon: Icons.male_rounded,
                  isSelected: _gender == 'male',
                  onTap: () => setState(() => _gender = 'male'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _GenderOption(
                  label: 'Perempuan',
                  icon: Icons.female_rounded,
                  isSelected: _gender == 'female',
                  onTap: () => setState(() => _gender = 'female'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: SelarasTextField(
                  controller: _weightController,
                  label: 'Berat Badan (kg)',
                  hint: '65',
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SelarasTextField(
                  controller: _heightController,
                  label: 'Tinggi Badan (cm)',
                  hint: '170',
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          SelarasTextField(
            controller: _ageController,
            label: 'Usia (tahun)',
            hint: '25',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 32),

          ElevatedButton(
            onPressed: _nextPage,
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
  }

  // === Page 3: Tingkat Aktivitas ===
  Widget _buildActivityPage() {
    final activities = [
      {
        'value': 'sedentary',
        'label': 'Jarang Olahraga',
        'desc': 'Kerja kantoran, jarang gerak',
      },
      {
        'value': 'light',
        'label': 'Aktivitas Ringan',
        'desc': 'Olahraga 1-3x/minggu',
      },
      {
        'value': 'moderate',
        'label': 'Aktivitas Sedang',
        'desc': 'Olahraga 3-5x/minggu',
      },
      {
        'value': 'active',
        'label': 'Aktif',
        'desc': 'Olahraga 6-7x/minggu',
      },
      {
        'value': 'very_active',
        'label': 'Sangat Aktif',
        'desc': 'Atlet / kerja fisik berat',
      },
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          Text('Tingkat Aktivitas', style: AppTypography.h1),
          const SizedBox(height: 8),
          Text(
            'Seberapa aktif kamu sehari-hari?\nIni memengaruhi kebutuhan kalori harianmu.',
            style: AppTypography.bodyLarge.copyWith(color: AppColors.inkLight),
          ),
          const SizedBox(height: 24),
          ...activities.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ActivityOption(
                  label: a['label']!,
                  description: a['desc']!,
                  isSelected: _activityLevel == a['value'],
                  onTap: () => setState(() => _activityLevel = a['value']!),
                ),
              )),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _nextPage,
            child: const Text('Lanjut'),
          ),
        ],
      ),
    );
  }

  // === Page 4: Pemasukan ===
  Widget _buildIncomePage() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          Text('Pemasukan Bulanan', style: AppTypography.h1),
          const SizedBox(height: 8),
          Text(
            'Berapa pemasukan bulananmu?\nData ini untuk rekomendasi budget.',
            style: AppTypography.bodyLarge.copyWith(color: AppColors.inkLight),
          ),
          const SizedBox(height: 32),
          SelarasTextField(
            controller: _incomeController,
            label: 'Pemasukan per Bulan',
            hint: '5000000',
            prefixText: 'Rp ',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          Text(
            'Bisa diubah kapan saja di menu Profil.',
            style: AppTypography.caption,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: _isLoading ? null : _saveProfile,
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Mulai Selaras ✨'),
          ),
        ],
      ),
    );
  }
}

// === Supporting Widgets ===

class _GenderOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _GenderOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.tealLight : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(
            color: isSelected ? AppColors.teal : AppColors.divider,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected ? AppColors.teal : AppColors.inkLight,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTypography.bodyBold.copyWith(
                color: isSelected ? AppColors.teal : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityOption extends StatelessWidget {
  final String label;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _ActivityOption({
    required this.label,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.tealLight : AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          border: Border.all(
            color: isSelected ? AppColors.teal : AppColors.divider,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.teal : AppColors.inkLighter,
                  width: 2,
                ),
                color: isSelected ? AppColors.teal : Colors.transparent,
              ),
              child: isSelected
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTypography.bodyBold),
                  const SizedBox(height: 2),
                  Text(description, style: AppTypography.caption),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
