import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/ui_helpers.dart';
import '../models/user.dart';

class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    super.key,
    required this.member,
    this.size = 44,
    this.showBadge = false,
  });

  final MemberProfile member;
  final double size;
  final bool showBadge;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: size,
      width: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: size,
            width: size,
            decoration: BoxDecoration(
              gradient: AppColors.brandGradient,
              shape: BoxShape.circle,
              border: Border.all(color: alpha(Colors.white, 0.75), width: 2),
            ),
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            child: member.avatarUrl.isEmpty
                ? Text(
                    member.initials,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: size * 0.34,
                    ),
                  )
                : ClipOval(
                    child: Image.network(
                      member.avatarUrl,
                      height: size,
                      width: size,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Text(
                        member.initials,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: size * 0.34,
                        ),
                      ),
                    ),
                  ),
          ),
          if (showBadge)
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Text(member.badge.emoji, style: const TextStyle(fontSize: 11)),
              ),
            ),
        ],
      ),
    );
  }
}

class CompanyAvatar extends StatelessWidget {
  const CompanyAvatar({super.key, required this.company, this.size = 44});

  final CompanyProfile company;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: alpha(AppColors.orange, 0.14),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      child: company.logoUrl.isEmpty
          ? Text(
              company.initials,
              style: TextStyle(
                color: AppColors.orangeDark,
                fontWeight: FontWeight.w900,
                fontSize: size * 0.32,
              ),
            )
          : ClipRRect(
              borderRadius: BorderRadius.circular(size * 0.28),
              child: Image.network(
                company.logoUrl,
                height: size,
                width: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(
                  company.initials,
                  style: TextStyle(
                    color: AppColors.orangeDark,
                    fontWeight: FontWeight.w900,
                    fontSize: size * 0.32,
                  ),
                ),
              ),
            ),
    );
  }
}

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 34, this.onDark = false});

  final double height;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/logo.png',
      height: height * 2.4,
      fit: BoxFit.contain,
    );
  }
}
