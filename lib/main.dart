import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/collisions.dart';
import 'package:flutter/material.dart';
import 'dart:math';

void main() {
  runApp(
    GameWidget(
      game: RocketGame(),
    ),
  );
}

enum GameState { playing, gameOver }

class RocketGame extends FlameGame with TapCallbacks, HasCollisionDetection {
  late Rocket rocket;
  GameState gameState = GameState.playing;
  int score = 0;
  late TextComponent scoreText;
  late TextComponent gameOverText;
  late TextComponent retryText;
  late TimerComponent obstacleTimer;
  late TimerComponent starTimer;
  final Random random = Random();

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    rocket = Rocket()
      ..position = size / 2;
    add(rocket);

    scoreText = TextComponent(
      text: 'Score: 0',
      position: Vector2(10, 10),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
        ),
      ),
    );
    add(scoreText);

    gameOverText = TextComponent(
      text: 'GAME OVER',
      anchor: Anchor.center,
      position: size / 2,
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.red,
          fontSize: 48,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    retryText = TextComponent(
      text: 'TAP TO RETRY',
      anchor: Anchor.center,
      position: Vector2(size.x / 2, size.y / 2 + 60),
      textRenderer: TextPaint(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
        ),
      ),
    );
    add(gameOverText);
    add(retryText);
    gameOverText.position = Vector2(-1000, -1000);
    retryText.position = Vector2(-1000, -1000);

    obstacleTimer = TimerComponent(
      period: 2,
      repeat: true,
      onTick: () {
        if (gameState == GameState.playing) {
          final y = random.nextDouble() * (size.y - 150);
          add(Obstacle(Vector2(size.x, y)));
        }
      },
    );
    add(obstacleTimer);

    starTimer = TimerComponent(
      period: 0.2,
      repeat: true,
      onTick: () {
        if (gameState == GameState.playing) {
          add(
            Star(
              position: Vector2(size.x, random.nextDouble() * size.y),
              speed: 50 + random.nextDouble() * 100,
              radius: 1 + random.nextDouble() * 2,
            ),
          );
        }
      },
    );
    add(starTimer);
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (gameState == GameState.playing) {
      score += (dt * 60).toInt();
      scoreText.text = 'Score: $score';
    }
  }

  Future<void> resetGame() async {
    pauseEngine();
    removeAll(children.whereType<Obstacle>().toList());
    score = 0;
    gameState = GameState.playing;
    gameOverText.position = Vector2(-1000, -1000);
    retryText.position = Vector2(-1000, -1000);
    rocket.position = size / 2;
    rocket.velocity = Vector2.zero();
    resumeEngine();
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (gameState == GameState.gameOver) {
      resetGame();
    } else {
      rocket.flyUp();
    }
  }
}

class Obstacle extends RectangleComponent with CollisionCallbacks {
  final double speed = 200;

  Obstacle(Vector2 position)
      : super(
          size: Vector2(40, 120),
          position: position,
          paint: Paint()..color = Colors.red,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);

    position.x -= speed * dt;

    if (position.x + size.x < 0) {
      removeFromParent();
    }
  }
}

class Star extends CircleComponent {
  final double speed;

  Star({
    required Vector2 position,
    required this.speed,
    required double radius,
  }) : super(
          position: position,
          radius: radius,
          paint: Paint()..color = Colors.white.withOpacity(0.8),
        ) {
    priority = -10;
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.x -= speed * dt;
    if (position.x < -radius) {
      removeFromParent();
    }
  }
}

class Rocket extends SpriteComponent with CollisionCallbacks {
  Vector2 velocity = Vector2.zero();
  final double gravity = 800;

  Rocket()
      : super(
          size: Vector2(72, 44),
          anchor: Anchor.center,
        );

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    sprite = await Sprite.load('rocket.png');
    add(
      RectangleHitbox(
        size: Vector2(size.x * 0.7, size.y * 0.7),
        anchor: Anchor.center,
      ),
    );
  }

  @override
  void update(double dt) {
    super.update(dt);

    velocity.y += gravity * dt;
    // tilt rocket based on vertical speed
    angle = (velocity.y / 600).clamp(-0.5, 0.5);
    position += velocity * dt;

// top boundary
if (position.y < 0) {
  position.y = 0;
  velocity.y = 0;
}
final gameRef = parent as RocketGame;
if (position.y + size.y >= gameRef.size.y) {
  position.y = gameRef.size.y - size.y;
  if (gameRef.gameState == GameState.playing) {
    gameRef.gameState = GameState.gameOver;
    gameRef.pauseEngine();
    gameRef.gameOverText.position = gameRef.size / 2;
    gameRef.retryText.position = Vector2(gameRef.size.x / 2, gameRef.size.y / 2 + 60);
  }
}
  }

  void flyUp() {
    velocity.y = -350;
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    if (other is Obstacle) {
      final gameRef = parent as RocketGame;
      if (gameRef.gameState == GameState.playing) {
        gameRef.gameState = GameState.gameOver;
        gameRef.pauseEngine();
        gameRef.gameOverText.position = gameRef.size / 2;
        gameRef.retryText.position = Vector2(gameRef.size.x / 2, gameRef.size.y / 2 + 60);
      }
    }
  }
}