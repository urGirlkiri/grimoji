import 'package:material_ui/material_ui.dart';
import 'package:grimoji/game/theme/palette.dart';
import 'package:grimoji/utils/context_data.dart';
import 'package:grimoji/widgets/custom/animated_button.dart';

class ResourcePill extends StatelessWidget {
  final String iconPath;
  final String value;
  final VoidCallback onTap;
  final bool expanded;

  const ResourcePill({
    super.key,
    required this.iconPath,
    required this.value,
    required this.onTap,
    this.expanded = true,
  });

  @override
  Widget build(BuildContext context) {
    
    final scale = context.globalScale;

    final Widget pill = AnimatedButton(
      onTap: onTap,
      child: SizedBox(
        height: 55 * scale,
        child: Stack(
          alignment: Alignment.centerLeft,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 18 * scale,
              right: 0,
              child: Container(
                height: 28 * scale,
                decoration: BoxDecoration(
                  color: palette.slate,
                  borderRadius: BorderRadius.circular(14 * scale),
                  border: Border.all(
                    color: palette.slate.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: palette.voidBlack,
                      offset: Offset(0, 3 * scale),
                      blurRadius: 0,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                padding: EdgeInsets.only(left: 20 * scale, right: 2 * scale),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Text(
                    value,
                    style: context.theme.textTheme.titleMedium!.copyWith(
                      color: palette.twilight,
                      letterSpacing: 0.5,
                      height: 0
                    ),
                    maxLines: 1,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              child: Image.asset(
                iconPath,
                width: 38 * scale,
                height: 38 * scale,
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      ),
    );

    return expanded ? Expanded(child: pill) : pill;
  }
}
