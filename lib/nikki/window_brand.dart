import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';

class NikkiWindowBrand extends StatelessWidget {
  const NikkiWindowBrand({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Container(
            width: 19,
            height: 19,
            padding: const EdgeInsets.all(1),
            decoration: ShapeDecoration(
              shape: AppShape.circle.copyWith(
                side: BorderSide(color: palette.champagne, width: 0.9),
              ),
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/icon.png',
                fit: BoxFit.cover,
                cacheWidth: 48,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
          Text(
            appName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyle.caption1
                .of(context, emphasized: true)
                .copyWith(color: palette.inkPrimary, letterSpacing: 0.2),
          ),
        ],
      ),
    );
  }
}
