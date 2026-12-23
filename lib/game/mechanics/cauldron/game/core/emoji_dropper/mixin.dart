import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/emoji_dropper/index.dart';

mixin DropInput
    on Forge2DGame, TapCallbacks, PointerMoveCallbacks, DragCallbacks {
  EmojiDropper get dropper;

  @override
  void onPointerMove(PointerMoveEvent event) {
    dropper.aim(event.canvasPosition);
    super.onPointerMove(event);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    dropper.aim(event.canvasEndPosition);
    super.onDragUpdate(event);
  }

  @override
  void onTapDown(TapDownEvent event) {
    dropper.press(event.canvasPosition);
    super.onTapDown(event);
  }

  @override
  void onDragStart(DragStartEvent event) {
    dropper.press(event.canvasPosition);
    super.onDragStart(event);
  }

  @override
  void onTapUp(TapUpEvent event) {
    dropper.release(event.canvasPosition);
    super.onTapUp(event);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    dropper.release(null);
    super.onDragEnd(event);
  }

  @override
  void onTapCancel(TapCancelEvent event) {
    dropper.cancel();
    super.onTapCancel(event);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    dropper.cancel();
    super.onDragCancel(event);
  }
}
