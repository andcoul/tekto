import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'tek.dart';

/// Opens [player] alone on the whole screen, with a button back.
Future<void> openFullVideo(BuildContext context, Widget Function(BuildContext) player) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Theme(
        data: AppTheme.dark,
        child: LightStatusBar(
          child: Scaffold(
            body: Stack(fit: StackFit.expand, children: [
              Builder(builder: player),
              SafeArea(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
                    child: RoundButton(
                      icon: TekIcons.xmark,
                      label: MaterialLocalizations.of(context).closeButtonTooltip,
                      onPhoto: true,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    ));
