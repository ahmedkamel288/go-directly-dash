import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/theme.dart';
import '../../core/localization/app_localizations.dart';

// ─── Language Toggle ─────────────────────────────────────────────────────────

class AppLanguageToggle extends ConsumerWidget {
  final bool isLight;
  const AppLanguageToggle({super.key, this.isLight = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAr = context.isArabic;
    return GestureDetector(
      onTap: () => ref.read(localeProvider.notifier).toggle(),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s1_5),
        decoration: BoxDecoration(
          color: isLight ? AppColors.glassWhite25 : AppColors.navy.withAlpha(40),
          borderRadius: AppDimens.bRadiusFull,
          border: Border.all(
            color: isLight ? AppColors.glassBorderLight : AppColors.lavender.withAlpha(80),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _LangChip(label: 'AR', active: isAr, light: isLight),
            SizedBox(width: AppDimens.s1),
            _LangChip(label: 'EN', active: !isAr, light: isLight),
          ],
        ),
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  final String label;
  final bool active;
  final bool light;
  const _LangChip({required this.label, required this.active, required this.light});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppDimens.durationFast,
      padding: EdgeInsets.symmetric(horizontal: AppDimens.s2, vertical: AppDimens.s0_5),
      decoration: BoxDecoration(
        color: active ? AppColors.coral : Colors.transparent,
        borderRadius: AppDimens.bRadiusFull,
      ),
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: active
              ? AppColors.white
              : (light ? AppColors.white.withAlpha(160) : AppColors.grey600),
          fontWeight: active ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
    );
  }
}

// ─── Glass Card ──────────────────────────────────────────────────────────────

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final Color? bgColor;
  final double blur;
  final bool darkMode;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
    this.bgColor,
    this.blur = 20,
    this.darkMode = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final br = borderRadius ?? AppDimens.bRadius2xl;
    final bg = bgColor ?? (darkMode ? AppColors.glassNavy35 : AppColors.glassWhite25);
    final border = darkMode
        ? AppColors.lavender.withAlpha(40)
        : AppColors.white.withAlpha(100);

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: br,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: br,
              border: Border.all(color: border, width: 1.r),
              boxShadow: AppColors.shadowGlass,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// ─── Gradient Background with Orbs ───────────────────────────────────────────

class AppGradientBg extends StatelessWidget {
  final Widget child;
  final bool addOrbs;
  final List<Color>? colors;

  const AppGradientBg({
    super.key,
    required this.child,
    this.addOrbs = true,
    this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors ?? AppColors.gradientHero,
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
        if (addOrbs) ...[
          Positioned(
            top: -80, right: -60,
            child: _GlowOrb(color: AppColors.coral.withAlpha(38), size: 240),
          ),
          Positioned(
            bottom: -80, left: -60,
            child: _GlowOrb(color: AppColors.lavender.withAlpha(50), size: 280),
          ),
          Positioned(
            top: size.height * 0.35,
            left: size.width * 0.2,
            child: _GlowOrb(color: AppColors.white.withAlpha(12), size: 180),
          ),
        ],
        child,
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final Color color;
  final double size;
  const _GlowOrb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

// ─── Star Rating ─────────────────────────────────────────────────────────────

class StarRating extends StatelessWidget {
  final double rating;
  final double size;
  final bool showValue;
  final Color? color;

  const StarRating({
    super.key,
    required this.rating,
    this.size = 14,
    this.showValue = true,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, color: color ?? AppColors.star, size: size + 2),
        if (showValue) ...[
          SizedBox(width: AppDimens.s0_5),
          Text(
            rating.toStringAsFixed(1),
            style: AppTextStyles.labelMd.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
              fontSize: size,
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Stat Badge ──────────────────────────────────────────────────────────────

class StatBadge extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color? color;

  const StatBadge({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.coral;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppDimens.s3, vertical: AppDimens.s2),
      decoration: BoxDecoration(
        color: c.withAlpha(20),
        borderRadius: AppDimens.bRadiusLg,
        border: Border.all(color: c.withAlpha(50)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: c, size: AppDimens.iconSm),
          SizedBox(height: AppDimens.s0_5),
          Text(value, style: AppTextStyles.labelMd.copyWith(color: c, fontWeight: FontWeight.w700)),
          Text(
            label,
            style: AppTextStyles.bodyXs.copyWith(color: AppColors.grey600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─── Go Back Button ──────────────────────────────────────────────────────────

class GoBackButton extends StatelessWidget {
  final Color? color;
  final VoidCallback? onTap;

  const GoBackButton({super.key, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      child: Container(
        width: 38.r, height: 38.r,
        decoration: BoxDecoration(
          color: AppColors.glassWhite25,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.glassBorderLight),
          boxShadow: AppColors.shadowSm,
        ),
        child: Icon(
          context.isArabic
              ? Icons.arrow_forward_ios_rounded
              : Icons.arrow_back_ios_rounded,
          color: color ?? AppColors.white,
          size: AppDimens.iconSm,
        ),
      ),
    );
  }
}

// ─── Shimmer Box (Loading skeleton) ──────────────────────────────────────────

class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? borderRadius;

  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius,
  });

  const ShimmerBox.full({
    super.key,
    required this.height,
    this.borderRadius,
  }) : width = double.infinity;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _anim = Tween<double>(begin: -1, end: 2).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius ?? AppDimens.bRadiusMd,
          gradient: LinearGradient(
            stops: [
              (_anim.value - 0.5).clamp(0.0, 1.0),
              _anim.value.clamp(0.0, 1.0),
              (_anim.value + 0.5).clamp(0.0, 1.0),
            ],
            colors: const [
              Color(0xFFE4EAF5),
              Color(0xFFF0F4FC),
              Color(0xFFE4EAF5),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Primary Button ──────────────────────────────────────────────────────────

class AppPrimaryButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double? width;
  final double? height;

  const AppPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.width,
    this.height,
  });

  @override
  State<AppPrimaryButton> createState() => _AppPrimaryButtonState();
}

class _AppPrimaryButtonState extends State<AppPrimaryButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(begin: 1, end: 0.96).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    final enabled = widget.onPressed != null && !widget.isLoading;

    return ScaleTransition(
      scale: _scale,
      child: GestureDetector(
        onTapDown: enabled ? (_) => _ctrl.forward() : null,
        onTapUp: enabled
            ? (_) {
                _ctrl.reverse();
                widget.onPressed?.call();
              }
            : null,
        onTapCancel: () => _ctrl.reverse(),
        child: Opacity(
          opacity: enabled ? 1.0 : AppDimens.opacityDisabled,
          child: Container(
            width: widget.width ?? double.infinity,
            height: widget.height ?? AppDimens.btnHeightMd,
            decoration: BoxDecoration(
              gradient: enabled
                  ? const LinearGradient(
                      colors: [Color(0xFFE8573A), Color(0xFFF07A60)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: enabled ? null : AppColors.grey200,
              borderRadius: AppDimens.bRadiusFull,
              boxShadow: enabled ? AppColors.shadowCoral : null,
            ),
            child: widget.isLoading
                ? Center(
                    child: SizedBox(
                      width: AppDimens.s5, height: AppDimens.s5,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (widget.icon != null) ...[
                        Icon(widget.icon, color: Colors.white, size: AppDimens.iconSm),
                        SizedBox(width: AppDimens.s2),
                      ],
                      Text(
                        widget.label,
                        style: (isAr ? AppTextStyles.arBtnMd : AppTextStyles.btnMd)
                            .copyWith(color: Colors.white),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

// ─── Section Title ────────────────────────────────────────────────────────────

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action;
  final bool light;

  const SectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = context.isArabic;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.h3.copyWith(
                  color: light ? AppColors.white : AppColors.navy,
                  fontFamily: isAr ? AppTextStyles.fontCairo : null,
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: AppDimens.s1),
                Text(
                  subtitle!,
                  style: AppTextStyles.bodySm.copyWith(
                    color: light ? AppColors.white.withAlpha(180) : AppColors.grey600,
                    fontFamily: isAr ? AppTextStyles.fontCairo : null,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

// ─── KPI Card (Admin) ─────────────────────────────────────────────────────────

class KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String change;
  final IconData icon;
  final Color color;
  final bool positive;

  const KpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.change,
    required this.icon,
    required this.color,
    this.positive = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppDimens.s4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: AppDimens.bRadius2xl,
        boxShadow: AppColors.shadowSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: AppDimens.avatarSm, height: AppDimens.avatarSm,
                decoration: BoxDecoration(
                  color: color.withAlpha(20),
                  borderRadius: AppDimens.bRadiusLg,
                ),
                child: Icon(icon, color: color, size: AppDimens.iconSm),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: AppDimens.s2, vertical: AppDimens.s1),
                decoration: BoxDecoration(
                  color: positive
                      ? AppColors.success.withAlpha(20)
                      : AppColors.error.withAlpha(20),
                  borderRadius: AppDimens.bRadiusFull,
                ),
                child: Text(
                  change,
                  style: AppTextStyles.caption.copyWith(
                    color: positive ? AppColors.success : AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: AppDimens.s3),
          Text(value, style: AppTextStyles.statMd.copyWith(color: AppColors.navy)),
          SizedBox(height: AppDimens.s0_5),
          Text(title, style: AppTextStyles.bodyXs.copyWith(color: AppColors.grey600)),
        ],
      ),
    );
  }
}
