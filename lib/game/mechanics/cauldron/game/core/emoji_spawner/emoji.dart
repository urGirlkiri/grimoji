import 'package:flame/components.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flame_svg/flame_svg.dart';
import 'package:grimoji/config/emojis/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/index.dart';
import 'package:grimoji/game/mechanics/cauldron/game/core/merge_manager/merge_rules.dart';

class EmojiBody extends BodyComponent<CauldronGame> with ContactCallbacks {
  static const double vsize = 1.0;

  final double scaleFactor;
  final Vector2 initialPosition;
  final GameEmoji emoji;
  final Svg? svg;

  Vector2? _mergeDirection;
  double _mergeTimer = 0;
  double _bulletTimer = 0;

  bool isMerging = false;
  bool isDisposed = false;

  static const double _bulletDisableAfter = 1.0;
  static const double mergeDuration = 0.12;

  EmojiBody({
    required this.initialPosition,
    required this.emoji,
    this.scaleFactor = 1.0,
    this.svg,
  });

  void setMergeDirection(Vector2 direction) {
    _mergeDirection = direction.normalized();
    _mergeTimer = 0;
    isMerging = true;
  }

  @override
  bool get renderBody => false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    final svgInstance =
        svg ?? await Svg.load(emoji.svg.replaceAll('assets/', ''));

    add(
      SvgComponent(
        svg: svgInstance,
        size:Vector2.all(vsize * scaleFactor * 1.1),
        anchor: Anchor.center,
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (_mergeDirection != null) {
      _mergeTimer += dt;

      final progress = (_mergeTimer / mergeDuration).clamp(0.0, 1.0);
      final offset = _mergeDirection! * 18 * dt * (1 - progress);
      body.setTransform(body.position + offset, body.angle);
    }

    if (body.isBullet) {
      _bulletTimer += dt;
      if (_bulletTimer >= _bulletDisableAfter) {
        body.isBullet = false;
      }
    }
  }

  @override
  Body createBody() {
    final bodyDef = BodyDef(
      type: BodyType.dynamic,
      position: initialPosition,
      linearDamping: 0.8,
      angularDamping: 8,
      bullet: true,
    );

    final body = world.createBody(bodyDef);

    final List<Vector2> vertices = emoji.physicsVertices
        .map(
          (vertex) => Vector2(vertex.x * scaleFactor, vertex.y * scaleFactor),
        )
        .toList();

    if (vertices.length >= 3 && vertices.length <= 8) {
      final polygonShape = PolygonShape()..set(vertices);
      body.createFixture(FixtureDef(
        polygonShape,
        density: 0.9,
        friction: 1.0,
        restitution: 0.02,
      ));
    } else {
      final fallbackShape = CircleShape()..radius = 0.5 * scaleFactor;
      body.createFixture(
        FixtureDef(
          fallbackShape,
          density: 0.9,
          friction: 1.0,
          restitution: 0.02,
        ),
      );
    }

    body.userData = this;
    return body;
  }

  @override
  void beginContact(Object other, Contact contact) {
    super.beginContact(other, contact);

    if (!isMounted ||
        other is! EmojiBody ||
        !other.isMounted ||
        game.gameState.isGameOver) {
      return;
    }

    if (other.isMerging || isMerging) {
      return;
    }

    final merge = MergeRules.forPair(emoji, other.emoji);
    if (merge == null) return;

    if (identical(this, other)) return;
    if (other.emoji == emoji && other.body.position.x < body.position.x) {
      return;
    }

    game.mergeManager.request(this, other, merge);
  }

  @override
  void onRemove() {
    isDisposed = true;
    super.onRemove();
  }
}
