import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_midi_pro/flutter_midi_pro.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const TimbreFlowApp());

class TimbreFlowApp extends StatelessWidget {
  const TimbreFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TimbreFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7657E8), brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: const PlayerPage(),
    );
  }
}

class MidiTrack {
  MidiTrack(this.path);
  final String path;
  String get name => path.split(Platform.pathSeparator).last;
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  final MidiPro synth = MidiPro();
  final List<MidiTrack> tracks = [];
  int? soundfontId;
  String? soundfontPath;
  int selectedTrack = -1;
  bool ready = false;
  bool playing = false;
  bool busy = false;
  bool reverb = true;
  int sampleRate = 11025;
  String status = 'Escolha um arquivo MIDI para começar';

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await synth.init(sampleRate: sampleRate);
      final prefs = await SharedPreferences.getInstance();
      final savedSf2 = prefs.getString('soundfont_path');
      if (savedSf2 != null && File(savedSf2).existsSync()) {
        soundfontPath = savedSf2;
        soundfontId = await synth.loadSoundfontFile(filePath: savedSf2);
      }
      await synth.setReverb(enabled: reverb);
      if (mounted) setState(() { ready = true; status = soundfontId == null ? 'Importe um SoundFont SF2 para habilitar o áudio' : 'Sintetizador pronto'; });
    } catch (e) {
      if (mounted) setState(() => status = 'Não foi possível iniciar o áudio: $e');
    }
  }

  Future<void> _pickMidi() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mid', 'midi'],
      allowMultiple: true,
    );
    if (result == null) return;
    setState(() {
      for (final f in result.files) {
        if (f.path != null && !tracks.any((t) => t.path == f.path)) tracks.add(MidiTrack(f.path!));
      }
      if (selectedTrack < 0 && tracks.isNotEmpty) selectedTrack = 0;
      status = '${result.files.length} arquivo(s) MIDI adicionado(s)';
    });
  }

  Future<void> _pickSoundfont() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['sf2'],
    );
    if (result == null || result.files.single.path == null) return;
    setState(() { busy = true; status = 'Carregando SoundFont...'; });
    try {
      if (soundfontId != null) {
        await synth.unloadSoundfont(soundfontId!);
      }
      final path = result.files.single.path!;
      final id = await synth.loadSoundfontFile(filePath: path);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('soundfont_path', path);
      if (mounted) setState(() {
        soundfontId = id;
        soundfontPath = path;
        status = 'SoundFont definido como padrão';
      });
    } catch (e) {
      if (mounted) setState(() => status = 'Erro ao carregar SF2: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _play() async {
    if (!ready || soundfontId == null || tracks.isEmpty || selectedTrack < 0) {
      setState(() => status = 'Adicione um MIDI e importe um SoundFont SF2');
      return;
    }
    try {
      setState(() => busy = true);
      await synth.loadMidiFile(filePath: tracks[selectedTrack].path, sfId: soundfontId!);
      await synth.playMidi();
      if (mounted) setState(() { playing = true; status = 'Reproduzindo: ${tracks[selectedTrack].name}'; });
    } catch (e) {
      if (mounted) setState(() => status = 'Falha ao reproduzir MIDI: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _pause() async {
    try {
      await synth.pauseMidi();
      if (mounted) setState(() { playing = false; status = 'Reprodução pausada'; });
    } catch (e) {
      if (mounted) setState(() => status = 'Não foi possível pausar: $e');
    }
  }

  Future<void> _stop() async {
    try {
      await synth.stopMidi();
      if (mounted) setState(() { playing = false; status = 'Reprodução parada'; });
    } catch (_) {}
  }

  Future<void> _setQuality(int rate) async {
    if (rate == sampleRate) return;
    setState(() { busy = true; status = 'Aplicando qualidade de áudio...'; });
    try {
      if (synth.isInitialized) await synth.dispose();
      await synth.init(sampleRate: rate);
      soundfontId = null;
      if (soundfontPath != null && File(soundfontPath!).existsSync()) {
        soundfontId = await synth.loadSoundfontFile(filePath: soundfontPath!);
      }
      await synth.setReverb(enabled: reverb);
      setState(() { sampleRate = rate; status = 'Qualidade de áudio atualizada'; });
    } catch (e) {
      setState(() => status = 'Erro ao alterar qualidade: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _setReverb(bool value) async {
    setState(() => reverb = value);
    try { await synth.setReverb(enabled: value); } catch (_) {}
  }

  @override
  void dispose() {
    if (synth.isInitialized) synth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedName = selectedTrack >= 0 && selectedTrack < tracks.length ? tracks[selectedTrack].name : 'Nenhuma música selecionada';
    return Scaffold(
      appBar: AppBar(title: const Text('TimbreFlow'), actions: [
        IconButton(tooltip: 'Importar MIDI', onPressed: busy ? null : _pickMidi, icon: const Icon(Icons.library_music)),
        IconButton(tooltip: 'Importar SF2', onPressed: busy ? null : _pickSoundfont, icon: const Icon(Icons.graphic_eq)),
      ]),
      body: ListView(padding: const EdgeInsets.all(18), children: [
        Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('REPRODUTOR MIDI', style: TextStyle(letterSpacing: 1.4, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text(selectedName, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(status, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton.filledTonal(onPressed: tracks.isEmpty ? null : () { setState(() { selectedTrack = (selectedTrack - 1 + tracks.length) % tracks.length; playing = false; }); _stop(); }, icon: const Icon(Icons.skip_previous), iconSize: 30),
            const SizedBox(width: 12),
            IconButton.filled(onPressed: busy ? null : (playing ? _pause : _play), icon: Icon(playing ? Icons.pause : Icons.play_arrow), iconSize: 38),
            const SizedBox(width: 12),
            IconButton.filledTonal(onPressed: busy ? null : _stop, icon: const Icon(Icons.stop), iconSize: 30),
            const SizedBox(width: 12),
            IconButton.filledTonal(onPressed: tracks.isEmpty ? null : () { setState(() { selectedTrack = (selectedTrack + 1) % tracks.length; playing = false; }); _stop(); }, icon: const Icon(Icons.skip_next), iconSize: 30),
          ]),
        ]))),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Biblioteca MIDI', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (tracks.isEmpty) const Text('Toque no ícone de música para escolher arquivos .mid ou .midi.'),
          ...tracks.asMap().entries.map((entry) => ListTile(
            dense: true,
            selected: selectedTrack == entry.key,
            leading: const Icon(Icons.music_note),
            title: Text(entry.value.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () { setState(() { selectedTrack = entry.key; playing = false; }); _stop(); },
          )),
        ]))),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Som e SoundFont', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.graphic_eq),
            title: const Text('SoundFont padrão'),
            subtitle: Text(soundfontPath?.split(Platform.pathSeparator).last ?? 'Nenhum SF2 importado'),
            trailing: TextButton(onPressed: busy ? null : _pickSoundfont, child: const Text('Importar SF2')),
          ),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Reverb'), value: reverb, onChanged: ready ? _setReverb : null),
          const SizedBox(height: 4),
          const Text('Qualidade de áudio'),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 11025, label: Text('Baixa')),
              ButtonSegment(value: 32000, label: Text('Média')),
              ButtonSegment(value: 64000, label: Text('Alta')),
            ],
            selected: {sampleRate},
            onSelectionChanged: ready && !busy ? (v) => _setQuality(v.first) : null,
          ),
          const SizedBox(height: 6),
          Text('Taxa: ${sampleRate} Hz', style: Theme.of(context).textTheme.bodySmall),
        ]))),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: busy ? null : _pickMidi, icon: const Icon(Icons.add), label: const Text('Adicionar arquivos MIDI')),
      ]),
    );
  }
}
