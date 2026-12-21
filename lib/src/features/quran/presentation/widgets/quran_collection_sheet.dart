import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_mark_palette.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../data/quran_reader_store.dart';
import '../../domain/quran_collections.dart';
import '../../domain/quran_models.dart';
import '../quran_l10n.dart';
import 'quran_collection_look.dart';
import 'quran_look.dart';

/// Screen 02, "কালেকশনে রাখুন": the user's collections with a tick for
/// each one that holds [ayah]; a whole row ticks. "নতুন কালেকশন" opens
/// screen 03 in the same sheet. "সংরক্ষণ করুন" saves and shows "✓ ২টি
/// কালেকশনে রাখা হয়েছে" on [context]; closing keeps the bookmark as it
/// was. The first time (no collection yet) it offers a few to start with,
/// and only the ticked ones are made.
Future<void> showQuranCollectionPicker(
  BuildContext context,
  QuranRef ayah,
) async {
  final saved = await showAppBottomSheet<int>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => _CollectionSheet(ayah: ayah),
  );
  if (saved == null || !context.mounted) return;
  final l10n = AppLocalizations.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                saved == 0
                    ? l10n.quranSavedInBookmarksOnly
                    : l10n.quranSavedToCollections(context.qn(saved)),
              ),
            ),
          ],
        ),
      ),
    );
}

/// Screen 03 on its own: a new collection, or [editing] changed (from
/// "আমার কালেকশন" and a collection's page). Returns the saved one.
Future<QuranCollection?> showQuranCollectionEditor(
  BuildContext context, {
  QuranCollection? editing,
}) {
  return showAppBottomSheet<QuranCollection>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (sheetContext) => QuranCollectionEditor(
      editing: editing,
      onDone: (c) => Navigator.of(sheetContext).pop(c),
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

/// More than this many collections and the picker shows a search box.
const _searchFrom = 7;

class _CollectionSheet extends ConsumerStatefulWidget {
  const _CollectionSheet({required this.ayah});

  final QuranRef ayah;

  @override
  ConsumerState<_CollectionSheet> createState() => _CollectionSheetState();
}

class _CollectionSheetState extends ConsumerState<_CollectionSheet> {
  Set<String>? _selected;
  final _suggested = <QuranSuggestedCollection>{};
  bool _creating = false;
  bool _saving = false;
  String _query = '';

  Future<void> _save(List<QuranCollection> list) async {
    if (_saving) return;
    setState(() => _saving = true);
    final l10n = AppLocalizations.of(context);
    final store = ref.read(quranReaderStoreProvider);
    final ids = {...?_selected};
    if (_suggested.isNotEmpty) {
      final made = await store.createSuggestedCollections([
        for (final s in QuranSuggestedCollection.values)
          if (_suggested.contains(s)) (quranSuggestedName(l10n, s), s),
      ]);
      ids.addAll(made.map((c) => c.id));
    }
    await store.setAyahCollections(widget.ayah, ids);
    HapticFeedback.selectionClick();
    if (mounted) Navigator.of(context).pop(ids.length);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(quranCollectionsProvider);
    final list = async.value;
    if (list != null && _selected == null) {
      _selected = {
        for (final c in list)
          if (c.contains(widget.ayah)) c.id,
      };
    }

    final Widget body;
    if (_creating) {
      body = QuranCollectionEditor(
        key: const ValueKey('create'),
        onBack: () => setState(() => _creating = false),
        onClose: () => Navigator.of(context).pop(),
        onDone: (c) => setState(() {
          _creating = false;
          _selected = {...?_selected, c.id};
        }),
      );
    } else if (list == null) {
      body = const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      body = _pickView(context, list);
    }
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        child: body,
      ),
    );
  }

  Widget _pickView(BuildContext context, List<QuranCollection> list) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final selected = _selected ?? const <String>{};
    final firstTime = list.isEmpty;
    final key = quranCollectionNameKey(_query);
    final shown = [
      for (final c in sortQuranCollections(list, QuranCollectionSort.custom))
        if (key.isEmpty || quranCollectionNameKey(c.name).contains(key)) c,
    ];
    final count = selected.length + _suggested.length;
    final maxList = MediaQuery.sizeOf(context).height * 0.45;

    return Padding(
      key: const ValueKey('pick'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: tokens.quranSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.folder_outlined,
                  color: tokens.quranInk,
                  size: 28,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.quranAddToCollection,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      quranShortAyahLabel(context, widget.ayah),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.close,
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: tokens.quranInk),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            onPressed: () => setState(() => _creating = true),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              foregroundColor: tokens.textPrimary,
              side: BorderSide(color: tokens.quranAccent),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              alignment: AlignmentDirectional.centerStart,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            ),
            child: Row(
              children: [
                Icon(Icons.add_circle_outline_rounded, color: tokens.quranInk),
                Container(
                  width: 1,
                  height: 24,
                  margin: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  color: tokens.quranAccent.withValues(alpha: 0.5),
                ),
                Text(
                  l10n.quranNewCollection,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.quranMyCollections,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (count > 0)
                Text(
                  l10n.quranCollectionsSelected(context.qn(count)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
            ],
          ),
          if (firstTime) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.quranSuggestedCollectionsHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.textSecondary,
              ),
            ),
          ],
          if (list.length >= _searchFrom) ...[
            const SizedBox(height: AppSpacing.sm),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                hintText: l10n.quranSearchCollections,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxList),
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                if (firstTime)
                  for (final s in QuranSuggestedCollection.values)
                    _CollectionRow(
                      icon: s.icon,
                      color: s.color,
                      name: quranSuggestedName(l10n, s),
                      subtitle: null,
                      selected: _suggested.contains(s),
                      onTap: () => setState(() {
                        if (!_suggested.remove(s)) _suggested.add(s);
                      }),
                    )
                else if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Text(
                      l10n.quranNoCollectionMatch,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  )
                else
                  for (final c in shown)
                    _CollectionRow(
                      icon: c.icon,
                      color: c.color,
                      name: c.name,
                      subtitle: l10n.quranCollectionAyahCount(
                        context.qn(c.count),
                      ),
                      selected: selected.contains(c.id),
                      onTap: () => setState(() {
                        final next = {...selected};
                        if (!next.remove(c.id)) next.add(c.id);
                        _selected = next;
                      }),
                    ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          QuranPrimaryButton(
            icon: Icons.check_rounded,
            label: l10n.quranSaveChoice,
            onPressed: _saving ? null : () => _save(list),
          ),
        ],
      ),
    );
  }
}

/// A row of screen 02: icon, name, count and a tick; the whole row taps.
class _CollectionRow extends StatelessWidget {
  const _CollectionRow({
    required this.icon,
    required this.color,
    required this.name,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final QuranCollectionIcon icon;
  final AppMarkColor color;
  final String name;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Semantics(
        checked: selected,
        button: true,
        child: Material(
          color: selected ? tokens.quranSoft : tokens.cardBackground,
          borderRadius: BorderRadius.circular(AppRadius.lg + 2),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg + 2),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  QuranCollectionTile(icon: icon, color: color, size: 40),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  ExcludeSemantics(
                    child: Checkbox(
                      value: selected,
                      onChanged: (_) => onTap(),
                      activeColor: tokens.quranAccent,
                      checkColor: tokens.quranOnAccent,
                      side: BorderSide(color: tokens.quranInk, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                    ),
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

/// Screen 03: name, icon and colour with a live preview. Makes a new
/// collection, or saves [editing]; [onDone] gets the saved one. [onBack]
/// (inside screen 02) shows a back arrow.
class QuranCollectionEditor extends ConsumerStatefulWidget {
  const QuranCollectionEditor({
    required this.onDone,
    required this.onClose,
    this.onBack,
    this.editing,
    super.key,
  });

  final QuranCollection? editing;
  final ValueChanged<QuranCollection> onDone;
  final VoidCallback onClose;
  final VoidCallback? onBack;

  @override
  ConsumerState<QuranCollectionEditor> createState() =>
      _QuranCollectionEditorState();
}

class _QuranCollectionEditorState extends ConsumerState<QuranCollectionEditor> {
  late final _name = TextEditingController(text: widget.editing?.name ?? '');
  late QuranCollectionIcon _icon =
      widget.editing?.icon ?? QuranCollectionIcon.folder;
  late AppMarkColor _color = widget.editing?.color ?? AppMarkColor.gold;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    final store = ref.read(quranReaderStoreProvider);
    final editing = widget.editing;
    QuranCollection? saved;
    if (editing == null) {
      saved = await store.createCollection(
        name: _name.text,
        icon: _icon,
        color: _color,
      );
    } else if (await store.updateCollection(
      editing.id,
      name: _name.text,
      icon: _icon,
      color: _color,
    )) {
      saved = editing.copyWith(
        name: _name.text.trim(),
        icon: _icon,
        color: _color,
      );
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved != null) widget.onDone(saved);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final list = ref.watch(quranCollectionsProvider).value ?? const [];
    final name = _name.text.trim();
    final taken =
        name.isNotEmpty &&
        quranCollectionNameTaken(list, name, exceptId: widget.editing?.id);
    final canSave = name.isNotEmpty && !taken && !_saving;
    final editing = widget.editing != null;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(
        text,
        style: theme.textTheme.titleMedium?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (widget.onBack != null)
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: widget.onBack,
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: tokens.quranInk,
                    ),
                  )
                else
                  const SizedBox(width: 48),
                Expanded(
                  child: Text(
                    editing
                        ? l10n.quranEditCollection
                        : l10n.quranNewCollection,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.close,
                  onPressed: widget.onClose,
                  icon: Icon(Icons.close_rounded, color: tokens.quranInk),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            // Live preview.
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: tokens.markSoft(_color),
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: tokens.cardBackground.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      quranCollectionIconData(_icon, filled: true),
                      color: tokens.markInk(_color),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      name.isEmpty ? l10n.quranCollectionNameHint : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: name.isEmpty
                            ? tokens.textSecondary
                            : tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            label(l10n.quranCollectionName),
            TextField(
              controller: _name,
              autofocus: !editing,
              maxLength: quranCollectionNameMax,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (canSave) _submit();
              },
              decoration: InputDecoration(
                hintText: l10n.quranCollectionNameHint,
                errorText: taken ? l10n.quranCollectionNameTaken : null,
                counterText: '',
                suffixIcon: _name.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l10n.quranClearText,
                        onPressed: _name.clear,
                        icon: const Icon(Icons.cancel_rounded),
                      ),
              ),
            ),
            label(l10n.quranCollectionIcon),
            Row(
              children: [
                for (final i in QuranCollectionIcon.picks)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: _IconTile(
                        icon: i,
                        color: _color,
                        selected: i == _icon,
                        label: quranCollectionIconLabel(l10n, i),
                        onTap: () => setState(() => _icon = i),
                      ),
                    ),
                  ),
              ],
            ),
            label(l10n.quranCollectionColor),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final c in AppMarkColor.values)
                  _ColorDot(
                    color: c,
                    selected: c == _color,
                    label: quranMarkColorLabel(l10n, c),
                    onTap: () => setState(() => _color = c),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            QuranPrimaryButton(
              icon: editing ? Icons.check_rounded : Icons.add_rounded,
              label: editing ? l10n.quranSaveChoice : l10n.quranCreate,
              onPressed: canSave ? _submit : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    required this.color,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final QuranCollectionIcon icon;
  final AppMarkColor color;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1,
        child: Material(
          color: selected ? tokens.markSoft(color) : tokens.cardBackgroundSoft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg + 2),
            side: BorderSide(
              color: selected ? tokens.markColor(color) : tokens.borderColor,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg + 2),
            onTap: onTap,
            child: Icon(
              quranCollectionIconData(icon, filled: selected),
              color: selected ? tokens.markInk(color) : tokens.textPrimary,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final AppMarkColor color;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final fill = tokens.markColor(color);
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 48,
          height: 48,
          padding: EdgeInsets.all(selected ? 3 : 0),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: selected ? Border.all(color: fill, width: 2) : null,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
            child: selected
                ? Icon(Icons.check_rounded, color: tokens.markOn(color))
                : null,
          ),
        ),
      ),
    );
  }
}

/// The full-width filled button at the foot of the Quran's sheets
/// ("সংরক্ষণ করুন", "তৈরি করুন").
class QuranPrimaryButton extends StatelessWidget {
  const QuranPrimaryButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: tokens.quranAccent,
        foregroundColor: tokens.quranOnAccent,
        disabledBackgroundColor: tokens.quranAccent.withValues(alpha: 0.35),
        disabledForegroundColor: tokens.quranOnAccent.withValues(alpha: 0.6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        textStyle: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
      icon: Icon(icon),
      label: Text(label),
    );
  }
}

/// "আল-ফাতিহা • আয়াত ২".
String quranShortAyahLabel(BuildContext context, QuranRef ref) {
  final l10n = AppLocalizations.of(context);
  return '${context.surahName(ref.surah)} • '
      '${l10n.quranAyahN(context.qn(ref.ayah))}';
}
