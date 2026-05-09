import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ProfileHeader extends StatelessWidget {
  final String name;
  final String greeting;
  final String? profileImageUrl;
  final VoidCallback onLogout;

  const ProfileHeader({
    super.key,
    required this.name,
    this.greeting = 'أهلاً بك',
    this.profileImageUrl,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? AppTheme.darkSurface : Colors.white;
    final borderColor = isDark ? const Color(0xFF27314A) : Colors.white;
    final textPrimary = isDark ? AppTheme.darkInk : context.ink;
    final textSecondary = isDark ? AppTheme.darkMuted : context.muted;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: surface.withValues(alpha: isDark ? 0.96 : 0.90),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.04),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: profileImageUrl == null ? AppGradients.hero : null,
              image: profileImageUrl != null
                  ? DecorationImage(
                      image: NetworkImage(profileImageUrl!),
                      fit: BoxFit.cover,
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.18),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: profileImageUrl == null
                ? Icon(Icons.person_rounded, color: Colors.white)
                : null,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  greeting,
                  style: TextStyle(fontSize: 12, color: textSecondary),
                ),
                SizedBox(height: 2),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: textPrimary,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'تسجيل الخروج',
            icon: Icon(Icons.logout_rounded, color: AppTheme.danger),
            onPressed: onLogout,
          ),
        ],
      ),
    );
  }
}
