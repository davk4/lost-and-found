import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../data/auth_store.dart';
import '../data/item_store.dart';
import '../models/item.dart';
import '../theme.dart';
import '../utils/breakpoints.dart';
import '../utils/format.dart';
import '../widgets/location_picker.dart';

class AddItemScreen extends StatefulWidget {
  const AddItemScreen({super.key, this.initialStatus = ItemStatus.lost});
  final ItemStatus initialStatus;

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  static const _maxImages = 6;

  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _location = TextEditingController();
  final _reward = TextEditingController();
  final _contactName = TextEditingController();
  final _contactPhone = TextEditingController();

  late ItemStatus _status = widget.initialStatus;
  ItemCategory _category = ItemCategory.phone;
  DateTime _date = DateTime.now();
  LocationSelection? _place;
  bool _placeError = false;
  final List<Uint8List> _images = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Холбоо барих мэдээллийг нэвтэрсэн хэрэглэгчээс бөглөнө
    final user = context.read<AuthStore>().user;
    if (user != null) {
      _contactName.text = user.name;
      _contactPhone.text = user.phone;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _location,
      _reward,
      _contactName,
      _contactPhone,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImages(ImageSource source) async {
    final picker = ImagePicker();
    try {
      final left = _maxImages - _images.length;
      if (left <= 0) return;
      final List<XFile> files;
      if (source == ImageSource.gallery) {
        files = await picker.pickMultiImage(
            maxWidth: 1280, imageQuality: 75, limit: left > 1 ? left : null);
      } else {
        final f = await picker.pickImage(
            source: source, maxWidth: 1280, imageQuality: 75);
        files = f == null ? [] : [f];
      }
      for (final f in files.take(left)) {
        _images.add(await f.readAsBytes());
      }
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Зураг сонгоход алдаа гарлаа: $e')),
      );
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Камераар авах'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImages(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Галерейгаас сонгох (олныг)'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImages(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickPlace() async {
    final picked = await showLocationPicker(context);
    if (picked != null) {
      setState(() {
        _place = picked;
        _placeError = false;
      });
    }
  }

  Future<void> _submit() async {
    final formOk = _formKey.currentState!.validate();
    setState(() => _placeError = _place == null);
    if (_saving || !formOk || _place == null) return;
    setState(() => _saving = true);

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<ItemStore>().add(
            title: _title.text.trim(),
            description: _description.text.trim(),
            category: _category,
            status: _status,
            building: _place!.building,
            area: _place!.area,
            location: _location.text.trim(),
            date: _date,
            reward: int.tryParse(_reward.text.replaceAll(RegExp(r'\D'), '')),
            contactName: _contactName.text.trim(),
            contactPhone: _contactPhone.text.trim(),
            images: _images,
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Зар амжилттай нийтлэгдлээ ✅'),
      ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Хадгалж чадсангүй: $e'),
      ));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Заавал бөглөнө үү' : null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent =
        _status == ItemStatus.lost ? AppTheme.lostColor : AppTheme.foundColor;

    final wide = Breakpoints.of(context).isExpanded;

    /// Өргөн дэлгэц дээр 2 талбарыг зэрэгцүүлнэ, утсан дээр доошоо
    Widget pair(Widget a, Widget b) => wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: a),
              const SizedBox(width: 16),
              Expanded(child: b),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [a, const SizedBox(height: 16), b],
          );

    final dateField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel('Огноо'),
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _pickDate,
          child: InputDecorator(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.calendar_month_rounded),
              suffixIcon: Icon(Icons.expand_more_rounded),
            ),
            child: Text(formatDate(_date)),
          ),
        ),
      ],
    );

    final rewardField = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel('Шагнал (заавал биш)'),
        TextFormField(
          controller: _reward,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            hintText: 'Жишээ: 20000',
            prefixIcon: Icon(Icons.card_giftcard_rounded),
            suffixText: '₮',
          ),
        ),
      ],
    );

    final nameField = TextFormField(
      controller: _contactName,
      textInputAction: TextInputAction.next,
      decoration: const InputDecoration(
        hintText: 'Нэр',
        prefixIcon: Icon(Icons.person_rounded),
      ),
      validator: _required,
    );

    final phoneField = TextFormField(
      controller: _contactPhone,
      keyboardType: TextInputType.phone,
      decoration: const InputDecoration(
        hintText: 'Утасны дугаар',
        prefixIcon: Icon(Icons.phone_rounded),
      ),
      validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 8
          ? '8 оронтой дугаар оруулна уу'
          : null,
    );

    return PopScope(
      // Бөглөсөн мэдээлэлтэй үед гарахаас өмнө асууна
      canPop: !_isDirty || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmDiscard() && mounted) nav.pop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Зар нэмэх')),
        body: Form(
          key: _formKey,
          onChanged: () => setState(() {}),
          child: MaxWidth(
            maxWidth: wide ? 760 : 640,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                SegmentedButton<ItemStatus>(
                  segments: const [
                    ButtonSegment(
                      value: ItemStatus.lost,
                      label: Text('Би алдсан'),
                      icon: Icon(Icons.search_rounded),
                    ),
                    ButtonSegment(
                      value: ItemStatus.found,
                      label: Text('Би олсон'),
                      icon: Icon(Icons.volunteer_activism_rounded),
                    ),
                  ],
                  selected: {_status},
                  onSelectionChanged: (s) => setState(() => _status = s.first),
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: accent,
                    selectedForegroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 20),
                _SectionLabel('Зураг (${_images.length}/$_maxImages)'),
                SizedBox(
                  height: 104,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      if (_images.length < _maxImages)
                        _AddPhotoTile(
                            color: accent, onTap: _showImageSourceSheet),
                      for (var i = 0; i < _images.length; i++)
                        _PhotoTile(
                          bytes: _images[i],
                          isCover: i == 0,
                          onRemove: () => setState(() => _images.removeAt(i)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _SectionLabel('Гарчиг'),
                TextFormField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Жишээ: Хар өнгийн iPhone 14',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 16),
                const _SectionLabel('Ангилал'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in ItemCategory.values)
                      ChoiceChip(
                        selected: _category == c,
                        showCheckmark: false,
                        avatar: Icon(c.icon,
                            size: 18,
                            color: _category == c ? Colors.white : c.color),
                        label: Text(c.label),
                        labelStyle: TextStyle(
                          color: _category == c ? Colors.white : null,
                          fontWeight: FontWeight.w600,
                        ),
                        selectedColor: c.color,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionLabel(_status == ItemStatus.lost
                    ? 'Хаана алдсан бэ?'
                    : 'Хаанаас олсон бэ?'),
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _pickPlace,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.apartment_rounded),
                      suffixIcon: const Icon(Icons.expand_more_rounded),
                      errorText: _placeError ? 'Байраа сонгоно уу' : null,
                    ),
                    child: Text(
                      _place?.label ?? 'Байр, давхар сонгох',
                      style: _place == null
                          ? TextStyle(color: theme.hintColor)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _location,
                  decoration: const InputDecoration(
                    hintText: 'Нэмэлт: өрөөний дугаар, яг хаана (заавал биш)',
                    prefixIcon: Icon(Icons.meeting_room_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                if (_status == ItemStatus.lost)
                  pair(dateField, rewardField)
                else
                  dateField,
                const SizedBox(height: 16),
                const _SectionLabel('Тайлбар'),
                TextFormField(
                  controller: _description,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Өнгө, хэмжээ, онцгой шинж тэмдэг...',
                  ),
                  validator: _required,
                ),
                const SizedBox(height: 16),
                const _SectionLabel('Холбоо барих'),
                pair(nameField, phoneField),
                const SizedBox(height: 28),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: accent),
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.4, color: Colors.white),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(_saving ? 'Хадгалж байна...' : 'Нийтлэх'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Гарчиг, тайлбар, зураг, байршил оруулсан бол "бөглөсөн" гэж үзнэ
  bool get _isDirty =>
      _title.text.trim().isNotEmpty ||
      _description.text.trim().isNotEmpty ||
      _location.text.trim().isNotEmpty ||
      _reward.text.trim().isNotEmpty ||
      _images.isNotEmpty ||
      _place != null;

  Future<bool> _confirmDiscard() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Гарах уу?'),
        content: const Text('Бөглөсөн мэдээлэл хадгалагдахгүй.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Үргэлжлүүлэх')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Гарах')),
        ],
      ),
    );
    return ok == true;
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.color, required this.onTap});
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 104,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_a_photo_rounded, color: color),
                const SizedBox(height: 6),
                Text('Зураг нэмэх',
                    style: TextStyle(
                        color: color,
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.bytes,
    required this.isCover,
    required this.onRemove,
  });
  final Uint8List bytes;
  final bool isCover;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(bytes,
                  width: 104, height: 104, fit: BoxFit.cover),
            ),
            if (isCover)
              Positioned(
                left: 6,
                bottom: 6,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Нүүр зураг',
                      style: TextStyle(color: Colors.white, fontSize: 10)),
                ),
              ),
            Positioned(
              right: 0,
              top: 0,
              child: Tooltip(
                message: 'Зураг хасах',
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onRemove,
                  child: const Padding(
                    // Харагдах нь жижиг ч дарах талбай нь том
                    padding: EdgeInsets.all(8),
                    child: CircleAvatar(
                      radius: 13,
                      backgroundColor: Colors.black54,
                      child: Icon(Icons.close_rounded,
                          size: 15, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(
          text,
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      );
}
