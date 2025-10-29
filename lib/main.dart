import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' show join;
import 'package:permission_handler/permission_handler.dart';

List<CameraDescription>? cameras;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    cameras = await availableCameras();
  } catch (e) {
    cameras = [];
  }
  runApp(TeleprompterProApp());
}

class TeleprompterProApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Teleprompter Pro Cursos',
      theme: ThemeData.dark(),
      home: TeleprompterScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TeleprompterScreen extends StatefulWidget {
  @override
  _TeleprompterScreenState createState() => _TeleprompterScreenState();
}

class _TeleprompterScreenState extends State<TeleprompterScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  bool _isCameraReady = false;
  bool _isRecording = false;
  String _script = "Bienvenido a mi curso online.\n\nPega o escribe aquí tu guion.\n\nUsa los controles para ajustar velocidad y tamaño de letra.";
  double _fontSize = 28;
  double _scrollSpeed = 40; // pixels per second approx
  double _opacity = 0.7;
  final ScrollController _scrollController = ScrollController();
  bool _isScrolling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initPermissionsAndCamera();
  }

  Future<void> _initPermissionsAndCamera() async {
    await Permission.camera.request();
    await Permission.microphone.request();
    if (cameras != null && cameras!.isNotEmpty) {
      var front = cameras!.firstWhere((c) => c.lensDirection == CameraLensDirection.front, orElse: () => cameras!.first);
      _controller = CameraController(front, ResolutionPreset.high, enableAudio: true);
      try {
        await _controller!.initialize();
        setState(() {
          _isCameraReady = true;
        });
      } catch (e) {
        print('Camera init error: $e');
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _startScroll() async {
    if (_isScrolling) return;
    setState(() => _isScrolling = true);
    final int stepMs = 100;
    while (_isScrolling && _scrollController.hasClients && _scrollController.offset < _scrollController.position.maxScrollExtent) {
      await Future.delayed(Duration(milliseconds: stepMs));
      double dy = (_scrollSpeed * stepMs) / 1000.0; // pixels per step
      double target = _scrollController.offset + dy;
      if (target > _scrollController.position.maxScrollExtent) target = _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(target);
    }
    setState(() => _isScrolling = false);
  }

  void _stopScroll() => setState(() => _isScrolling = false);

  Future<void> _startRecording() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (_isRecording) return;
    try {
      final Directory extDir = await getApplicationDocumentsDirectory();
      final String dirPath = join(extDir.path, 'TeleprompterRecords');
      await Directory(dirPath).create(recursive: true);
      final String filePath = join(dirPath, '${DateTime.now().millisecondsSinceEpoch}.mp4');
      await _controller!.startVideoRecording();
      setState(() => _isRecording = true);
    } catch (e) {
      print('Error starting recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    if (_controller == null || !_controller!.value.isRecordingVideo) return;
    try {
      XFile file = await _controller!.stopVideoRecording();
      setState(() => _isRecording = false);
      // Move file to app directory (already handled by camera plugin), show path
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Grabación guardada: ${file.path}')));
    } catch (e) {
      print('Error stopping recording: $e');
    }
  }

  Widget _buildControls() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: Colors.black54,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: Icon(Icons.text_increase), onPressed: () => setState(() => _fontSize += 2)),
              Text('A+', style: TextStyle(fontSize: 12)),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: Icon(Icons.text_decrease), onPressed: () => setState(() => _fontSize = (_fontSize - 2).clamp(12, 200))),
              Text('A-', style: TextStyle(fontSize: 12)),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: Icon(Icons.remove), onPressed: () => setState(() => _scrollSpeed = (_scrollSpeed - 10).clamp(10, 1000))),
              Text('Vel-', style: TextStyle(fontSize: 12)),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: Icon(Icons.add), onPressed: () => setState(() => _scrollSpeed = (_scrollSpeed + 10).clamp(10, 1000))),
              Text('Vel+', style: TextStyle(fontSize: 12)),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: Icon(_isScrolling ? Icons.pause : Icons.play_arrow), onPressed: () {
                if (_isScrolling) _stopScroll(); else _startScroll();
              }),
              Text('Play/Pause', style: TextStyle(fontSize: 12)),
            ],
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: Icon(_isRecording ? Icons.stop_circle : Icons.videocam), onPressed: () {
                if (_isRecording) _stopRecording(); else _startRecording();
              }),
              Text('Grabar', style: TextStyle(fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScriptEditor() {
    return Positioned(
      left: 12,
      right: 12,
      bottom: 80,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(primary: Colors.black54),
        child: Text('Editar guion'),
        onPressed: () async {
          final result = await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ScriptEditor(script: _script)));
          if (result != null && result is String) {
            setState(() {
              _script = result;
              // reset scroll to top
              if (_scrollController.hasClients) _scrollController.jumpTo(0);
            });
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraReady || _controller == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          CameraPreview(_controller!),
          Container(color: Colors.black.withOpacity(0.15)),
          // Teleprompter text overlay
          SafeArea(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 100, horizontal: 20),
                alignment: Alignment.topCenter,
                child: Opacity(
                  opacity: _opacity,
                  child: Text(
                    _script,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: _fontSize, height: 1.6, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
          // Top small controls
          Positioned(top: 12, left: 12, right: 12, child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(icon: Icon(Icons.save), onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Funcionalidad guardar guion no implementada en demo.')));
              }),
              Text('Teleprompter Pro', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(icon: Icon(Icons.settings), onPressed: () {
                showModalBottomSheet(context: context, builder: (_) {
                  return Container(
                    padding: EdgeInsets.all(12),
                    height: 220,
                    child: Column(
                      children: [
                        Text('Ajustes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: Text('Transparencia')),
                            Slider(value: _opacity, min: 0.2, max: 1.0, onChanged: (v) => setState(() => _opacity = v)),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(child: Text('Tamaño letra')),
                            IconButton(icon: Icon(Icons.remove), onPressed: () => setState(() => _fontSize = (_fontSize - 2).clamp(12, 200))),
                            Text(_fontSize.toInt().toString()),
                            IconButton(icon: Icon(Icons.add), onPressed: () => setState(() => _fontSize += 2)),
                          ],
                        ),
                      ],
                    ),
                  );
                });
              }),
            ],
          )),
          // Edit script button
          _buildScriptEditor(),
          Positioned(bottom: 0, left: 0, right: 0, child: _buildControls()),
        ],
      ),
    );
  }
}

class ScriptEditor extends StatefulWidget {
  final String script;
  ScriptEditor({required this.script});
  @override
  _ScriptEditorState createState() => _ScriptEditorState();
}

class _ScriptEditorState extends State<ScriptEditor> {
  late TextEditingController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.script);
  }
  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Editor de Guion'),
        actions: [
          IconButton(icon: Icon(Icons.check), onPressed: () => Navigator.of(context).pop(_ctrl.text))
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          children: [
            Expanded(child: TextField(controller: _ctrl, maxLines: null, expands: true, decoration: InputDecoration(border: OutlineInputBorder()))),
            SizedBox(height: 10),
            Row(
              children: [
                ElevatedButton.icon(onPressed: () {
                  _ctrl.text = "Bienvenido a mi curso online.\n\nPega o escribe aquí tu guion.";
                }, icon: Icon(Icons.refresh), label: Text('Restaurar demo')),
                SizedBox(width: 10),
                ElevatedButton.icon(onPressed: () => Navigator.of(context).pop(_ctrl.text), icon: Icon(Icons.save), label: Text('Guardar y cerrar')),
              ],
            )
          ],
        ),
      ),
    );
  }
}
