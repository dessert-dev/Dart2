import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/diary_entry.dart';
import '../providers/diary_provider.dart';
import '../services/location_service.dart';
import '../services/permission_service.dart';
import '../services/photo_service.dart';
import '../utils/snack.dart';

/// LW13: camera / gallery photo (80% quality) + GPS fix
/// (LocationAccuracy.high) + caption -> one diary entry.
class NewEntryScreen extends StatefulWidget {
  final PhotoService? photoService;
  final LocationService locationService;
  final PermissionService permissionService;

  const NewEntryScreen({
    super.key,
    this.photoService,
    this.locationService = const LocationService(),
    this.permissionService = const PermissionService(),
  });

  @override
  State<NewEntryScreen> createState() => _NewEntryScreenState();
}

class _NewEntryScreenState extends State<NewEntryScreen> {
  late final PhotoService _photos = widget.photoService ?? PhotoService();
  final _caption = TextEditingController();

  XFile? _photo;
  Uint8List? _preview;
  bool _picking = false;

  Position? _position;
  bool _locating = false;
  LocationFailure? _locationError;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Start the GPS right away: a fix takes a few seconds, the photo too.
    WidgetsBinding.instance.addPostFrameCallback((_) => _locate());
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ photo

  Future<void> _pick(ImageSource source) async {
    if (_picking) return;
    if (source == ImageSource.camera) {
      final permission = await widget.permissionService.requestCamera();
      if (!mounted) return;
      if (permission == PermissionResult.denied) {
        showSnack(
          context,
          'Camera permission is needed to take a photo',
          error: true,
        );
        return;
      }
      if (permission == PermissionResult.permanentlyDenied) {
        await _openSettingsDialog(
          title: 'Camera is blocked',
          message:
              'You chose "Don\'t ask again", so Android will not show the '
              'request any more. Allow the camera for Steppe Trails in Settings.',
          open: widget.permissionService.openSettings,
        );
        return;
      }
    }

    setState(() => _picking = true);
    try {
      final file = await _photos.pick(source);
      if (file == null) return; // the user closed the camera / gallery
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = file;
        _preview = bytes;
      });
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not get the photo: $e', error: true);
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  // --------------------------------------------------------------- location

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final position = await widget.locationService.currentPosition();
      if (mounted) setState(() => _position = position);
    } on LocationFailure catch (e) {
      if (mounted) setState(() => _locationError = e);
    } catch (e) {
      if (mounted) {
        setState(() => _locationError = LocationFailure('No GPS fix: $e'));
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _openSettingsDialog({
    required String title,
    required String message,
    required Future<bool> Function() open,
  }) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
    if (go == true) await open();
  }

  // ------------------------------------------------------------------- save

  Future<void> _save() async {
    final photo = _photo;
    if (photo == null || _saving) return;
    setState(() => _saving = true);
    try {
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      final stored = await _photos.persist(photo, id);
      final caption = _caption.text.trim();
      if (!mounted) return;
      context.read<DiaryProvider>().add(
        DiaryEntry(
          id: id,
          photo: stored,
          caption: caption.isEmpty ? 'Untitled moment' : caption,
          lat: _position?.latitude,
          lon: _position?.longitude,
          accuracy: _position?.accuracy,
          createdAt: DateTime.now(),
        ),
      );
      showSnack(context, 'Saved to your diary');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, 'Could not save the photo: $e', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('New diary entry')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          // Preview container.
          AspectRatio(
            aspectRatio: 4 / 3,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: scheme.outlineVariant, width: 1.5),
              ),
              child: _picking
                  ? const Center(child: CircularProgressIndicator())
                  : _preview == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 52,
                          color: scheme.primary,
                        ),
                        const SizedBox(height: 8),
                        const Text('No photo yet'),
                        const SizedBox(height: 2),
                        Text(
                          'Saved at ${PhotoService.quality}% quality, '
                          'max ${PhotoService.maxSide.round()} px',
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    )
                  : Image.memory(_preview!, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _picking ? null : () => _pick(ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_rounded),
                  label: const Text('Camera'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _picking ? null : () => _pick(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_rounded),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _caption,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Caption',
              hintText: 'Sunrise at Kolsai',
              prefixIcon: Icon(Icons.edit_note_rounded),
            ),
          ),
          const SizedBox(height: 6),
          _locationCard(scheme),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _photo == null || _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(_photo == null ? 'Add a photo first' : 'Save entry'),
          ),
        ],
      ),
    );
  }

  Widget _locationCard(ColorScheme scheme) {
    final muted = scheme.onSurfaceVariant;
    Widget body;
    if (_locating) {
      body = const Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
          SizedBox(width: 14),
          Expanded(child: Text('Getting a GPS fix (high accuracy)…')),
        ],
      );
    } else if (_position != null) {
      final p = _position!;
      body = Row(
        children: [
          Icon(Icons.my_location_rounded, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Accuracy ±${p.accuracy.round()} m',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Refresh location',
            onPressed: _locate,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      );
    } else {
      final error = _locationError;
      body = Row(
        children: [
          Icon(Icons.location_off_outlined, color: muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              error?.message ?? 'No location yet',
              style: TextStyle(color: muted),
            ),
          ),
          if (error != null && error.needsSettings && !kIsWeb)
            TextButton(
              onPressed: () => widget.locationService.openSettings(
                locationServices: error.serviceOff,
              ),
              child: const Text('Settings'),
            )
          else
            TextButton(onPressed: _locate, child: const Text('Try again')),
        ],
      );
    }
    return Card(
      child: Padding(padding: const EdgeInsets.all(14), child: body),
    );
  }
}
