import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/profile_details_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/prep_skeleton.dart';

/// Opens the phone's photo picker; null when the person backs out.
Future<Uint8List?> pickProfilePhoto() async {
  final file = await ImagePicker()
      .pickImage(source: ImageSource.gallery, maxWidth: 1024, maxHeight: 1024);
  return file?.readAsBytes();
}

class MyProfileScreen extends StatefulWidget {
  /// Suggested when the server has none yet: what the person typed at sign-up.
  final String suggestedName;
  final String suggestedPhone;
  final Future<Uint8List?> Function() pickPhoto;
  const MyProfileScreen({
    super.key,
    this.suggestedName = '',
    this.suggestedPhone = '',
    this.pickPhoto = pickProfilePhoto,
  });

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  static const _repo = ProfileDetailsRepository();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _university = TextEditingController();
  final _subjects = TextEditingController();
  final _studentId = TextEditingController();
  final _phone = TextEditingController();
  final _whatsapp = TextEditingController();
  final _birthday = TextEditingController();
  final _address = TextEditingController();
  ProfileDetails? _details;
  String? _photo;
  List<String> _missing = const [];
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _university.dispose();
    _subjects.dispose();
    _studentId.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _birthday.dispose();
    _address.dispose();
    super.dispose();
  }

  /// [suggest] fills empty fields from the sign-up: only on the first load, so
  /// a number removed on purpose does not come back.
  void _show(ProfileDetails d, {bool suggest = false}) {
    _details = d;
    _photo = d.avatarUrl;
    _missing = d.missing;
    _name.text = d.displayName ?? (suggest ? widget.suggestedName : '');
    _university.text = d.university ?? '';
    _subjects.text = d.subjects.join(', ');
    _studentId.text = d.studentId ?? '';
    _phone.text = d.phone ?? (suggest ? widget.suggestedPhone : '');
    _whatsapp.text = d.whatsapp ?? '';
    _birthday.text = d.dateOfBirth ?? '';
    _address.text = d.address ?? '';
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      final d = await _repo.fetch();
      if (mounted) setState(() => _show(d, suggest: true));
    } on ProfileApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _run(Future<void> Function() work, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(done)));
      }
    } on ProfileApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    String? value(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    await _run(() async {
      final saved = await _repo.save({
        'displayName': _name.text.trim(),
        'university': value(_university),
        'subjects': _subjects.text
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList(),
        'studentId': value(_studentId),
        'phone': value(_phone),
        'whatsapp': value(_whatsapp),
        'dateOfBirth': value(_birthday),
        'address': value(_address),
      });
      if (mounted) setState(() => _show(saved));
    }, AppStrings.of(context).profileSaved);
  }

  Future<void> _changePhoto() async {
    final s = AppStrings.of(context);
    if (_details?.displayName == null) {
      setState(() => _error = s.profileNameFirst);
      return;
    }
    final Uint8List? picked;
    try {
      picked = await widget.pickPhoto();
    } catch (_) {
      if (mounted) setState(() => _error = s.profileBadPhoto);
      return;
    }
    if (picked == null || !mounted) return;
    final bytes = picked;
    await _run(() async {
      final jpeg = await compute(squareProfileJpeg, bytes);
      if (jpeg == null) throw ProfileApiException(s.profileBadPhoto);
      final url = await _repo.savePhoto(jpeg);
      if (!mounted) return;
      // Only the picture changes: anything typed but not saved stays.
      setState(() {
        _photo = url;
        _missing = _missing.where((m) => m != 'avatarUrl').toList();
      });
    }, s.profilePhotoSaved);
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_birthday.text) ?? DateTime(now.year - 18),
      firstDate: DateTime(1930),
      lastDate: now,
    );
    if (date != null && mounted) {
      setState(() =>
          _birthday.text = date.toIso8601String().substring(0, 10));
    }
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputType? type,
    int lines = 1,
    int max = 120,
    String? hint,
    VoidCallback? onTap,
    String? clearLabel,
    String? Function(String?)? validator,
  }) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextFormField(
          controller: controller,
          keyboardType: type,
          minLines: lines,
          maxLines: lines,
          maxLength: max,
          // Locked while saving: the saved values are written back afterwards.
          readOnly: _busy || onTap != null,
          onTap: _busy ? null : onTap,
          validator: validator,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            counterText: '',
            suffixIcon: onTap == null
                ? null
                : clearLabel != null && controller.text.isNotEmpty
                    ? IconButton(
                        tooltip: clearLabel,
                        icon: const Icon(Icons.close_rounded),
                        onPressed:
                            _busy ? null : () => setState(controller.clear),
                      )
                    : const Icon(Icons.calendar_today_rounded),
          ),
        ),
      );

  Widget _card(String title, List<Widget> children) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: colors.surface, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w700, color: colors.textPrimary)),
        ...children,
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = AppStrings.of(context);
    final d = _details;
    final error = Semantics(
      liveRegion: true,
      child: Text(_error ?? '', style: TextStyle(color: colors.dangerRed)),
    );
    if (d == null) {
      return Scaffold(
        backgroundColor: colors.background,
        appBar: AppBar(title: Text(s.myProfileTitle)),
        body: _error == null
            ? const PrepPageSkeleton()
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    error,
                    const SizedBox(height: 16),
                    OutlinedButton(
                        onPressed: _load, child: Text(s.profileRetry)),
                  ]),
                ),
              ),
      );
    }
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: Text(s.myProfileTitle)),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_missing.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Text(s.profileMissing(_missing),
                          style: TextStyle(color: colors.textSecondary)),
                    ),
                  _card(s.profileAbout, [
                    const SizedBox(height: 12),
                    Row(children: [
                      PersonAvatar(url: _photo, name: _name.text, size: 72),
                      const SizedBox(width: 16),
                      Flexible(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _changePhoto,
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(_photo == null
                              ? s.profileAddPhoto
                              : s.profileChangePhoto),
                        ),
                      ),
                    ]),
                    _field(s.profileName, _name,
                        max: 60,
                        validator: (v) => (v ?? '').trim().length < 2
                            ? s.profileNameNeeded
                            : null),
                    _field(s.profileUniversity, _university),
                    _field(s.profileSubjects, _subjects,
                        hint: 'Physics, Math', max: 400),
                    _field(s.profileStudentId, _studentId, max: 40),
                  ]),
                  _card(s.profilePrivate, [
                    if (d.email != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text('${s.profileEmail}: ${d.email}',
                            style: TextStyle(color: colors.textSecondary)),
                      ),
                    _field(s.profilePhone, _phone,
                        type: TextInputType.phone,
                        hint: '01XXXXXXXXX',
                        max: 20),
                    _field(s.profileWhatsapp, _whatsapp,
                        type: TextInputType.phone,
                        hint: '01XXXXXXXXX',
                        max: 20),
                    _field(s.profileBirthday, _birthday,
                        onTap: _pickBirthday,
                        clearLabel: s.profileClearBirthday),
                    _field(s.profileAddress, _address, lines: 2, max: 300),
                  ]),
                  if (_error != null) ...[error, const SizedBox(height: 12)],
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        minimumSize: const Size.fromHeight(52)),
                    child: Text(s.profileSave),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
