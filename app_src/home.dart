import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bitmap.dart';
import 'led_painter.dart';

const svcUuid = '6e400001-b5a3-f393-e0a9-e50e24dcca9e';
const rxUuid = '6e400002-b5a3-f393-e0a9-e50e24dcca9e';
const txUuid = '6e400003-b5a3-f393-e0a9-e50e24dcca9e';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  BluetoothDevice? dev;
  BluetoothCharacteristic? rx;
  BluetoothCharacteristic? tx;
  StreamSubscription? subRx;
  StreamSubscription? subConn;
  SharedPreferences? prefs;

  String status = 'قطع';
  String timeStr = '00:00.00';
  String password = '';
  bool connected = false;
  bool authed = false;
  bool running = false;
  bool displayOn = true;
  bool busy = false;
  bool fontLoaded = false;
  double speed = 40;
  List<int> cols = [];
  final textCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    prefs = await SharedPreferences.getInstance();
    password = prefs!.getString('pw') ?? '';
    final fb = prefs!.getString('font');
    if (fb != null) {
      try {
        await _loadFont(base64Decode(fb));
      } catch (_) {}
    }
    if (mounted) setState(() {});
    if (password.isEmpty && mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _askPassword());
    }
  }

  Future<void> _loadFont(Uint8List bytes) async {
    final l = ui.FontLoader('UserFont');
    l.addFont(Future.value(
        ByteData.view(bytes.buffer, bytes.offsetInBytes, bytes.length)));
    await l.load();
    fontLoaded = true;
  }

  Future<void> _pickFont() async {
    final r =
        awaitFilePicker.platform.pickFiles(type: FileType.any, withData: true);
    if (r == null || r.files.single.bytes == null) return;
    final b = r.files.single.bytes!;
    try {
      await _loadFont(b);
      await prefs?.setString('font', base64Encode(b));
      if (mounted) setState(() {});
    } catch (_) {
      _toast('فایل فونت معتبر نیست');
    }
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _askPassword() async {
    final c = TextEditingController(text: password);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رمز اتصال'),
        content: TextField(
          controller: c,
          obscureText: true,
          decoration:
              const InputDecoration(hintText: 'همان رمز داخل برنامه برد'),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              password = c.text;
              await prefs?.setString('pw', password);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('ذخیره'),
          ),
        ],
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> connect() async {
    if (password.isEmpty) {
      await _askPassword();
      if (password.isEmpty) return;
    }
    await [
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.locationWhenInUse
    ].request();
    setState(() => status = 'در حال جستجو...');
    BluetoothDevice? found;
    final sub = FlutterBluePlus.scanResults.listen((rs) {
      for (final r in rs) {
        found ??= r.device;Widget _rb(IconData icon, Color color, double size, String label,
      VoidCallback? onTap) {
    final on = onTap != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: on ? color : const Color(0xFF3A3F47),
          shape: const CircleBorder(),
          elevation: on ? 8 : 0,
          shadowColor: color,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, size: size * 0.46, color: Colors.white)),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: const TextStyle(fontSize: 12, color: Colors.white70)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ok = authed;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('کنترل تابلو'),
        actions: [
          IconButton(
              icon: const Icon(Icons.vpn_key_rounded), onPressed: _askPassword),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.bluetooth_rounded,
                      color: ok ? Colors.lightBlueAccent : Colors.white38),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(status,
                          style: TextStyle(
                              color: ok
                                  ? Colors.lightGreenAccent
                                  : Colors.white70))),
                  FilledButton.tonal(
                    onPressed: connected ? disconnect : connect,
                    child: Text(connected ? 'قطع اتصال' : 'اتصال'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF2B323C), Color(0xFF14181E)],
                  ),
                  borderRadius: BorderRadius.circular(44),
                  border: Border.all(color: const Color(0xFF3A424E), width: 2),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black87,
                        blurRadius: 26,
                        offset: Offset(0, 12))
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: const Color(0xFF1F6F2A), width: 1.5),
                      ),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          timeStr,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 52,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF39FF14),shadows: [
                              Shadow(
                                  color: const Color(0xFF39FF14)
                                      .withOpacity(0.7),
                                  blurRadius: 14)
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _rb(Icons.stop_rounded, const Color(0xFFE74C3C), 68,
                            'استاپ', ok ? () => send('STOP') : null),
                        _rb(Icons.play_arrow_rounded, const Color(0xFF2ECC71),
                            96, 'استارت', ok ? () => send('START') : null),
                        _rb(Icons.restart_alt_rounded, const Color(0xFFF39C12),
                            68, 'ریست', ok ? () => send('RESET') : null),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _rb(
                            Icons.power_settings_new_rounded,
                            const Color(0xFF8E44AD),
                            52,
                            displayOn ? 'خاموش' : 'روشن',
                            ok
                                ? () {
                                    setState(() => displayOn = !displayOn);
                                    send(displayOn ? 'ON' : 'OFF');
                                  }
                                : null),
                        _rb(Icons.timer_outlined, const Color(0xFF2980B9), 52,
                            'حالت تایمر', ok ? () => send('TIMER') : null),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF151A21),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFF262D37)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('متن روی تابلو',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: textCtrl,
                      maxLength: 60,
                      decoration: InputDecoration(
                        hintText: 'متن فارسی یا English',
                        filled: true,
                        fillColor: const Color(0xFF0E1218),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide.none),
                      ),
                    ),
                    Container(
                      height: 64,
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(12)),
                      child: CustomPaint(painter: LedPainter(cols)),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.speed_rounded,size: 20, color: Colors.white54),
                        Expanded(
                          child: Slider(
                            value: 210 - speed,
                            min: 10,
                            max: 200,
                            onChanged: (v) => setState(() => speed = 210 - v),
                            onChangeEnd: (v) {
                              if (ok) send('SPEED:${speed.round()}');
                            },
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: ok && !busy ? sendText : null,
                            icon: busy
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Icon(Icons.send_rounded),
                            label: const Text('ارسال به تابلو'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton.icon(
                          onPressed: _pickFont,
                          icon: const Icon(Icons.font_download_outlined),
                          label: Text(fontLoaded ? 'فونت ✓' : 'فونت'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    subRx?.cancel();
    subConn?.cancel();
    textCtrl.dispose();
    super.dispose();
  }
}
      }
