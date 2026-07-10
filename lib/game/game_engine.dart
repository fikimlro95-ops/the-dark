import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════
// Enum & Data
// ═══════════════════════════════════════════════════

/// Tipe unit yang bisa ditanam (termasuk skop untuk menghapus).
enum UnitType { shovel, sunflower, peashooter, wallnut, bolt, star, ice }

/// Biaya masing-masing unit (dalam sun).
const Map<UnitType, int> unitCosts = {
  UnitType.shovel: 0,
  UnitType.sunflower: 50,
  UnitType.peashooter: 100,
  UnitType.wallnut: 50,
  UnitType.bolt: 150,
  UnitType.star: 200,
  UnitType.ice: 125,
};

// ═══════════════════════════════════════════════════
// Main Game Class
// ═══════════════════════════════════════════════════

/// Game engine utama — 5 baris x 9 kolom grid strategy game.
class StrategyGame extends FlameGame with TapCallbacks {
  // Grid configuration
  static const int gridRows = 5;
  static const int gridCols = 9;

  // Margins (memberi ruang untuk HUD Flutter)
  static const double topMargin = 100.0;
  static const double leftMargin = 10.0;
  static const double rightMargin = 10.0;
  static const double bottomMargin = 10.0;

  // Cell dimensions (dihitung saat onLoad)
  late double cellWidth;
  late double cellHeight;
  late double gridOffsetX;
  late double gridOffsetY;

  // Track plants: key = "row,col"
  final Map<String, BasePlant> _plants = {};

  // ── Sun Economy ──
  /// Notifier agar Flutter HUD bisa listen ke perubahan sun count.
  final ValueNotifier<int> sunNotifier = ValueNotifier<int>(200);

  // ── Game Over ──
  /// Notifier agar Flutter HUD bisa listen ke status game over.
  final ValueNotifier<bool> gameOverNotifier = ValueNotifier<bool>(false);

  // ── Wave System ──
  /// Notifier agar Flutter HUD bisa listen ke wave saat ini.
  final ValueNotifier<int> waveNotifier = ValueNotifier<int>(1);
  /// Notifier agar Flutter HUD tahu progress wave (0.0 - 1.0).
  final ValueNotifier<double> waveProgressNotifier = ValueNotifier<double>(0.0);
  
  double _waveTimer = 0.0;
  static const double waveDuration = 45.0; // 45 detik per wave

  /// Unit yang sedang dipilih oleh pemain (di-set dari Flutter UI).
  UnitType? selectedUnit;

  // ── Zombie Spawner ──
  double _zombieSpawnTimer = 0.0;
  final Random _random = Random();

  @override
  Color backgroundColor() => const Color(0xFF1E2B1E);

  @override
  Future<void> onLoad() async {
    super.onLoad();

    final availableWidth = size.x - leftMargin - rightMargin;
    final availableHeight = size.y - topMargin - bottomMargin;

    cellWidth = availableWidth / gridCols;
    cellHeight = availableHeight / gridRows;
    gridOffsetX = leftMargin;
    gridOffsetY = topMargin;

    // Render grid
    add(GridRenderer(
      rows: gridRows,
      cols: gridCols,
      cellWidth: cellWidth,
      cellHeight: cellHeight,
      offsetX: gridOffsetX,
      offsetY: gridOffsetY,
    ));
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Jangan update jika game over
    if (gameOverNotifier.value) return;

    // ── Wave Logic ──
    _waveTimer += dt;
    if (_waveTimer >= waveDuration) {
      _waveTimer = 0.0;
      waveNotifier.value += 1;
    }
    waveProgressNotifier.value = (_waveTimer / waveDuration).clamp(0.0, 1.0);

    // ── Zombie Spawner ──
    // Spawn interval berkurang (semakin cepat) seiring naiknya wave
    // Base 6 detik, berkurang 0.5 detik tiap wave, minimal 2 detik
    final currentSpawnInterval = max(2.0, 6.0 - (waveNotifier.value * 0.5));
    _zombieSpawnTimer += dt;
    if (_zombieSpawnTimer >= currentSpawnInterval) {
      _zombieSpawnTimer = 0.0;
      _spawnZombie();
    }

    // ── Cek collision: Projectile vs Zombie ──
    _checkProjectileZombieCollisions();

    // ── Cek collision: Zombie vs Plant ──
    _checkZombiePlantCollisions(dt);

    // ── Cek game over: zombie melewati batas kiri grid ──
    _checkGameOver();
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);

    // Tidak bisa interact saat game over
    if (gameOverNotifier.value) return;

    // ── Cek apakah tap kena SunDrop (collect sun) ──
    final tapPos = event.localPosition;
    final sunDrops = children.whereType<SunDrop>().toList();
    for (final sun in sunDrops) {
      final dist = (sun.position - tapPos).length;
      if (dist < 25) {
        sunNotifier.value += sun.value;
        sun.removeFromParent();
        return;
      }
    }

    // ── Cek apakah unit sudah dipilih ──
    if (selectedUnit == null) return;

    // ── Cek apakah tap di dalam grid ──
    if (tapPos.x < gridOffsetX ||
        tapPos.x > gridOffsetX + (cellWidth * gridCols) ||
        tapPos.y < gridOffsetY ||
        tapPos.y > gridOffsetY + (cellHeight * gridRows)) {
      return;
    }

    final col = ((tapPos.x - gridOffsetX) / cellWidth).floor();
    final row = ((tapPos.y - gridOffsetY) / cellHeight).floor();
    if (row < 0 || row >= gridRows || col < 0 || col >= gridCols) return;

    final key = '$row,$col';

    // ── Jika menggunakan Skop (Shovel) ──
    if (selectedUnit == UnitType.shovel) {
      if (_plants.containsKey(key)) {
        final plant = _plants.remove(key)!;
        plant.removeFromParent();
        // Optional: beri partikel atau animasi hapus
      }
      return; // Selesai nyekop
    }

    // Cek apakah cell sudah terisi
    if (_plants.containsKey(key)) return;

    // Cek apakah cukup sun
    final cost = unitCosts[selectedUnit!] ?? 0;
    if (sunNotifier.value < cost) return;

    // Kurangi sun
    sunNotifier.value -= cost;

    // Spawn plant di tengah cell
    final plantX = gridOffsetX + (col * cellWidth) + (cellWidth / 2);
    final plantY = gridOffsetY + (row * cellHeight) + (cellHeight / 2);
    final plantSize = Vector2(cellWidth * 0.6, cellHeight * 0.6);

    final BasePlant plant;
    switch (selectedUnit!) {
      case UnitType.sunflower:
        plant = SunflowerPlant(
          position: Vector2(plantX, plantY),
          size: plantSize,
          game: this,
        );
      case UnitType.peashooter:
        plant = PeashooterPlant(
          position: Vector2(plantX, plantY),
          size: plantSize,
          row: row,
          game: this,
        );
      case UnitType.wallnut:
        plant = WallNutPlant(
          position: Vector2(plantX, plantY),
          size: plantSize,
        );
      case UnitType.bolt:
        plant = BoltPlant(
          position: Vector2(plantX, plantY),
          size: plantSize,
          row: row,
          game: this,
        );
      case UnitType.star:
        plant = StarPlant(
          position: Vector2(plantX, plantY),
          size: plantSize,
          row: row,
          game: this,
        );
      case UnitType.ice:
        plant = IcePlant(
          position: Vector2(plantX, plantY),
          size: plantSize,
          row: row,
          game: this,
        );
      case UnitType.shovel:
        return; // Tidak mungkin sampai sini, tapi untuk safe switch
    }

    _plants[key] = plant;
    add(plant);
  }

  /// Spawn zombie di ujung kanan, baris acak.
  void _spawnZombie() {
    final randomRow = _random.nextInt(gridRows);
    final zombieY = gridOffsetY + (randomRow * cellHeight) + (cellHeight / 2);
    final zombieX = size.x + 20;

    add(ZombieComponent(
      position: Vector2(zombieX, zombieY),
      size: Vector2(cellWidth * 0.5, cellHeight * 0.5),
      row: randomRow,
    ));
  }

  /// Cek collision antara projectiles dan zombies.
  void _checkProjectileZombieCollisions() {
    final projectiles = children.whereType<Projectile>().toList();
    final zombies = children.whereType<ZombieComponent>().toList();

    for (final proj in projectiles) {
      for (final zombie in zombies) {
        if (proj.row != zombie.row) continue;
        final dist = (proj.position - zombie.position).length;
        if (dist < cellWidth * 0.4) {
          zombie.takeDamage(proj.damage);
          if (proj.isIce) {
            zombie.applySlow();
          }
          proj.removeFromParent();
          break;
        }
      }
    }
  }

  /// Cek collision antara zombies dan plants.
  void _checkZombiePlantCollisions(double dt) {
    final zombies = children.whereType<ZombieComponent>().toList();

    for (final zombie in zombies) {
      bool isAttacking = false;

      for (final entry in _plants.entries) {
        final plant = entry.value;
        final dist = (zombie.position - plant.position).length;
        if (dist < cellWidth * 0.45) {
          // Zombie attacks plant
          isAttacking = true;
          zombie.isAttacking = true;
          plant.takeDamage(20 * dt); // 20 damage per second

          if (plant.hp <= 0) {
            plant.removeFromParent();
            _plants.remove(entry.key);
          }
          break;
        }
      }

      if (!isAttacking) {
        zombie.isAttacking = false;
      }
    }
  }

  /// Cek apakah ada zombie di baris tertentu (untuk plant targeting).
  bool hasZombieInRow(int row) {
    return children.whereType<ZombieComponent>().any((z) => z.row == row);
  }

  /// Tambah sun (dipanggil oleh SunflowerPlant).
  void addSunDrop(Vector2 position) {
    add(SunDrop(
      position: position + Vector2(0, -15),
      value: 25,
    ));
  }

  /// Cek apakah ada zombie yang melewati batas kiri grid → GAME OVER.
  void _checkGameOver() {
    final zombies = children.whereType<ZombieComponent>().toList();
    for (final zombie in zombies) {
      if (zombie.position.x < gridOffsetX) {
        gameOverNotifier.value = true;
        pauseEngine();
        return;
      }
    }
  }
}

// ═══════════════════════════════════════════════════
// Grid Renderer
// ═══════════════════════════════════════════════════

class GridRenderer extends Component {
  final int rows, cols;
  final double cellWidth, cellHeight, offsetX, offsetY;

  GridRenderer({
    required this.rows,
    required this.cols,
    required this.cellWidth,
    required this.cellHeight,
    required this.offsetX,
    required this.offsetY,
  });

  @override
  void render(Canvas canvas) {
    final fillPaint = Paint()
      ..color = const Color(0xFF69F0AE).withValues(alpha: 0.03)
      ..style = PaintingStyle.fill;

    // Checkerboard
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if ((r + c) % 2 == 0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                offsetX + c * cellWidth,
                offsetY + r * cellHeight,
                cellWidth,
                cellHeight,
              ),
              const Radius.circular(2),
            ),
            fillPaint,
          );
        }
      }
    }

    // Grid lines
    final linePaint = Paint()
      ..color = const Color(0xFF69F0AE).withValues(alpha: 0.15)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (int r = 0; r <= rows; r++) {
      final y = offsetY + r * cellHeight;
      canvas.drawLine(Offset(offsetX, y), Offset(offsetX + cols * cellWidth, y), linePaint);
    }
    for (int c = 0; c <= cols; c++) {
      final x = offsetX + c * cellWidth;
      canvas.drawLine(Offset(x, offsetY), Offset(x, offsetY + rows * cellHeight), linePaint);
    }

    // Outer border
    final borderPaint = Paint()
      ..color = const Color(0xFF69F0AE).withValues(alpha: 0.25)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawRect(
      Rect.fromLTWH(offsetX, offsetY, cols * cellWidth, rows * cellHeight),
      borderPaint,
    );
  }
}

// ═══════════════════════════════════════════════════
// Base Plant
// ═══════════════════════════════════════════════════

/// Base class untuk semua tanaman.
abstract class BasePlant extends RectangleComponent {
  double hp;
  final double maxHp;

  BasePlant({
    required super.position,
    required super.size,
    required super.paint,
    required this.maxHp,
  })  : hp = maxHp,
        super(anchor: Anchor.center);

  void takeDamage(double damage) {
    hp -= damage;
  }

  /// Render HP bar di atas plant.
  @override
  void render(Canvas canvas) {
    super.render(canvas);

    if (hp < maxHp) {
      final barWidth = size.x;
      const barHeight = 4.0;
      final hpRatio = (hp / maxHp).clamp(0.0, 1.0);

      // Background
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, -8, barWidth, barHeight),
          const Radius.circular(2),
        ),
        Paint()..color = Colors.black54,
      );

      // HP fill
      final hpColor = hpRatio > 0.5
          ? const Color(0xFF00E676)
          : hpRatio > 0.25
              ? const Color(0xFFFFD600)
              : const Color(0xFFEF5350);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, -8, barWidth * hpRatio, barHeight),
          const Radius.circular(2),
        ),
        Paint()..color = hpColor,
      );
    }
  }
}

// ═══════════════════════════════════════════════════
// Sunflower Plant — Menghasilkan Sun
// ═══════════════════════════════════════════════════

class SunflowerPlant extends BasePlant {
  final StrategyGame game;
  double _sunTimer = 0.0;
  static const double sunInterval = 5.0; // produce sun setiap 5 detik

  SunflowerPlant({
    required super.position,
    required super.size,
    required this.game,
  }) : super(
          paint: Paint()..color = const Color(0xFFFFD600),
          maxHp: 100,
        );

  @override
  void update(double dt) {
    super.update(dt);
    _sunTimer += dt;
    if (_sunTimer >= sunInterval) {
      _sunTimer = 0.0;
      game.addSunDrop(position.clone());
    }
  }

  @override
  Future<void> onLoad() async {
    super.onLoad();
    // Inner icon indicator
    add(RectangleComponent(
      size: Vector2(size.x * 0.5, size.y * 0.5),
      position: Vector2(size.x * 0.25, size.y * 0.25),
      paint: Paint()..color = const Color(0xFFFFF176).withValues(alpha: 0.6),
    ));
  }
}

// ═══════════════════════════════════════════════════
// Peashooter Plant — Menembak Kacang
// ═══════════════════════════════════════════════════

class PeashooterPlant extends BasePlant {
  final int row;
  final StrategyGame game;
  double _shootTimer = 0.0;
  static const double shootInterval = 2.0;

  PeashooterPlant({
    required super.position,
    required super.size,
    required this.row,
    required this.game,
  }) : super(
          paint: Paint()..color = const Color(0xFF00E676),
          maxHp: 100,
        );

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.hasZombieInRow(row)) return;

    _shootTimer += dt;
    if (_shootTimer >= shootInterval) {
      _shootTimer = 0.0;
      _shoot();
    }
  }

  void _shoot() {
    game.add(Projectile(
      position: position.clone() + Vector2(size.x * 0.4, 0),
      color: const Color(0xFF69F0AE),
      damage: 20,
      speed: 200,
      row: row,
    ));
  }

  @override
  Future<void> onLoad() async {
    super.onLoad();
    add(RectangleComponent(
      size: Vector2(size.x * 0.3, size.y * 0.3),
      position: Vector2(size.x * 0.55, size.y * 0.35),
      paint: Paint()..color = const Color(0xFF69F0AE).withValues(alpha: 0.8),
    ));
  }
}

// ═══════════════════════════════════════════════════
// Wall-Nut Plant — Pertahanan HP Tinggi
// ═══════════════════════════════════════════════════

class WallNutPlant extends BasePlant {
  WallNutPlant({
    required super.position,
    required super.size,
  }) : super(
          paint: Paint()..color = const Color(0xFF8D6E63),
          maxHp: 400,
        );

  @override
  Future<void> onLoad() async {
    super.onLoad();
    // Shield indicator
    final borderPaint = Paint()
      ..color = const Color(0xFFBCAAA4).withValues(alpha: 0.5)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;
    add(RectangleComponent(
      size: size.clone(),
      position: Vector2.zero(),
      paint: borderPaint,
    ));
  }
}

// ═══════════════════════════════════════════════════
// Bolt Plant — Tembakan Listrik (Damage Tinggi)
// ═══════════════════════════════════════════════════

class BoltPlant extends BasePlant {
  final int row;
  final StrategyGame game;
  double _shootTimer = 0.0;
  static const double shootInterval = 2.5;

  BoltPlant({
    required super.position,
    required super.size,
    required this.row,
    required this.game,
  }) : super(
          paint: Paint()..color = const Color(0xFF448AFF),
          maxHp: 80,
        );

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.hasZombieInRow(row)) return;

    _shootTimer += dt;
    if (_shootTimer >= shootInterval) {
      _shootTimer = 0.0;
      game.add(Projectile(
        position: position.clone() + Vector2(size.x * 0.4, 0),
        color: const Color(0xFF82B1FF),
        damage: 40,
        speed: 250,
        row: row,
      ));
    }
  }

  @override
  Future<void> onLoad() async {
    super.onLoad();
    add(RectangleComponent(
      size: Vector2(size.x * 0.2, size.y * 0.6),
      position: Vector2(size.x * 0.6, size.y * 0.2),
      paint: Paint()..color = const Color(0xFF82B1FF).withValues(alpha: 0.7),
    ));
  }
}

// ═══════════════════════════════════════════════════
// Star Plant — Tembakan Bintang
// ═══════════════════════════════════════════════════

class StarPlant extends BasePlant {
  final int row;
  final StrategyGame game;
  double _shootTimer = 0.0;
  static const double shootInterval = 1.5;

  StarPlant({
    required super.position,
    required super.size,
    required this.row,
    required this.game,
  }) : super(
          paint: Paint()..color = const Color(0xFFE040FB),
          maxHp: 80,
        );

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.hasZombieInRow(row)) return;

    _shootTimer += dt;
    if (_shootTimer >= shootInterval) {
      _shootTimer = 0.0;
      game.add(Projectile(
        position: position.clone() + Vector2(size.x * 0.4, 0),
        color: const Color(0xFFEA80FC),
        damage: 30,
        speed: 220,
        row: row,
      ));
    }
  }

  @override
  Future<void> onLoad() async {
    super.onLoad();
    add(RectangleComponent(
      size: Vector2(size.x * 0.35, size.y * 0.35),
      position: Vector2(size.x * 0.325, size.y * 0.325),
      paint: Paint()..color = const Color(0xFFEA80FC).withValues(alpha: 0.6),
    ));
  }
}

// ═══════════════════════════════════════════════════
// Ice Plant — Tembakan Es (Slow Effect)
// ═══════════════════════════════════════════════════

class IcePlant extends BasePlant {
  final int row;
  final StrategyGame game;
  double _shootTimer = 0.0;
  static const double shootInterval = 2.0;

  IcePlant({
    required super.position,
    required super.size,
    required this.row,
    required this.game,
  }) : super(
          paint: Paint()..color = const Color(0xFF4DD0E1),
          maxHp: 80,
        );

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.hasZombieInRow(row)) return;

    _shootTimer += dt;
    if (_shootTimer >= shootInterval) {
      _shootTimer = 0.0;
      game.add(Projectile(
        position: position.clone() + Vector2(size.x * 0.4, 0),
        color: const Color(0xFF80DEEA),
        damage: 15,
        speed: 180,
        row: row,
        isIce: true,
      ));
    }
  }

  @override
  Future<void> onLoad() async {
    super.onLoad();
    add(RectangleComponent(
      size: Vector2(size.x * 0.4, size.y * 0.25),
      position: Vector2(size.x * 0.3, size.y * 0.375),
      paint: Paint()..color = const Color(0xFF80DEEA).withValues(alpha: 0.6),
    ));
  }
}

// ═══════════════════════════════════════════════════
// Projectile — Peluru yang ditembakkan tanaman
// ═══════════════════════════════════════════════════

class Projectile extends CircleComponent {
  final double damage;
  final double speed;
  final int row;
  final bool isIce;

  Projectile({
    required super.position,
    required Color color,
    required this.damage,
    required this.speed,
    required this.row,
    this.isIce = false,
  }) : super(
          radius: 5,
          anchor: Anchor.center,
          paint: Paint()..color = color,
        );

  @override
  void update(double dt) {
    super.update(dt);
    position.x += speed * dt;

    // Hapus jika keluar layar kanan
    if (position.x > (findGame()?.size.x ?? 1000) + 20) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    // Glow effect
    canvas.drawCircle(
      Offset.zero,
      radius + 3,
      Paint()
        ..color = paint.color.withValues(alpha: 0.2)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }
}

// ═══════════════════════════════════════════════════
// Sun Drop — Collectible sun currency
// ═══════════════════════════════════════════════════

class SunDrop extends CircleComponent {
  final int value;
  double _lifetime = 0.0;
  static const double maxLifetime = 8.0; // hilang setelah 8 detik

  // Float animation
  double _floatTimer = 0.0;
  late final double _startY;

  SunDrop({
    required super.position,
    this.value = 25,
  }) : super(
          radius: 12,
          anchor: Anchor.center,
          paint: Paint()..color = const Color(0xFFFFD600),
        );

  @override
  Future<void> onLoad() async {
    super.onLoad();
    _startY = position.y;
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Float animation (naik turun)
    _floatTimer += dt * 2;
    position.y = _startY + sin(_floatTimer) * 5;

    // Lifetime
    _lifetime += dt;
    if (_lifetime >= maxLifetime) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    // Outer glow
    canvas.drawCircle(
      Offset.zero,
      radius + 6,
      Paint()
        ..color = const Color(0xFFFFD600).withValues(alpha: 0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Main circle
    super.render(canvas);

    // Inner highlight
    canvas.drawCircle(
      const Offset(-2, -2),
      radius * 0.5,
      Paint()..color = const Color(0xFFFFF176).withValues(alpha: 0.7),
    );
  }
}

// ═══════════════════════════════════════════════════
// Zombie Component — Musuh bergerak kiri
// ═══════════════════════════════════════════════════

class ZombieComponent extends RectangleComponent {
  // Kecepatan dan HP dikurangi agar tidak terlalu agresif
  static const double baseMoveSpeed = 20.0; 
  static const double maxHp = 80.0;

  final int row;
  double hp = maxHp;
  bool isAttacking = false;

  // Slow effect
  double _slowTimer = 0.0;
  bool _isSlowed = false;

  ZombieComponent({
    required super.position,
    required super.size,
    required this.row,
  }) : super(
          anchor: Anchor.center,
          paint: Paint()..color = const Color(0xFFEF5350),
        );

  @override
  Future<void> onLoad() async {
    super.onLoad();
    // Eye indicator
    add(RectangleComponent(
      size: Vector2(size.x * 0.2, size.y * 0.2),
      position: Vector2(size.x * 0.15, size.y * 0.25),
      paint: Paint()..color = const Color(0xFFFFCDD2),
    ));
    add(RectangleComponent(
      size: Vector2(size.x * 0.2, size.y * 0.2),
      position: Vector2(size.x * 0.15, size.y * 0.55),
      paint: Paint()..color = const Color(0xFFFFCDD2),
    ));
  }

  void takeDamage(double damage) {
    hp -= damage;
    if (hp <= 0) {
      removeFromParent();
    }
  }

  void applySlow() {
    _isSlowed = true;
    _slowTimer = 3.0; // slow selama 3 detik
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Slow timer
    if (_isSlowed) {
      _slowTimer -= dt;
      if (_slowTimer <= 0) {
        _isSlowed = false;
      }
    }

    // Jangan bergerak kalau sedang menyerang plant
    if (isAttacking) return;

    // Bergerak ke kiri
    final speed = _isSlowed ? baseMoveSpeed * 0.4 : baseMoveSpeed;
    position.x -= speed * dt;

    // Game over akan ditangani oleh _checkGameOver() di StrategyGame
    // Zombie TIDAK di-remove saat keluar kiri — itu artinya kalah
  }

  @override
  void render(Canvas canvas) {
    // Warna berubah jika slowed
    if (_isSlowed) {
      paint.color = const Color(0xFF4DD0E1).withValues(alpha: 0.8);
    } else {
      paint.color = const Color(0xFFEF5350);
    }

    super.render(canvas);

    // HP bar
    final barWidth = size.x;
    const barHeight = 3.0;
    final hpRatio = (hp / maxHp).clamp(0.0, 1.0);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, -6, barWidth, barHeight),
        const Radius.circular(2),
      ),
      Paint()..color = Colors.black54,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, -6, barWidth * hpRatio, barHeight),
        const Radius.circular(2),
      ),
      Paint()
        ..color = hpRatio > 0.5
            ? const Color(0xFFEF5350)
            : const Color(0xFFFF8A80),
    );
  }
}
