import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:three_js/three_js.dart' as three;

class FootballSceneData {
  final Offset ball;
  final double ballHeight;
  final List<Offset> homePlayers;
  final List<Offset> awayPlayers;
  final int homeKeeperIndex;
  final int awayKeeperIndex;
  final double homeKeeperDive;
  final double awayKeeperDive;
  final double cameraZoom;
  final int homeColor;
  final int awayColor;
  const FootballSceneData(
      {required this.ball,
      this.ballHeight = .22,
      required this.homePlayers,
      required this.awayPlayers,
      this.homeKeeperIndex = 0,
      this.awayKeeperIndex = 0,
      this.homeKeeperDive = 0,
      this.awayKeeperDive = 0,
      this.cameraZoom = 1,
      this.homeColor = 0xff19b981,
      this.awayColor = 0xffe34255});
}

/// Procedural 3D mobile pitch scene rendered through the native ANGLE-backed Three.js port.
class Football3DView extends StatefulWidget {
  final ValueListenable<FootballSceneData> data;
  final bool lowGraphics;
  final VoidCallback? onReady;
  const Football3DView(
      {super.key, required this.data, this.lowGraphics = false, this.onReady});

  @override
  State<Football3DView> createState() => _Football3DViewState();
}

class _Football3DViewState extends State<Football3DView> {
  late final three.ThreeJS view;
  final List<three.Group> home = [];
  final List<three.Group> away = [];
  three.Group? ball;
  three.PerspectiveCamera? camera;
  double lastZoom = -1;
  double elapsed = 0;
  bool ready = false;

  @override
  void initState() {
    super.initState();
    view = three.ThreeJS(
        onSetupComplete: () {
          if (mounted && !ready) {
            setState(() => ready = true);
            widget.onReady?.call();
          }
        },
        setup: _setup);
  }

  three.MeshStandardMaterial _mat(int color, {double roughness = .82}) =>
      three.MeshStandardMaterial({
        three.MaterialProperty.color: color,
        three.MaterialProperty.roughness: roughness
      });
  three.MeshBasicMaterial _flat(int color) =>
      three.MeshBasicMaterial({three.MaterialProperty.color: color});

  three.Mesh _box(
      three.Object3D parent,
      three.BufferGeometry geometry,
      three.Material material,
      double x,
      double y,
      double z,
      double sx,
      double sy,
      double sz) {
    final mesh = three.Mesh(geometry, material);
    mesh.position.setValues(x, y, z);
    mesh.scale.setValues(sx, sy, sz);
    parent.add(mesh);
    return mesh;
  }

  Future<void> _setup() async {
    final scene = three.Scene();
    view.scene = scene;
    final aspect = view.width / math.max(1, view.height);
    final cam = three.PerspectiveCamera(53, aspect, .1, 320);
    cam.up.setValues(0, 0, -1);
    cam.position.setValues(0, 136, 0);
    cam.lookAt(three.Vector3(0, 0, 0));
    camera = cam;
    view.camera = cam;
    scene.add(three.AmbientLight(0xffffff, .78));
    final sun = three.DirectionalLight(0xfff3dc, 1.65)
      ..position.setValues(-34, 62, 26);
    scene.add(sun);
    final fill = three.DirectionalLight(0x79b9ff, .45)
      ..position.setValues(34, 38, -28);
    scene.add(fill);

    final root = three.Group()..rotation.y = math.pi / 2;
    scene.add(root);
    final box = three.BoxGeometry(1, 1, 1);
    final sphere = three.SphereGeometry(1, 14, 10);
    final grass = _mat(0xff175a32);
    final stripeA = _mat(0xff237b40);
    final stripeB = _mat(0xff1d6b37);
    final white = _flat(0xffedf5e9);
    final stand = _mat(0xff172a25);
    final standSeatA = _mat(0xff273e37);
    final standSeatB = _mat(0xff324c42);
    final adGreen = _flat(0xffb7ea58);
    final homeKit = _mat(widget.data.value.homeColor, roughness: .58);
    final awayKit = _mat(widget.data.value.awayColor, roughness: .58);
    final skin = _mat(0xffd5a47d, roughness: .7);
    final shorts = _mat(0xff17202a, roughness: .85);
    final ballMat = _mat(0xfff4f4ec, roughness: .38);
    final patchMat = _mat(0xff202b32, roughness: .48);

    _box(root, box, grass, 0, -.2, 0, 105, .4, 68);
    for (var i = 0; i < 20; i++) {
      _box(root, box, i.isEven ? stripeA : stripeB, -52.5 + i * 5.25 + 2.625,
          .009, 0, 5.25, .018, 68);
    }
    void line(double x, double z, double sx, double sz, {double y = .035}) =>
        _box(root, box, white, x, y, z, sx, .07, sz);
    line(0, 0, .16, 64);
    line(-51, 0, .18, 64);
    line(51, 0, .18, 64);
    line(0, -33, 103, .18);
    line(0, 33, 103, .18);
    final ring = three.Mesh(three.RingGeometry(9.0, 9.16, 56), white)
      ..rotation.x = -math.pi / 2;
    ring.position.y = .04;
    root.add(ring);
    final centerDot =
        three.Mesh(three.CircleGeometry(radius: .23, segments: 16), white)
          ..rotation.x = -math.pi / 2;
    centerDot.position.y = .045;
    root.add(centerDot);
    for (final end in [-1.0, 1.0]) {
      final cx = end * 42.0;
      line(cx, 0, 18, .16);
      line(end * 42.0, 0, .16, 40);
      line(end * 33.0, 0, .16, 40);
      line(end * 37.5, -20, 9, .16);
      line(end * 37.5, 20, 9, .16);
      line(end * 46, -9.2, 9.8, .15);
      line(end * 46, 9.2, 9.8, .15);
      // Goals: white posts and crossbar, dark mesh panel behind the goal line.
      final gx = end * 53.2;
      _box(root, box, white, gx, 1.25, -3.66, .25, 2.5, .25);
      _box(root, box, white, gx, 1.25, 3.66, .25, 2.5, .25);
      _box(root, box, white, gx, 2.5, 0, .25, .22, 7.55);
      _box(root, box, _flat(0xffa8c1ae), end * 55.1, 1.15, 0, .12, 2.25, 7.3);
    }

    // Four continuous grandstands with colored seating tiers and a light crowd.
    _box(root, box, stand, 0, 5.1, -41, 112, 10.2, 15);
    _box(root, box, stand, 0, 5.1, 41, 112, 10.2, 15);
    _box(root, box, stand, -59, 5.1, 0, 13, 10.2, 68);
    _box(root, box, stand, 59, 5.1, 0, 13, 10.2, 68);
    for (var row = 0; row < 4; row++) {
      final zNorth = -47.2 + row * 3.5;
      final zSouth = 47.2 - row * 3.5;
      _box(root, box, row.isEven ? standSeatA : standSeatB, 0, 5 + row * .8,
          zNorth, 110, .55, .75);
      _box(root, box, row.isEven ? standSeatB : standSeatA, 0, 5 + row * .8,
          zSouth, 110, .55, .75);
    }
    for (var i = 0; i < (widget.lowGraphics ? 24 : 64); i++) {
      final x = -52 + (i % 32) * 3.35;
      final row = i ~/ 32;
      final z = row == 0 ? -40.2 : 40.2;
      final fanMat = _mat(
          [0xfff1b44b, 0xff52b7a4, 0xffef6680, 0xffe7e9e1][i % 4],
          roughness: .9);
      _box(root, box, fanMat, x, 7.4 + (i % 3) * .25, z, .48, .8, .42);
    }
    // LED ad boards around the touchlines.
    for (final side in [-1.0, 1.0]) {
      _box(root, box, adGreen, 0, .55, side * 35.4, 90, 1.05, .48);
    }
    // Floodlight pylons frame the stadium.
    for (final x in [-1.0, 1.0]) {
      for (final z in [-1.0, 1.0]) {
        final px = x * 54.5, pz = z * 38.5;
        _box(root, box, _mat(0xffa5b5aa), px, 12, pz, .48, 24, .48);
        _box(root, box, _flat(0xfffff2c6), px, 24.2, pz, 3.8, .65, 1.4);
        final glow = three.PointLight(0xfff1cc8b, .42)
          ..position.setValues(px, 24, pz);
        root.add(glow);
      }
    }

    three.Group makePlayer(three.Material kit) {
      final p = three.Group();
      _box(p, box, kit, 0, 1.25, 0, .72, .95, .44);
      final head = three.Mesh(sphere, skin)..position.setValues(0, 2.0, 0);
      head.scale.setValues(.24, .27, .24);
      p.add(head);
      _box(p, box, shorts, 0, .68, 0, .65, .32, .4);
      _box(p, box, shorts, -.18, .32, 0, .22, .48, .25);
      _box(p, box, shorts, .18, .32, 0, .22, .48, .25);
      _box(p, box, _mat(0xff111a18), -.18, .08, -.04, .25, .14, .38);
      _box(p, box, _mat(0xff111a18), .18, .08, -.04, .25, .14, .38);
      _box(p, box, kit, -.48, 1.25, 0, .2, .72, .23);
      _box(p, box, kit, .48, 1.25, 0, .2, .72, .23);
      root.add(p);
      return p;
    }

    for (var i = 0; i < 11; i++) {
      home.add(makePlayer(homeKit));
      away.add(makePlayer(awayKit));
    }
    ball = three.Group();
    final ballMesh = three.Mesh(sphere, ballMat)
      ..scale.setValues(.22, .22, .22);
    ball!.add(ballMesh);
    for (var i = 0; i < 5; i++) {
      final patch =
          three.Mesh(three.CircleGeometry(radius: .07, segments: 5), patchMat)
            ..position.setValues(
                math.cos(i * 1.256) * .14, .10, math.sin(i * 1.256) * .14);
      ball!.add(patch);
    }
    root.add(ball!);
    _applySceneState(widget.data.value);
    view.addAnimationEvent((dt) {
      elapsed += dt;
      _applySceneState(widget.data.value);
      final b = ball;
      if (b != null) {
        b.rotation.x += dt * 1.2;
        b.rotation.z += dt * 1.8;
      }
      for (var i = 0; i < home.length; i++) {
        final dive = i == widget.data.value.homeKeeperIndex
            ? widget.data.value.homeKeeperDive
            : 0.0;
        home[i].position.y = dive.abs() > .01
            ? .04 - dive.abs() * .52
            : math.sin(elapsed * 5 + i) * .045;
        home[i].rotation.x = -dive * 1.15;
      }
      for (var i = 0; i < away.length; i++) {
        final dive = i == widget.data.value.awayKeeperIndex
            ? widget.data.value.awayKeeperDive
            : 0.0;
        away[i].position.y = dive.abs() > .01
            ? .04 - dive.abs() * .52
            : math.sin(elapsed * 4.6 + i * .7) * .045;
        away[i].rotation.x = -dive * 1.15;
      }
      final zoom = widget.data.value.cameraZoom;
      if ((zoom - lastZoom).abs() > .01 && camera != null) {
        camera!.position.setValues(0, 136 / zoom, 0);
        camera!.lookAt(three.Vector3(0, 0, 0));
        lastZoom = zoom;
      }
    });
  }

  void _applySceneState(FootballSceneData state) {
    Offset fallback(bool isHome, int index) {
      final x = isHome ? .2 + (index % 4) * .1 : .8 - (index % 4) * .1;
      final y = .16 + (index ~/ 4) * .22;
      return Offset(x, y.clamp(.1, .9));
    }

    void place(List<three.Group> players, List<Offset> values, bool isHome) {
      for (var i = 0; i < players.length; i++) {
        final p = i < values.length ? values[i] : fallback(isHome, i);
        players[i].position.setValues((p.dx - .5) * 102, .04, (p.dy - .5) * 64);
      }
    }

    place(home, state.homePlayers, true);
    place(away, state.awayPlayers, false);
    if (state.homeKeeperIndex < home.length) {
      home[state.homeKeeperIndex].rotation.x = -state.homeKeeperDive * 1.15;
    }
    if (state.awayKeeperIndex < away.length) {
      away[state.awayKeeperIndex].rotation.x = -state.awayKeeperDive * 1.15;
    }
    final p = state.ball;
    ball?.position
        .setValues((p.dx - .5) * 102, state.ballHeight, (p.dy - .5) * 64);
  }

  @override
  Widget build(BuildContext context) => view.build();
  @override
  void dispose() {
    view.dispose();
    super.dispose();
  }
}
