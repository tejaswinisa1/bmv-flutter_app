import 'package:flutter/material.dart';
import '../models/family_member_model.dart';
import '../theme/app_theme.dart';

const List<Color> _avatarColors = [
  Color(0xFF1A6B72),
  Color(0xFF5B6AF0),
  Color(0xFF2E9E5B),
  Color(0xFFD94040),
  Color(0xFFE8952B),
  Color(0xFF8B5CF6),
];

class FamilyAvatar extends StatelessWidget {
  final FamilyMemberModel member;
  final double size;
  final bool showLabel;

  const FamilyAvatar({
    super.key,
    required this.member,
    this.size = 44,
    this.showLabel = false,
  });

  Color _colorFor(String id) {
    final idx = id.codeUnits.fold(0, (a, b) => a + b) % _avatarColors.length;
    return _avatarColors[idx];
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(member.id);
    final avatar = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        shape: BoxShape.circle,
        border: Border.all(color: color.withOpacity(0.3), width: 1.5),
      ),
      child: Center(
        child: Text(
          member.initials,
          style: TextStyle(
            fontSize: size * 0.35,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );

    if (!showLabel) return avatar;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        const SizedBox(height: 4),
        Text(
          member.name.split(' ').first,
          style: AppTextStyles.labelSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
