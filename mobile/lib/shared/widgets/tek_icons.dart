import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'look.dart';

/// Every icon of the app, with square corners like the rest of the design. The ones the design drew
/// itself are replaced by its own drawing when shown with [TekIcon].
abstract final class TekIcons {
  static const add = Icons.add_sharp;
  static const arrow2Circlepath = Icons.sync_sharp;
  static const arrow2Squarepath = Icons.swap_horiz_sharp;
  static const arrowCounterclockwise = Icons.replay_sharp;
  static const arrowDown = Icons.arrow_downward_sharp;
  static const arrowDownCircle = Icons.arrow_circle_down_sharp;
  static const arrowDownDoc = Icons.file_download_sharp;
  static const arrowDownRightArrowUpLeft = Icons.close_fullscreen_sharp;
  static const arrowDownToLine = Icons.vertical_align_bottom_sharp;
  static const arrowLeftRight = Icons.compare_arrows_sharp;
  static const arrowRightArrowLeft = Icons.compare_arrows_sharp;
  static const arrowRightCircleFill = Icons.arrow_circle_right_sharp;
  static const arrowUp = Icons.arrow_upward_sharp;
  static const arrowUpArrowDown = Icons.swap_vert_sharp;
  static const arrowUpLeftArrowDownRight = Icons.open_in_full_sharp;
  static const back = Icons.chevron_left_sharp;
  static const bandage = Icons.healing_sharp;
  static const boltFill = Icons.bolt_sharp;
  static const calendar = Icons.calendar_today_sharp;
  static const camera = Icons.photo_camera_outlined;
  static const cameraFill = Icons.photo_camera_sharp;
  static const captionsBubble = Icons.closed_caption_outlined;
  static const captionsBubbleFill = Icons.closed_caption_sharp;
  static const chartBar = Icons.bar_chart_sharp;
  static const chatBubble = Icons.chat_bubble_outline_sharp;
  static const chatBubbleFill = Icons.chat_bubble_sharp;
  static const checkmark = Icons.check_sharp;
  static const checkmarkAlt = Icons.check_sharp;
  static const checkmarkCircleFill = Icons.check_box_sharp;
  static const chevronForward = Icons.chevron_right_sharp;
  static const chevronLeft = Icons.chevron_left_sharp;
  static const chevronRight = Icons.chevron_right_sharp;
  static const circle = Icons.check_box_outline_blank_sharp;
  static const circleFill = Icons.square_sharp;
  static const circleGridHex = Icons.workspaces_sharp;
  static const clock = Icons.schedule_sharp;
  static const creditcard = Icons.credit_card_sharp;
  static const devicePhonePortrait = Icons.smartphone_sharp;
  static const docText = Icons.description_sharp;
  static const exclamationmarkCircle = Icons.error_outline_sharp;
  static const flameFill = Icons.local_fire_department_sharp;
  static const gauge = Icons.speed_sharp;
  static const gear = Icons.settings_sharp;
  static const globe = Icons.language_sharp;
  static const graphSquare = Icons.insights_sharp;
  static const handThumbsdown = Icons.thumb_down_outlined;
  static const handThumbsdownFill = Icons.thumb_down_sharp;
  static const handThumbsup = Icons.thumb_up_outlined;
  static const handThumbsupFill = Icons.thumb_up_sharp;
  static const heart = Icons.favorite_border_sharp;
  static const heartCircle = Icons.monitor_heart_sharp;
  static const infoCircle = Icons.info_outline_sharp;
  static const link = Icons.link_sharp;
  static const listBullet = Icons.format_list_bulleted_sharp;
  static const lock = Icons.lock_outline_sharp;
  static const lockFill = Icons.lock_sharp;
  static const minus = Icons.remove_sharp;
  static const moon = Icons.dark_mode_sharp;
  static const person = Icons.person_outline_sharp;
  static const person2 = Icons.group_outlined;
  static const person2Fill = Icons.group_sharp;
  static const personAdd = Icons.person_add_sharp;
  static const personCropCircle = Icons.person_outline_sharp;
  static const personCropCircleFill = Icons.person_sharp;
  static const photo = Icons.photo_sharp;
  static const photoOnRectangle = Icons.photo_library_sharp;
  static const playCircleFill = Icons.play_arrow_sharp;
  static const playFill = Icons.play_arrow_sharp;
  static const playRectangle = Icons.smart_display_sharp;
  static const plus = Icons.add_sharp;
  static const plusCircleFill = Icons.add_box_sharp;
  static const questionCircle = Icons.help_outline_sharp;
  static const rosette = Icons.military_tech_sharp;
  static const search = Icons.search_sharp;
  static const share = Icons.ios_share_sharp;
  static const sliderHorizontal3 = Icons.tune_sharp;
  static const squareArrowRight = Icons.logout_sharp;
  static const squareArrowUp = Icons.ios_share_sharp;
  static const squareGrid2x2 = Icons.grid_view_sharp;
  static const squarePencil = Icons.edit_sharp;
  static const squareStack = Icons.layers_sharp;
  static const starFill = Icons.star_sharp;
  static const sunMax = Icons.light_mode_sharp;
  static const switchCamera = Icons.cameraswitch_sharp;
  static const timer = Icons.timer_sharp;
  static const trash = Icons.delete_outline_sharp;
  static const videocam = Icons.videocam_sharp;
  static const wifiSlash = Icons.wifi_off_sharp;
  static const xmark = Icons.close_sharp;
  static const xmarkCircle = Icons.cancel_outlined;
  static const xmarkCircleFill = Icons.cancel_sharp;
}

final _drawn = <IconData, LookIcon>{
  TekIcons.add: LookIcons.plus,
  TekIcons.arrowDownToLine: LookIcons.download,
  TekIcons.arrowUp: LookIcons.send,
  TekIcons.back: LookIcons.back,
  TekIcons.camera: LookIcons.camera,
  TekIcons.cameraFill: LookIcons.camera,
  TekIcons.chartBar: LookIcons.progress,
  TekIcons.chatBubble: LookIcons.coach,
  TekIcons.chatBubbleFill: LookIcons.coachOn,
  TekIcons.checkmark: LookIcons.done,
  TekIcons.chevronForward: LookIcons.forward,
  TekIcons.lock: LookIcons.lock,
  TekIcons.lockFill: LookIcons.lock,
  TekIcons.minus: LookIcons.minus,
  TekIcons.person: LookIcons.person,
  TekIcons.playFill: LookIcons.play,
  TekIcons.search: LookIcons.search,
  TekIcons.squareGrid2x2: LookIcons.grid,
  TekIcons.xmark: LookIcons.close,
};

/// An icon of the app: the design's own drawing when there is one.
class TekIcon extends Icon {
  const TekIcon(super.icon, {super.key, super.size, super.color, super.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final drawing = _drawn[icon];
    if (drawing == null) return super.build(context);
    final theme = IconTheme.of(context), s = size ?? theme.size ?? 24;
    return Semantics(
      label: semanticLabel,
      child: SizedBox.square(
        dimension: s,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            // The drawings fill their box, unlike the font icons, so they are shown a little smaller.
            child: LookGlyph(drawing,
                size: s * .92 * (drawing.w < drawing.h ? drawing.w / drawing.h : 1),
                color: color ?? theme.color ?? context.c.text),
          ),
        ),
      ),
    );
  }
}
