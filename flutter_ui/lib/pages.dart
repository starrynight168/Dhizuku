import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:prism_ui/icons/icons.dart' show Glyph, GlyphIcon, Glyphs;
import 'package:prism_ui/prism_ui.dart' as prism;

import 'api.dart';
import 'app_components.dart';
import 'app_motion.dart';
import 'app_navigation.dart';
import 'app_typography.dart';
import 'appearance.dart';
import 'glyphs.dart';
import 'licenses_page.dart';
import 'press_feedback.dart';
import 'texts.dart';

Widget _packageGlyphIcon(
  BuildContext context,
  Object? bytes, {
  required Glyph fallback,
  double size = 48,
}) {
  final colors = prism.Theme.of(context).colorScheme;
  return SizedBox.square(
    dimension: size,
    child: bytes is Uint8List
        ? ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.24),
            child: Image.memory(
              bytes,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => GlyphIcon(
                fallback,
                size: size * 0.62,
                color: colors.onSurfaceVariant,
              ),
            ),
          )
        : GlyphIcon(fallback, size: size * 0.62, color: colors.onSurfaceVariant),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({
    required this.data,
    required this.active,
    required this.onRefresh,
    required this.onNavigate,
    super.key,
  });

  final Map<String, dynamic> data;
  final bool active;
  final Future<void> Function() onRefresh;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final owner = data['isOwner'] == true;
    final profile = data['isProfileOwner'] == true;
    final actions =
        <({Glyph glyph, String title, String? subtitle, VoidCallback onTap})>[];
    if (owner) {
      actions.addAll([
        (
          glyph: DhizukuGlyphs.apps,
          title: tr(context, 'manage_apps'),
          subtitle: tr(context, 'api_access'),
          onTap: () => onNavigate(1),
        ),
        (
          glyph: DhizukuGlyphs.users,
          title: tr(context, 'manage_users'),
          subtitle: tr(context, 'accounts'),
          onTap: () => onNavigate(2),
        ),
        (
          glyph: DhizukuGlyphs.settings,
          title: tr(context, 'open_settings'),
          subtitle: null,
          onTap: () => onNavigate(3),
        ),
        if (data['canTransferOwnership'] != false)
          (
            glyph: DhizukuGlyphs.swap,
            title: tr(context, 'activate_dhizuku'),
            subtitle: tr(context, 'activation_info'),
            onTap: () => _openActivation(context, 'dhizuku'),
          ),
        (
          glyph: DhizukuGlyphs.verified,
          title: tr(context, 'deactivate'),
          subtitle: null,
          onTap: () => _deactivate(context),
        ),
      ]);
    } else {
      actions.addAll([
        (
          glyph: DhizukuGlyphs.verified,
          title: tr(context, 'activate_shizuku'),
          subtitle: tr(context, 'activation_info'),
          onTap: () => _openActivation(context, 'shizuku'),
        ),
        (
          glyph: DhizukuGlyphs.logs,
          title: tr(context, 'adb_help'),
          subtitle: tr(context, 'adb_command'),
          onTap: () => _showAdbHelp(context),
        ),
        (
          glyph: DhizukuGlyphs.users,
          title: tr(context, 'manage_users'),
          subtitle: tr(context, 'accounts'),
          onTap: () => onNavigate(2),
        ),
      ]);
    }
    actions.insert(0, (
      glyph: DhizukuGlyphs.logs,
      title: tr(context, 'command_console'),
      subtitle: tr(context, 'command_console_subtitle'),
      onTap: () => Navigator.of(
        context,
      ).push<void>(dhizukuPageRoute<void>((_) => const CommandConsolePage())),
    ));
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: DhizukuRefreshView(
            onRefresh: onRefresh,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                constraints.maxWidth >= 720 ? 28 : 16,
                12,
                constraints.maxWidth >= 720 ? 28 : 16,
                24,
              ),
              children: [
                DhizukuAnimatedEntry(
                  index: 0,
                  active: active,
                  child: _DashboardCard(
                    child: _StatusPanel(
                      owner: owner,
                      title: owner
                          ? tr(context, profile ? 'profile_owner' : 'owner')
                          : tr(context, 'not_activated'),
                      description: owner
                          ? null
                          : tr(context, 'activation_info'),
                      onOpenApps: () => onNavigate(1),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                DhizukuAnimatedEntry(
                  index: 1,
                  active: active,
                  child: _DashboardCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                          child: Row(
                            spacing: 8,
                            children: [
                              GlyphIcon(
                                DhizukuGlyphs.dashboard,
                                size: 18,
                                color: prism.Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              Expanded(
                                child: Text(
                                  tr(context, 'quick_actions'),
                                  style: prism.AppTextStyle.headline.of(context).copyWith(
                                        fontWeight:
                                            AppTypography.adjustFontWeight(
                                              FontWeight.w600,
                                            ),
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (
                          var index = 0;
                          index < actions.length;
                          index++
                        ) ...[
                          DhizukuAnimatedEntry(
                            index: index + 2,
                            active: active,
                            child: _HomeActionCard(
                              glyph: actions[index].glyph,
                              title: actions[index].title,
                              subtitle: actions[index].subtitle,
                              onTap: actions[index].onTap,
                            ),
                          ),
                          if (index < actions.length - 1)
                            const DhizukuDivider(indent: 76, endIndent: 20),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _adminComponent() => 'com.rosan.dhizuku/.server.DhizukuDAReceiver';

  void _showAdbHelp(BuildContext context) {
    showDhizukuDialog<void>(
      context,
      (context) => prism.AlertDialog(
        title: tr(context, 'adb_help'),
        actions: [
          DhizukuTextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr(context, 'confirm')),
          ),
        ],
        child: prism.SelectableText(
          'adb shell dpm set-device-owner ${_adminComponent()}',
        ),
      ),
    );
  }

  Future<void> _openActivation(BuildContext context, String mode) async {
    final activated = await Navigator.of(context).push<bool>(
      dhizukuPageRoute<bool>((_) => ActivationPage(initialMode: mode)),
    );
    if (activated == true) await onRefresh();
  }

  Future<void> _deactivate(BuildContext context) async {
    final confirm = await showDhizukuDialog<bool>(
      context,
      (context) => prism.AlertDialog(
        title: tr(context, 'deactivate'),
        destructive: true,
        actions: [
          DhizukuTextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          DhizukuTextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'confirm')),
          ),
        ],
        child: Text(tr(context, 'deactivate_text')),
      ),
    );
    if (confirm == true) {
      try {
        await DhizukuApi.deactivateOwner();
        await onRefresh();
      } catch (error) {
        if (context.mounted) {
          showDhizukuBanner(
            context,
            '${tr(context, 'error')}: $error',
            level: prism.BannerLevel.error,
          );
        }
      }
    }
  }
}

class CommandConsolePage extends StatefulWidget {
  const CommandConsolePage({super.key});

  @override
  State<CommandConsolePage> createState() => _CommandConsolePageState();
}

class _CommandConsolePageState extends State<CommandConsolePage> {
  final _commandController = TextEditingController();
  final _scrollController = ScrollController();
  List<Map<String, dynamic>> _favorites = [];
  Map<String, dynamic>? _result;
  String? _error;
  bool _loadingFavorites = true;
  bool _running = false;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  @override
  void dispose() {
    _commandController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadFavorites() async {
    try {
      final favorites = await DhizukuApi.getCommandFavorites();
      if (mounted) setState(() => _favorites = favorites);
    } catch (error) {
      if (mounted) _showMessage('$error');
    } finally {
      if (mounted) setState(() => _loadingFavorites = false);
    }
  }

  Future<bool> _saveFavorites(List<Map<String, dynamic>> favorites) async {
    final stored = favorites
        .map(
          (favorite) => <String, String>{
            'id': favorite['id'].toString(),
            'name': favorite['name'].toString(),
            'command': favorite['command'].toString(),
          },
        )
        .toList();
    try {
      await DhizukuApi.saveCommandFavorites(stored);
      if (mounted) setState(() => _favorites = favorites);
      return true;
    } catch (error) {
      if (mounted) _showMessage('$error');
      return false;
    }
  }

  Future<void> _run([String? command]) async {
    final value = (command ?? _commandController.text).trim();
    if (value.isEmpty || _running) return;
    setState(() {
      _running = true;
      _result = null;
      _error = null;
    });
    try {
      final result = await DhizukuApi.runShellCommand(value);
      if (mounted) setState(() => _result = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<Map<String, String>?> _editFavorite({
    Map<String, dynamic>? favorite,
  }) async {
    final nameController = TextEditingController(
      text: favorite?['name']?.toString() ?? '',
    );
    final commandController = TextEditingController(
      text: favorite?['command']?.toString() ?? _commandController.text,
    );
    final formKey = GlobalKey<FormState>();
    final value = await showDhizukuDialog<Map<String, String>>(
      context,
      (dialogContext) => prism.AlertDialog(
        title: tr(
          dialogContext,
          favorite == null ? 'command_save_favorite' : 'command_edit_favorite',
        ),
        actions: [
          DhizukuTextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'cancel')),
          ),
          DhizukuTextButton(
            onPressed: () {
              if (formKey.currentState?.validate() != true) return;
              Navigator.pop(dialogContext, {
                'name': nameController.text.trim(),
                'command': commandController.text.trim(),
              });
            },
            child: Text(tr(dialogContext, 'save')),
          ),
        ],
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.55,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DhizukuLabeledField(
                    labelText: tr(dialogContext, 'command_name'),
                    child: prism.TextFormField(
                      controller: nameController,
                      autofocus: favorite == null,
                      textInputAction: TextInputAction.next,
                      decoration: prism.InputDecoration(
                        hintText: tr(dialogContext, 'command_name_hint'),
                        filled: true,
                        fillColor: prism.Theme.of(dialogContext)
                            .colorScheme
                            .surfaceContainerHigh,
                      ),
                      validator: (text) => text?.trim().isNotEmpty == true
                          ? null
                          : tr(dialogContext, 'command_required'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DhizukuLabeledField(
                    labelText: tr(dialogContext, 'command_input'),
                    child: prism.TextFormField(
                      controller: commandController,
                      minLines: 2,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      decoration: prism.InputDecoration(
                        hintText: tr(dialogContext, 'command_hint'),
                        filled: true,
                        fillColor: prism.Theme.of(dialogContext)
                            .colorScheme
                            .surfaceContainerHigh,
                      ),
                      validator: (text) => text?.trim().isNotEmpty == true
                          ? null
                          : tr(dialogContext, 'command_required'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    nameController.dispose();
    commandController.dispose();
    return value;
  }

  Future<void> _saveCurrentCommand({Map<String, dynamic>? favorite}) async {
    final value = await _editFavorite(favorite: favorite);
    if (value == null) return;
    final id =
        favorite?['id']?.toString() ??
        DateTime.now().microsecondsSinceEpoch.toString();
    final updated = [..._favorites];
    final index = updated.indexWhere((item) => item['id'] == id);
    final item = <String, dynamic>{
      'id': id,
      'name': value['name'],
      'command': value['command'],
    };
    if (index < 0) {
      updated.insert(0, item);
    } else {
      updated[index] = item;
    }
    final saved = await _saveFavorites(updated);
    if (saved && mounted) _showMessage(tr(context, 'command_favorite_saved'));
  }

  Future<void> _deleteFavorite(Map<String, dynamic> favorite) async {
    final confirmed = await showDhizukuDialog<bool>(
      context,
      (dialogContext) => prism.AlertDialog(
        title: tr(dialogContext, 'command_delete_title'),
        destructive: true,
        actions: [
          DhizukuTextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(tr(dialogContext, 'cancel')),
          ),
          DhizukuTextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(tr(dialogContext, 'command_delete_favorite')),
          ),
        ],
        child: Text(tr(dialogContext, 'command_delete_body')),
      ),
    );
    if (confirmed != true) return;
    final saved = await _saveFavorites(
      _favorites.where((item) => item['id'] != favorite['id']).toList(),
    );
    if (saved && mounted) _showMessage(tr(context, 'command_favorite_deleted'));
  }

  Future<void> _showFavoriteActions(Map<String, dynamic> favorite) async {
    final action = await showDhizukuDialog<String>(
      context,
      (dialogContext) => prism.AlertDialog(
        title: tr(dialogContext, 'more_options'),
        actions: [
          DhizukuTextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(tr(dialogContext, 'cancel')),
          ),
        ],
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DhizukuListRow(
              leading: const GlyphIcon(DhizukuGlyphs.edit),
              title: Text(tr(dialogContext, 'command_edit_favorite')),
              onPressed: () => Navigator.pop(dialogContext, 'edit'),
            ),
            const DhizukuDivider(height: 1),
            DhizukuListRow(
              leading: GlyphIcon(
                DhizukuGlyphs.delete,
                color: prism.Theme.of(dialogContext).colorScheme.error,
              ),
              title: Text(
                tr(dialogContext, 'command_delete_favorite'),
                style: TextStyle(
                  color: prism.Theme.of(dialogContext).colorScheme.error,
                ),
              ),
              onPressed: () => Navigator.pop(dialogContext, 'delete'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'edit') {
      await _saveCurrentCommand(favorite: favorite);
    } else if (action == 'delete') {
      await _deleteFavorite(favorite);
    }
  }

  void _selectFavorite(Map<String, dynamic> favorite) {
    final command = favorite['command'].toString();
    setState(() {
      _commandController.value = TextEditingValue(
        text: command,
        selection: TextSelection.collapsed(offset: command.length),
      );
      _result = null;
      _error = null;
    });
    _scrollController.animateTo(
      0,
      duration: AppMotion.listScrollDuration,
      curve: AppMotion.enterCurve,
    );
    _showMessage(tr(context, 'command_select_favorite'));
  }

  String _outputText() {
    if (_error != null) return _error!;
    final stdout = (_result?['stdout']?.toString() ?? '').trimRight();
    final stderr = (_result?['stderr']?.toString() ?? '').trimRight();
    return [
      if (stdout.isNotEmpty) stdout,
      if (stderr.isNotEmpty) '${tr(context, 'command_stderr')}:\n$stderr',
      if (stdout.isEmpty && stderr.isEmpty) tr(context, 'command_empty_output'),
    ].join('\n\n');
  }

  Future<void> _copyOutput() async {
    final exitCode = _result?['exitCode'];
    final errorLines = _error == null ? null : <String>[_error!];
    final content = [
      ...?errorLines,
      if (_result?['stdout']?.toString().isNotEmpty == true)
        _result!['stdout'].toString(),
      if (_result?['stderr']?.toString().isNotEmpty == true)
        '${tr(context, 'command_stderr')}:\n${_result!['stderr']}',
      if (exitCode != null)
        tr(context, 'command_exit_code').replaceAll('{code}', '$exitCode'),
    ].join('\n\n');
    await Clipboard.setData(ClipboardData(text: content));
    if (mounted) _showMessage(tr(context, 'command_output_copied'));
  }

  void _showMessage(String message) {
    showDhizukuBanner(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final colors = prism.Theme.of(context).colorScheme;
    final output = _outputText();
    return DhizukuScaffold(
      appBar: DhizukuAppBar(title: Text(tr(context, 'command_console'))),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          _DashboardCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr(context, 'command_requirements'),
                  style: prism.AppTextStyle.callout.of(context).copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                Text(
                  tr(context, 'command_security_note'),
                  style: prism.AppTextStyle.footnote.of(context).copyWith(color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 18),
                DhizukuLabeledField(
                  labelText: tr(context, 'command_input'),
                  child: prism.TextField(
                    controller: _commandController,
                    onChanged: (_) => setState(() {}),
                    minLines: 2,
                    maxLines: 6,
                    keyboardType: TextInputType.multiline,
                    style: const TextStyle(fontFamily: 'monospace'),
                    decoration: prism.InputDecoration(
                      hintText: tr(context, 'command_hint'),
                      filled: true,
                      fillColor: colors.surfaceContainerHigh,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                DhizukuPressSurface(
                  fill: colors.primary,
                  shape: prism.AppShape.all(28),
                  onPressed: _running || _commandController.text.trim().isEmpty
                      ? null
                      : _run,
                  childFills: true,
                  minimum: const BoxConstraints(minHeight: 54),
                  child: Center(
                    child: _running
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              prism.ActivityIndicator(
                                size: 19,
                                color: colors.onPrimary,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                tr(context, 'command_running'),
                                style: TextStyle(color: colors.onPrimary),
                              ),
                            ],
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GlyphIcon(
                                DhizukuGlyphs.play,
                                color: colors.onPrimary,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                tr(context, 'command_run'),
                                style: TextStyle(color: colors.onPrimary),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: DhizukuTextButton(
                    onPressed: _commandController.text.trim().isEmpty
                        ? null
                        : _saveCurrentCommand,
                    child: Text(tr(context, 'command_add_favorite')),
                  ),
                ),
              ],
            ),
          ),
          if (_result != null || _error != null) ...[
            const SizedBox(height: 12),
            _DashboardCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr(context, 'command_output'),
                          style: prism.AppTextStyle.headline.of(context),
                        ),
                      ),
                      DhizukuIconButton(
                        tooltip: tr(context, 'command_copy_output'),
                        onPressed: _copyOutput,
                        icon: const GlyphIcon(Glyphs.copy),
                      ),
                    ],
                  ),
                  if (_result?['exitCode'] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        tr(
                          context,
                          'command_exit_code',
                        ).replaceAll('{code}', '${_result!['exitCode']}'),
                        style: prism.AppTextStyle.footnote.of(context).copyWith(
                          color: (_result!['exitCode'] as num) == 0
                              ? colors.onSurfaceVariant
                              : colors.error,
                        ),
                      ),
                    ),
                  prism.SelectableText(
                    output,
                    style: prism.AppTextStyle.footnote.of(context).copyWith(
                      fontFamily: 'monospace',
                      color: _error == null ? colors.onSurface : colors.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _DashboardCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 8, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr(context, 'command_favorites'),
                          style: prism.AppTextStyle.headline.of(context),
                        ),
                      ),
                      DhizukuIconButton(
                        tooltip: tr(context, 'command_add_favorite'),
                        onPressed: _saveCurrentCommand,
                        icon: const GlyphIcon(DhizukuGlyphs.add),
                      ),
                    ],
                  ),
                ),
                if (_loadingFavorites)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: prism.ActivityIndicator(),
                  )
                else if (_favorites.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        tr(context, 'command_favorites_empty'),
                        style: prism.AppTextStyle.callout.of(context).copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  for (var index = 0; index < _favorites.length; index++) ...[
                    DhizukuListRow(
                      leading: GlyphIcon(
                        DhizukuGlyphs.bookmark,
                        color: colors.onSurfaceVariant,
                      ),
                      title: Text(_favorites[index]['name'].toString()),
                      subtitle: Text(
                        _favorites[index]['command'].toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          DhizukuIconButton(
                            tooltip: tr(context, 'command_run'),
                            onPressed: () =>
                                _run(_favorites[index]['command'].toString()),
                            icon: const GlyphIcon(DhizukuGlyphs.play),
                          ),
                          DhizukuIconButton(
                            tooltip: tr(context, 'more_options'),
                            onPressed: () =>
                                _showFavoriteActions(_favorites[index]),
                            icon: const GlyphIcon(Glyphs.more),
                          ),
                        ],
                      ),
                      onPressed: () => _selectFavorite(_favorites[index]),
                    ),
                    if (index < _favorites.length - 1)
                      const DhizukuDivider(indent: 72, endIndent: 20, height: 1),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = prism.Theme.of(context).colorScheme;
    final shadows = colorScheme.brightness == Brightness.dark
        ? const [
            BoxShadow(
              color: Color(0x80000000),
              offset: Offset(0, 1),
              blurRadius: 2,
            ),
            BoxShadow(
              color: Color(0x8c000000),
              offset: Offset(0, 10),
              blurRadius: 23.8,
              spreadRadius: -6,
            ),
          ]
        : const [
            BoxShadow(
              color: Color(0x0d000000),
              offset: Offset(0, 0.5),
              blurRadius: 0.37,
            ),
            BoxShadow(
              color: Color(0x0a000000),
              offset: Offset(0, 2),
              blurRadius: 4.7,
            ),
            BoxShadow(
              color: Color(0x17000000),
              offset: Offset(0, 12),
              blurRadius: 26.8,
              spreadRadius: -6,
            ),
          ];
    return Container(
      decoration: ShapeDecoration(
        color: prism.SurfaceLevel.card.colorOf(colorScheme),
        shape: prism.AppShape.all(34),
        shadows: shadows,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({
    required this.owner,
    required this.title,
    required this.description,
    required this.onOpenApps,
  });

  final bool owner;
  final String title;
  final String? description;
  final VoidCallback onOpenApps;

  @override
  Widget build(BuildContext context) {
    final colorScheme = prism.Theme.of(context).colorScheme;
    final foreground = colorScheme.onSurface;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.rectangle,
                borderRadius: BorderRadius.circular(18),
              ),
              child: GlyphIcon(
                owner ? DhizukuGlyphs.verified : DhizukuGlyphs.dashboard,
                color: colorScheme.onPrimaryContainer,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dhizuku',
                    style: prism.AppTextStyle.subheadline.of(context, emphasized: true).copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 3),
                  AnimatedSwitcher(
                    duration: AppMotion.dashboardStatusDuration,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.12),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Text(
                      title,
                      key: ValueKey(title),
                      style: prism.AppTextStyle.title2.of(context, emphasized: true).copyWith(
                            color: foreground,
                            fontWeight: AppTypography.adjustFontWeight(
                              FontWeight.w600,
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (description != null) ...[
          const SizedBox(height: 20),
          Text(
            description!,
            style: prism.AppTextStyle.callout.of(context).copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
        if (owner) ...[
          const SizedBox(height: 16),
          DhizukuPressSurface(
            fill: owner ? colorScheme.primaryContainer : prism.Colors.transparent,
            shape: prism.AppShape.xl,
            look: owner ? prism.PressLook.tint : prism.PressLook.none,
            onPressed: owner ? onOpenApps : null,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                GlyphIcon(
                  owner ? DhizukuGlyphs.verified : DhizukuGlyphs.logs,
                  size: 18,
                  color: owner
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        owner
                            ? tr(context, 'activated')
                            : tr(context, 'not_activated'),
                        style: prism.AppTextStyle.subheadline.of(context, emphasized: true).copyWith(
                          color: owner
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (owner)
                        Text(
                          tr(context, 'view_authorized_apps'),
                          style: prism.AppTextStyle.caption2.of(context).copyWith(color: colorScheme.onPrimaryContainer),
                        ),
                    ],
                  ),
                ),
                if (owner)
                  GlyphIcon(
                    Glyphs.chevronForward,
                    color: colorScheme.onPrimaryContainer,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HomeActionCard extends StatelessWidget {
  const _HomeActionCard({
    required this.glyph,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  final Glyph glyph;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = prism.Theme.of(context).colorScheme;
    return DhizukuPressSurface(
      fill: prism.Colors.transparent,
      shape: prism.AppShape.xl,
      onPressed: onTap,
      childFills: true,
      child: prism.ListRow(
        leading: GlyphIcon(
          glyph,
          size: 20,
          color: colorScheme.onSurfaceVariant,
        ),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!),
        trailing: GlyphIcon(
          Glyphs.chevronForward,
          size: 18,
          color: colorScheme.onSurfaceVariant,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        minHeight: subtitle == null ? 64 : 72,
      ),
    );
  }
}

class AppManagementPage extends StatefulWidget {
  const AppManagementPage({
    required this.active,
    required this.onError,
    super.key,
  });

  final bool active;
  final void Function(Object error) onError;

  @override
  State<AppManagementPage> createState() => _AppManagementPageState();
}

class _AppManagementPageState extends State<AppManagementPage> {
  late Future<List<Map<String, dynamic>>> _apps = DhizukuApi.getApps();
  String _query = '';
  final Set<String> _pendingChanges = {};

  void _reload() => setState(() => _apps = DhizukuApi.getApps());

  Future<void> _set(Map<String, dynamic> app, String key, bool value) async {
    final operation = '${app['uid']}:$key';
    if (_pendingChanges.contains(operation)) return;
    final previous = app[key] == true;
    final previousEnabled = app['enabled'] == true;
    setState(() {
      _pendingChanges.add(operation);
      app[key] = value;
      if (key == 'blocked' && value) {
        app['enabled'] = false;
      }
    });
    try {
      await DhizukuApi.setAppPermission(app['uid'] as int, key, value);
    } catch (error) {
      if (mounted) {
        setState(() {
          app[key] = previous;
          if (key == 'blocked' && value) {
            app['enabled'] = previousEnabled;
          }
        });
        widget.onError(error);
      }
    } finally {
      if (mounted) setState(() => _pendingChanges.remove(operation));
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _apps,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _LoadError(error: snapshot.error!, onRetry: _reload);
          }
          if (!snapshot.hasData) {
            return const Center(child: prism.ActivityIndicator.page());
          }
          final apps = snapshot.data!.where((app) {
            final query = _query.toLowerCase();
            return app['label'].toString().toLowerCase().contains(query) ||
                app['packageName'].toString().toLowerCase().contains(query);
          }).toList();
          return Column(
            children: [
              DhizukuAnimatedEntry(
                index: 0,
                active: widget.active,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: prism.SearchField(
                    hintText: tr(context, 'search'),
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
              ),
              Expanded(
                child: apps.isEmpty
                    ? Center(child: Text(tr(context, 'no_apps')))
                    : DhizukuRefreshView(
                        onRefresh: () async => _reload(),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                          itemCount: apps.length,
                          itemBuilder: (context, index) {
                            final app = apps[index];
                            final blocked = app['blocked'] == true;
                            final icon = app['icon'];
                            return DhizukuAnimatedEntry(
                              key: ValueKey(app['packageName']),
                              index: index + 1,
                              active: widget.active,
                              animate: index < 8,
                              child: DhizukuCard(
                                margin: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      child: prism.ListRow(
                                        leading: icon is Uint8List
                                            ? ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                child: Image.memory(
                                                  icon,
                                                  width: 48,
                                                  height: 48,
                                                  fit: BoxFit.cover,
                                                  gaplessPlayback: true,
                                                  errorBuilder: (_, _, _) =>
                                                      const GlyphIcon(
                                                        DhizukuGlyphs.android,
                                                        size: 40,
                                                      ),
                                                ),
                                              )
                                            : Container(
                                                width: 40,
                                                height: 40,
                                                decoration: ShapeDecoration(
                                                  color: prism.Theme.of(context)
                                                      .colorScheme
                                                      .surfaceContainerHighest,
                                                  shape: prism.AppShape.circle,
                                                ),
                                                alignment: Alignment.center,
                                                child: GlyphIcon(
                                                  DhizukuGlyphs.android,
                                                  size: 22,
                                                  color: prism.Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                ),
                                              ),
                                        title: Text(app['label'].toString()),
                                        subtitle: Text(
                                          app['packageName'].toString(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                        ),
                                        minHeight: 80,
                                      ),
                                    ),
                                    const DhizukuDivider(indent: 20, endIndent: 20),
                                    DhizukuSwitchRow(
                                      title: tr(context, 'api_access'),
                                      value: app['enabled'] == true && !blocked,
                                      enabled:
                                          !blocked &&
                                          !_pendingChanges.contains(
                                            '${app['uid']}:enabled',
                                          ),
                                      onChanged: (value) =>
                                          _set(app, 'enabled', value),
                                    ),
                                    DhizukuSwitchRow(
                                      title: tr(context, 'blocked'),
                                      value: blocked,
                                      enabled: !_pendingChanges.contains(
                                        '${app['uid']}:blocked',
                                      ),
                                      onChanged: (value) =>
                                          _set(app, 'blocked', value),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      );
}

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({
    required this.active,
    required this.onError,
    super.key,
  });

  final bool active;
  final void Function(Object error) onError;

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  late Future<List<Map<String, dynamic>>> _users = DhizukuApi.getUsers();

  void _reload() => setState(() => _users = DhizukuApi.getUsers());

  Future<void> _remove(Map<String, dynamic> user) async {
    final failedMessage = tr(context, 'operation_failed');
    final confirm = await showDhizukuDialog<bool>(
      context,
      (context) => prism.AlertDialog(
        title: tr(context, 'remove_user'),
        destructive: true,
        actions: [
          DhizukuTextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          DhizukuTextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'remove')),
          ),
        ],
        child: Text('${user['name']}\n\n${tr(context, 'delete_user_warning')}'),
      ),
    );
    if (confirm != true) return;
    try {
      final removed = await DhizukuApi.removeUser(user['id'] as int);
      if (!removed) {
        if (mounted) _showActionError(context, failedMessage);
        return;
      }
      if (mounted) _reload();
    } catch (error) {
      widget.onError(error);
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _users,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _LoadError(error: snapshot.error!, onRetry: _reload);
          }
          if (!snapshot.hasData) {
            return const Center(child: prism.ActivityIndicator.page());
          }
          final users = snapshot.data!;
          return DhizukuRefreshView(
            onRefresh: () async => _reload(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    DhizukuAnimatedEntry(
                      index: 0,
                      active: widget.active,
                      child: DhizukuCard(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: ShapeDecoration(
                                  color: prism.Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                                  shape: prism.AppShape.lg,
                                ),
                                child: GlyphIcon(
                                  DhizukuGlyphs.users,
                                  color: prism.Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr(context, 'users_title'),
                                      style: prism.AppTextStyle.headline.of(
                                        context,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      tr(context, 'users_description'),
                                      style: prism.AppTextStyle.footnote
                                          .of(context)
                                          .copyWith(
                                            color: prism.Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: ShapeDecoration(
                                  color: prism.Theme.of(context)
                                      .colorScheme
                                      .secondaryContainer,
                                  shape: prism.AppShape.full,
                                ),
                                child: Text(
                                  tr(context, 'user_count').replaceAll(
                                    '{count}',
                                    users.length.toString(),
                                  ),
                                  style: prism.AppTextStyle.caption1.of(context, emphasized: true).copyWith(
                                        color: prism.Theme.of(context)
                                            .colorScheme
                                            .onSecondaryContainer,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    DhizukuSectionTitle(tr(context, 'users_list')),
                    if (users.isEmpty)
                      DhizukuCard(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(child: Text(tr(context, 'no_users'))),
                        ),
                      ),
                    for (var index = 0; index < users.length; index++)
                      _userDhizukuCard(context, users[index], index),
                  ],
                ),
              ),
            ),
          );
        },
      );

  Widget _userDhizukuCard(BuildContext context, Map<String, dynamic> user, int index) {
    final current = user['current'] == true;
    final id = user['id'] as int;
    return DhizukuAnimatedEntry(
      key: ValueKey(id),
      index: index + 1,
      active: widget.active,
      animate: index < 8,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: DhizukuCard(
          child: Row(
            children: [
              Expanded(
                child: DhizukuListRow(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: ShapeDecoration(
                      color: current
                          ? prism.Theme.of(context).colorScheme.primaryContainer
                          : prism.Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                      shape: prism.AppShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: GlyphIcon(
                      DhizukuGlyphs.person,
                      size: 22,
                      color: current
                          ? prism.Theme.of(context)
                              .colorScheme
                              .onPrimaryContainer
                          : prism.Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                    ),
                  ),
                  title: Text(user['name'].toString()),
                  subtitle: Text(
                    tr(context, 'user_id').replaceAll('{id}', id.toString()),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    dhizukuPageRoute<void>(
                      (_) => AccountManagementPage(user: user),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (current)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: ShapeDecoration(
                            color: prism.Theme.of(context)
                                .colorScheme
                                .secondaryContainer,
                            shape: prism.AppShape.full,
                          ),
                          child: Text(
                            tr(context, 'current_user'),
                            style: prism.AppTextStyle.caption2.of(context).copyWith(
                                  color: prism.Theme.of(context)
                                      .colorScheme
                                      .onSecondaryContainer,
                                ),
                          ),
                        ),
                      GlyphIcon(
                        Glyphs.chevronForward,
                        color: prism.Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
              if (!current)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: prism.Tooltip(
                    message: tr(context, 'remove_user_action'),
                    child: DhizukuPressSurface(
                      fill: prism.Colors.transparent,
                      shape: prism.AppShape.full,
                      look: prism.PressLook.tint,
                      onPressed: () => _remove(user),
                      minimum: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      child: GlyphIcon(
                        Glyphs.more,
                        color: prism.Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.settings,
    required this.appearance,
    required this.active,
    required this.onChanged,
    super.key,
  });

  final Map<String, dynamic> settings;
  final AppearanceSettings appearance;
  final bool active;
  final ValueChanged<Map<String, dynamic>> onChanged;

  Future<void> _toggle(BuildContext context, String key, bool value) async {
    if (key == 'allowOwnershipChanges' && value) {
      final confirmed = await showDhizukuDialog<bool>(
        context,
        (dialogContext) => prism.AlertDialog(
          title: tr(dialogContext, 'allow_ownership_changes_confirm_title'),
          destructive: true,
          actions: [
            DhizukuTextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(tr(dialogContext, 'cancel')),
            ),
            DhizukuTextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(tr(dialogContext, 'confirm')),
            ),
          ],
          child: Text(tr(dialogContext, 'allow_ownership_changes_confirm_dsp')),
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }
    try {
      onChanged(await DhizukuApi.setSetting(key, value));
    } catch (error) {
      if (context.mounted) {
        if (key == 'biometricEnabled' &&
            error is PlatformException &&
            error.code == 'biometric_unavailable') {
          showDhizukuBanner(
            context,
            tr(context, 'biometric_unavailable'),
            level: prism.BannerLevel.error,
          );
        } else {
          _showActionError(context, error);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
    children: [
      DhizukuAnimatedEntry(
        index: 0,
        active: active,
        child: DhizukuCard(
          child: DhizukuListRow(
            leading: const GlyphIcon(DhizukuGlyphs.palette),
            title: Text(tr(context, 'appearance_group')),
            subtitle: Text(tr(context, 'appearance_summary')),
            trailing: const GlyphIcon(Glyphs.chevronForward),
            onPressed: () => Navigator.of(context).push(
              dhizukuPageRoute<void>(
                (_) => AppearanceSettingsPage(appearance: appearance),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      DhizukuAnimatedEntry(
        index: 1,
        active: active,
        child: DhizukuCard(
          child: DhizukuListRow(
            leading: const GlyphIcon(DhizukuGlyphs.book),
            title: Text(tr(context, 'user_guide')),
            subtitle: Text(tr(context, 'guide_intro')),
            trailing: const GlyphIcon(Glyphs.chevronForward),
            onPressed: () =>
                Navigator.of(context)
                    .push(dhizukuPageRoute<void>((_) => const UserGuidePage())),
          ),
        ),
      ),
      const SizedBox(height: 24),
      DhizukuSectionTitle(tr(context, 'preferences_group')),
      DhizukuAnimatedEntry(
        index: 2,
        active: active,
        child: DhizukuCard(
          child: Column(
            children: [
              DhizukuSwitchRow(
                title: tr(context, 'dhizuku_enabled'),
                value: settings['dhizukuEnabled'] == true,
                onChanged: (value) => _toggle(context, 'dhizukuEnabled', value),
              ),
              const DhizukuDivider(indent: 16, endIndent: 16),
              DhizukuSwitchRow(
                title: tr(context, 'whitelist'),
                subtitle: tr(context, 'api_access'),
                value: settings['whitelistMode'] == true,
                onChanged: (value) => _toggle(context, 'whitelistMode', value),
              ),
              const DhizukuDivider(indent: 16, endIndent: 16),
              DhizukuSwitchRow(
                title: tr(context, 'hide_donate'),
                value: settings['donateButtonHidden'] == true,
                onChanged: (value) =>
                    _toggle(context, 'donateButtonHidden', value),
              ),
              const DhizukuDivider(indent: 16, endIndent: 16),
              DhizukuSwitchRow(
                title: tr(context, 'allow_ownership_changes'),
                subtitle: tr(context, 'allow_ownership_changes_dsp'),
                value: settings['allowOwnershipChanges'] == true,
                onChanged: (value) =>
                    _toggle(context, 'allowOwnershipChanges', value),
              ),
              const DhizukuDivider(indent: 16, endIndent: 16),
              DhizukuSwitchRow(
                title: tr(context, 'biometric_permission'),
                subtitle: tr(context, 'biometric_permission_dsp'),
                value: settings['biometricEnabled'] == true,
                onChanged: (value) =>
                    _toggle(context, 'biometricEnabled', value),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 24),
      DhizukuSectionTitle(tr(context, 'about_group')),
      DhizukuAnimatedEntry(
        index: 3,
        active: active,
        child: DhizukuCard(
          child: Column(
            children: [
              DhizukuListRow(
                leading: const GlyphIcon(DhizukuGlyphs.battery),
                title: Text(tr(context, 'battery_optimization')),
                trailing: const GlyphIcon(Glyphs.chevronForward),
                onPressed: DhizukuApi.requestIgnoreBatteryOptimization,
              ),
              const DhizukuDivider(indent: 16, endIndent: 16),
              DhizukuListRow(
                leading: const GlyphIcon(DhizukuGlyphs.heart),
                title: Text(tr(context, 'donate')),
                trailing: const GlyphIcon(DhizukuGlyphs.openInNew),
                onPressed: () =>
                    openDhizukuUrl(context, tr(context, 'donation_url')),
              ),
              const DhizukuDivider(indent: 16, endIndent: 16),
              DhizukuListRow(
                leading: const GlyphIcon(DhizukuGlyphs.description),
                title: Text(tr(context, 'terms')),
                trailing: const GlyphIcon(DhizukuGlyphs.openInNew),
                onPressed: () => openDhizukuUrl(
                  context,
                  'https://iamr0s.github.io/Dhizuku/TERMS.html',
                ),
              ),
              const DhizukuDivider(indent: 16, endIndent: 16),
              DhizukuListRow(
                leading: const GlyphIcon(DhizukuGlyphs.privacy),
                title: Text(tr(context, 'privacy')),
                trailing: const GlyphIcon(DhizukuGlyphs.openInNew),
                onPressed: () => openDhizukuUrl(
                  context,
                  'https://iamr0s.github.io/Dhizuku/PRIVACY.html',
                ),
              ),
              const DhizukuDivider(indent: 16, endIndent: 16),
              DhizukuListRow(
                leading: const GlyphIcon(DhizukuGlyphs.extension),
                title: Text(tr(context, 'open_source_licenses')),
                trailing: const GlyphIcon(Glyphs.chevronForward),
                onPressed: () => Navigator.of(context).push(
                  dhizukuPageRoute<void>(
                    (_) => const OpenSourceLicensesPage(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class UserGuidePage extends StatelessWidget {
  const UserGuidePage({super.key});

  Future<void> _openAccounts(BuildContext context) async {
    try {
      final opened = await DhizukuApi.openSystemAccountSettings();
      if (!opened && context.mounted) {
        _showActionError(context, tr(context, 'system_accounts_unavailable'));
      }
    } catch (error) {
      if (context.mounted) _showActionError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => DhizukuScaffold(
    appBar: DhizukuAppBar(title: Text(tr(context, 'user_guide'))),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        _GuideSection(
          index: 0,
          title: tr(context, 'guide_apps_title'),
          body: tr(context, 'guide_apps_body'),
        ),
        _GuideSection(
          index: 1,
          title: tr(context, 'guide_accounts_title'),
          body: tr(context, 'guide_accounts_body'),
          action: DhizukuTonalButton(
            onPressed: () => _openAccounts(context),
            icon: const GlyphIcon(DhizukuGlyphs.settings),
            label: Text(tr(context, 'guide_open_accounts')),
          ),
        ),
        _GuideSection(
          index: 2,
          title: tr(context, 'guide_activation_title'),
          body: tr(context, 'guide_activation_body'),
        ),
      ],
    ),
  );
}

class _GuideSection extends StatelessWidget {
  const _GuideSection({
    required this.index,
    required this.title,
    required this.body,
    this.action,
  });

  final int index;
  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => DhizukuAnimatedEntry(
    index: index,
    child: DhizukuCard(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: prism.AppTextStyle.headline.of(context)),
            const SizedBox(height: 12),
            Text(body, style: prism.AppTextStyle.body.of(context)),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    ),
  );
}

class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({required this.appearance, super.key});

  final AppearanceSettings appearance;

  @override
  Widget build(BuildContext context) => DhizukuScaffold(
    appBar: DhizukuAppBar(title: Text(tr(context, 'appearance_group'))),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            DhizukuAnimatedEntry(
              index: 0,
              child: _AppearanceSettingsCard(appearance: appearance),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AppearanceSettingsCard extends StatelessWidget {
  const _AppearanceSettingsCard({required this.appearance});

  final AppearanceSettings appearance;

  Future<void> _update(
    BuildContext context,
    Future<void> Function() change,
  ) async {
    try {
      await change();
    } catch (error) {
      if (context.mounted) _showActionError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = prism.Theme.of(context).colorScheme;
    final colorStyle = prism.ColorStyle.values.firstWhere(
      (style) => style.name == appearance.colorStyle,
      orElse: () => prism.ColorStyle.vivid,
    );
    final preview = prism.seededColorScheme(
      seedColor: appearance.activeSeedColor,
      brightness: colors.brightness,
      style: colorStyle,
    );
    final colorOptions = <({String label, int color, bool system})>[
      if (appearance.systemSeedColor case final systemColor?)
        (label: 'theme_system', color: systemColor, system: true),
      (label: 'theme_blue', color: 0xff007aff, system: false),
      (label: 'theme_purple', color: 0xff6750a4, system: false),
      (label: 'theme_teal', color: 0xff008c8c, system: false),
      (label: 'theme_green', color: 0xff386a20, system: false),
      (label: 'theme_orange', color: 0xffa05b00, system: false),
      (label: 'theme_rose', color: 0xffb3265e, system: false),
      (label: 'theme_indigo', color: 0xff4f5bb5, system: false),
      (label: 'theme_cyan', color: 0xff008b9a, system: false),
      (label: 'theme_mint', color: 0xff26745a, system: false),
      (label: 'theme_red', color: 0xffb3261e, system: false),
      (label: 'theme_amber', color: 0xff8a6200, system: false),
      (label: 'theme_graphite', color: 0xff59636e, system: false),
    ];
    return DhizukuCard(
      shape: prism.AppShape.xxl.copyWith(
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedContainer(
              duration: AppMotion.themePreviewDuration,
              curve: AppMotion.enterCurve,
              decoration: ShapeDecoration(
                color: preview.primaryContainer,
                shape: prism.AppShape.xl,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: AppMotion.themePreviewDuration,
                    width: 42,
                    height: 42,
                    decoration: ShapeDecoration(
                      color: preview.primary,
                      shape: prism.AppShape.lg,
                    ),
                    child: GlyphIcon(
                      DhizukuGlyphs.sparkle,
                      color: preview.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(context, 'theme_preview'),
                          style: prism.AppTextStyle.subheadline.of(context, emphasized: true).copyWith(color: preview.onPrimaryContainer),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr(context, 'theme_preview_subtitle'),
                          style: prism.AppTextStyle.footnote.of(context).copyWith(color: preview.onPrimaryContainer),
                        ),
                      ],
                    ),
                  ),
                  DecoratedBox(
                    decoration: ShapeDecoration(
                      color: preview.primary,
                      shape: prism.AppShape.lg,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Text(
                        tr(context, 'theme_preview_button'),
                        style: prism.AppTextStyle.subheadline.of(context, emphasized: true).copyWith(color: preview.onPrimary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            DhizukuSectionTitle(tr(context, 'theme_mode')),
            SizedBox(
              width: double.infinity,
              child: _ThemeSegmentedControl<prism.ThemeMode>(
                segments: [
                  (prism.ThemeMode.system, tr(context, 'theme_system')),
                  (prism.ThemeMode.light, tr(context, 'theme_light')),
                  (prism.ThemeMode.dark, tr(context, 'theme_dark')),
                ],
                value: appearance.themeMode,
                onChanged: (value) => unawaited(
                  _update(context, () => appearance.update(themeMode: value)),
                ),
              ),
            ),
            const SizedBox(height: 20),
            DhizukuSectionTitle(tr(context, 'theme_color')),
            _ThemeColorSelector(
              options: [
                for (final option in colorOptions)
                  (
                    label: tr(context, option.label),
                    color: Color(option.color),
                    icon: option.system ? DhizukuGlyphs.sparkle : null,
                  ),
              ],
              selectedIndex: colorOptions.indexWhere(
                (option) => option.system
                    ? appearance.useSystemColor
                    : !appearance.useSystemColor &&
                          appearance.seedColor == option.color,
              ),
              onSelected: (index) {
                final option = colorOptions[index];
                unawaited(
                  _update(
                    context,
                    () => appearance.update(
                      useSystemColor: option.system,
                      seedColor: option.color,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            DhizukuSectionTitle(tr(context, 'theme_color_style')),
            SizedBox(
              width: double.infinity,
              child: _ThemeSegmentedControl<String>(
                segments: [
                  for (final style in prism.ColorStyle.values)
                    (style.name, tr(context, 'style_${style.name}')),
                ],
                value: appearance.colorStyle,
                onChanged: (value) => unawaited(
                  _update(context, () => appearance.update(colorStyle: value)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ThemeSegmentedControl<T> extends StatelessWidget {
  const _ThemeSegmentedControl({
    required this.segments,
    required this.value,
    required this.onChanged,
  });

  final List<(T, String)> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = prism.Theme.of(context).colorScheme;
    final count = segments.length;
    final index = segments.indexWhere((segment) => segment.$1 == value);
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: colors.surfaceContainerHigh,
        shape: prism.AppShape.full.copyWith(
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      child: Stack(
        children: [
          if (index >= 0)
            AnimatedAlign(
              duration: AppMotion.appearanceSelectionDuration,
              curve: AppMotion.appearanceSelectionCurve,
              alignment: AlignmentDirectional(
                count == 1 ? 0 : index * 2 / (count - 1) - 1,
                0,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / count,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: colors.primary,
                    shape: prism.AppShape.full,
                  ),
                ),
              ),
            ),
          Row(
            children: [
              for (final (option, label) in segments)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final selected = option == value;
                      return DhizukuPressSurface(
                        fill: prism.Colors.transparent,
                        shape: prism.AppShape.full,
                        look: selected
                            ? prism.PressLook.none
                            : prism.PressLook.tint,
                        childFills: true,
                        onPressed: selected ? null : () => onChanged(option),
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: AppMotion.themeLabelDuration,
                            style:
                                prism.AppTextStyle.subheadline.of(context, emphasized: true)
                                    .copyWith(
                                      color: selected
                                          ? colors.onPrimary
                                          : colors.onSurfaceVariant,
                                      fontWeight:
                                          AppTypography.adjustFontWeight(
                                            selected
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                          ),
                                    ),
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ThemeColorSelector extends StatelessWidget {
  const _ThemeColorSelector({
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<({String label, Color color, Glyph? icon})> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();
    final colors = prism.Theme.of(context).colorScheme;
    final count = options.length;
    final selected = selectedIndex.clamp(0, count - 1);
    return LayoutBuilder(
      builder: (context, constraints) {
        final minContentWidth = count * 76.0;
        final contentWidth = constraints.maxWidth > minContentWidth
            ? constraints.maxWidth
            : minContentWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: contentWidth,
            height: 88,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: ShapeDecoration(
                color: colors.surfaceContainerHigh,
                shape: prism.AppShape.full.copyWith(
                  side: BorderSide(color: colors.outlineVariant),
                ),
              ),
              child: Stack(
                children: [
                  AnimatedAlign(
                    duration: AppMotion.appearanceSelectionDuration,
                    curve: AppMotion.appearanceSelectionCurve,
                    alignment: AlignmentDirectional(
                      count == 1 ? 0 : selected * 2 / (count - 1) - 1,
                      0,
                    ),
                    child: FractionallySizedBox(
                      widthFactor: 1 / count,
                      heightFactor: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: colors.primary,
                            shape: prism.AppShape.full,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (var index = 0; index < count; index++)
                        Expanded(
                          child: _ThemeColorOption(
                            option: options[index],
                            selected: index == selected,
                            onPressed: () => onSelected(index),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ThemeColorOption extends StatelessWidget {
  const _ThemeColorOption({
    required this.option,
    required this.selected,
    required this.onPressed,
  });

  final ({String label, Color color, Glyph? icon}) option;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = prism.Theme.of(context).colorScheme;
    return DhizukuPressSurface(
      fill: prism.Colors.transparent,
      shape: prism.AppShape.full,
      look: prism.PressLook.none,
      minimum: const BoxConstraints(minHeight: 76),
      onPressed: selected ? null : onPressed,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedScale(
            duration: AppMotion.appearanceSelectionDuration,
            curve: AppMotion.appearanceSelectionCurve,
            scale: selected ? 1 : 0.88,
            child: AnimatedContainer(
              duration: AppMotion.appearanceSelectionDuration,
              curve: AppMotion.appearanceSelectionCurve,
              width: 30,
              height: 30,
              decoration: ShapeDecoration(
                color: option.color,
                shape: prism.AppShape.circle.copyWith(
                  side: BorderSide(
                    color: selected ? colors.onPrimary : prism.Colors.transparent,
                    width: 2,
                  ),
                ),
              ),
              child: option.icon == null
                  ? null
                  : GlyphIcon(
                      option.icon!,
                      size: 16,
                      color: selected
                          ? colors.onPrimary
                          : option.color.computeLuminance() < 0.5
                          ? prism.Colors.white
                          : prism.Colors.black,
                    ),
            ),
          ),
          const SizedBox(height: 4),
          AnimatedDefaultTextStyle(
            duration: AppMotion.appearanceSelectionDuration,
            curve: AppMotion.appearanceSelectionCurve,
            style: prism.AppTextStyle.caption2.of(context).copyWith(
              color: selected ? colors.onPrimary : colors.onSurfaceVariant,
              fontWeight: AppTypography.adjustFontWeight(
                selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
            child: Text(
              option.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class AccountManagementPage extends StatefulWidget {
  const AccountManagementPage({required this.user, super.key});

  final Map<String, dynamic> user;

  @override
  State<AccountManagementPage> createState() => _AccountManagementPageState();
}

class _AccountManagementPageState extends State<AccountManagementPage>
    with WidgetsBindingObserver {
  late Future<Map<String, dynamic>> _data = _load();
  bool _refreshOnResume = false;
  bool _bulkBusy = false;
  int _bulkProgress = 0;
  int _bulkTotal = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _refreshOnResume && mounted) {
      _refreshOnResume = false;
      _reload();
    }
  }

  Future<Map<String, dynamic>> _load() =>
      DhizukuApi.getAccountData(widget.user['id'] as int);

  void _reload() => setState(() => _data = _load());

  String _accountProviderLabel(Map<String, dynamic> account) {
    final provider = account['providerLabel']?.toString() ?? '';
    if (provider.isNotEmpty && provider.toLowerCase() != 'null') {
      return tr(context, 'account_from').replaceAll('{provider}', provider);
    }
    final type = account['type']?.toString() ?? '';
    return tr(
      context,
      'account_type',
    ).replaceAll('{type}', type.isEmpty ? '—' : type);
  }

  String _accountName(Map<String, dynamic> account) {
    return account['hasKnownName'] == true
        ? account['name'].toString()
        : tr(context, 'account_name_hidden');
  }

  List<Map<String, dynamic>> _uniqueAuthenticatorApps(
    List<Map<String, dynamic>> authenticators,
  ) {
    final apps = <String, Map<String, dynamic>>{};
    for (final authenticator in authenticators) {
      final packageName = authenticator['packageName']?.toString() ?? '';
      if (packageName.isNotEmpty) {
        apps.putIfAbsent(packageName, () => authenticator);
      }
    }
    return apps.values.toList(growable: false);
  }

  String _authenticatorLabel(Map<String, dynamic> item) {
    final label = item['label']?.toString() ?? '';
    final cleanLabel = label
        .replaceFirst(RegExp(r'\s*-\s*null$', caseSensitive: false), '')
        .trim();
    return cleanLabel.isEmpty || cleanLabel.toLowerCase() == 'null'
        ? item['packageName'].toString()
        : cleanLabel;
  }

  Future<void> _openSystemAccounts() async {
    _refreshOnResume = true;
    try {
      final opened = await DhizukuApi.openSystemAccountSettings();
      if (!opened) {
        _refreshOnResume = false;
        if (mounted) {
          _showActionError(context, tr(context, 'system_accounts_unavailable'));
        }
      }
    } catch (error) {
      _refreshOnResume = false;
      if (mounted) _showActionError(context, error);
    }
  }

  Future<void> _toggleAuthenticator(
    Map<String, dynamic> item,
    bool enabled,
  ) async {
    final failedMessage = tr(context, 'operation_failed');
    try {
      final updated = await _setAuthenticatorEnabled(item, enabled);
      if (!updated) throw StateError(failedMessage);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) _showActionError(context, error);
    }
  }

  Future<bool> _setAuthenticatorEnabled(
    Map<String, dynamic> item,
    bool enabled,
  ) => DhizukuApi.setAuthenticatorEnabled(
    userId: widget.user['id'] as int,
    packageName: item['packageName'].toString(),
    label: item['label'].toString(),
    type: item['type'].toString(),
    enabled: enabled,
  );

  Future<void> _setAllAuthenticatorApps(
    List<Map<String, dynamic>> apps, {
    required bool enabled,
  }) async {
    if (_bulkBusy) return;
    final targets = apps
        .where((item) => (item['frozen'] == true) != !enabled)
        .toList(growable: false);
    if (targets.isEmpty) return;

    setState(() {
      _bulkBusy = true;
      _bulkProgress = 0;
      _bulkTotal = targets.length;
    });

    var succeeded = 0;
    var failed = 0;
    for (final item in targets) {
      try {
        if (await _setAuthenticatorEnabled(item, enabled)) {
          succeeded++;
        } else {
          failed++;
        }
      } catch (_) {
        failed++;
      }
      if (mounted) setState(() => _bulkProgress++);
    }

    if (!mounted) return;
    setState(() => _bulkBusy = false);
    _reload();
    final message = tr(
      context,
      'bulk_freeze_result',
    ).replaceAll('{success}', '$succeeded').replaceAll('{failed}', '$failed');
    showDhizukuBanner(context, message);
  }

  Future<void> _removeAccount(Map<String, dynamic> account) async {
    if (account['hasKnownName'] != true) {
      final openSettings = await showDhizukuDialog<bool>(
        context,
        (context) => prism.AlertDialog(
          title: tr(context, 'account_name_hidden_title'),
          actions: [
            DhizukuTextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'cancel')),
            ),
            DhizukuTextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'guide_open_accounts')),
            ),
          ],
          child: Text(tr(context, 'account_name_hidden_body')),
        ),
      );
      if (openSettings == true) await _openSystemAccounts();
      return;
    }
    final failedMessage = tr(context, 'operation_failed');
    final confirm = await showDhizukuDialog<bool>(
      context,
      (context) => prism.AlertDialog(
        title: tr(context, 'remove_account'),
        destructive: true,
        actions: [
          DhizukuTextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          DhizukuTextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'remove')),
          ),
        ],
        child: Text(
          '${account['name']}\n\n${tr(context, 'remove_account_warning')}',
        ),
      ),
    );
    if (confirm == true) {
      try {
        final status = await DhizukuApi.removeAccount(account);
        if (status == 'removed') {
          _refreshOnResume = false;
          if (mounted) _reload();
        } else if (status == 'confirmation_required') {
          _refreshOnResume = true;
          if (mounted) {
            showDhizukuBanner(
              context,
              tr(context, 'account_confirmation_pending'),
            );
          }
        } else {
          if (mounted) _showActionError(context, failedMessage);
        }
      } catch (error) {
        if (mounted) _showActionError(context, error);
      }
    }
  }

  @override
  Widget build(BuildContext context) => DhizukuScaffold(
    appBar: DhizukuAppBar(
      title: Text(widget.user['name'].toString()),
      actions: [
        DhizukuIconButton(
          tooltip: tr(context, 'open_system_accounts'),
          onPressed: _openSystemAccounts,
          icon: const GlyphIcon(DhizukuGlyphs.settings),
        ),
      ],
    ),
    body: FutureBuilder<Map<String, dynamic>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _LoadError(error: snapshot.error!, onRetry: _reload);
        }
        if (!snapshot.hasData) {
          return const Center(child: prism.ActivityIndicator.page());
        }
        final value = snapshot.data!;
        final accounts = value['accounts'] as List<Map<String, dynamic>>;
        final authenticators =
            value['authenticators'] as List<Map<String, dynamic>>;
        final accountApps = _uniqueAuthenticatorApps(authenticators);
        final frozenCount = accountApps
            .where((item) => item['frozen'] == true)
            .length;
        final enabledCount = accountApps.length - frozenCount;
        return DhizukuRefreshView(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              DhizukuDescribedSectionTitle(
                title: tr(context, 'authenticators'),
                description: tr(context, 'authenticators_description'),
              ),
              if (accountApps.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(tr(context, 'no_data')),
                ),
              if (accountApps.isNotEmpty)
                DhizukuCard(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                tr(context, 'freeze_state_summary')
                                    .replaceAll('{frozen}', '$frozenCount')
                                    .replaceAll('{enabled}', '$enabledCount'),
                                style: prism.AppTextStyle.callout.of(context).copyWith(
                                      color: prism.Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ),
                            if (_bulkBusy)
                              SizedBox(
                                width: 88,
                                child: prism.LinearProgressIndicator(
                                  value: _bulkTotal == 0
                                      ? null
                                      : _bulkProgress / _bulkTotal,
                                  minHeight: 5,
                                ),
                              ),
                          ],
                        ),
                        if (_bulkBusy) ...[
                          const SizedBox(height: 6),
                          Text(
                            tr(context, 'bulk_freeze_progress')
                                .replaceAll('{current}', '$_bulkProgress')
                                .replaceAll('{total}', '$_bulkTotal'),
                            style: prism.AppTextStyle.footnote.of(context),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: DhizukuTonalButton(
                                onPressed: !_bulkBusy && enabledCount > 0
                                    ? () => _setAllAuthenticatorApps(
                                        accountApps,
                                        enabled: false,
                                      )
                                    : null,
                                icon: const GlyphIcon(DhizukuGlyphs.pause),
                                label: Text(tr(context, 'freeze_all')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DhizukuTonalButton(
                                onPressed: !_bulkBusy && frozenCount > 0
                                    ? () => _setAllAuthenticatorApps(
                                        accountApps,
                                        enabled: true,
                                      )
                                    : null,
                                icon: const GlyphIcon(DhizukuGlyphs.play),
                                label: Text(tr(context, 'unfreeze_all')),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              for (var index = 0; index < accountApps.length; index++)
                DhizukuAnimatedEntry(
                  key: ValueKey(
                    'authenticator-${accountApps[index]['packageName']}',
                  ),
                  index: index,
                  animate: index < 8,
                  child: DhizukuCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: DhizukuSwitchRow(
                      leading: _packageGlyphIcon(
                        context,
                        accountApps[index]['icon'],
                        fallback: DhizukuGlyphs.extension,
                        size: 44,
                      ),
                      title: _authenticatorLabel(accountApps[index]),
                      subtitle: accountApps[index]['packageName'].toString(),
                      value: accountApps[index]['frozen'] != true,
                      enabled: !_bulkBusy,
                      onChanged: (enabled) =>
                          _toggleAuthenticator(accountApps[index], enabled),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              DhizukuDescribedSectionTitle(
                title: tr(context, 'accounts'),
                description: tr(context, 'accounts_description'),
              ),
              if (accounts.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(tr(context, 'no_data')),
                ),
              for (var index = 0; index < accounts.length; index++)
                DhizukuAnimatedEntry(
                  key: ValueKey('account-${accounts[index]['name']}-$index'),
                  index: accountApps.length + index,
                  animate: index < 8,
                  child: DhizukuCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: DhizukuListRow(
                      leading: _packageGlyphIcon(
                        context,
                        accounts[index]['icon'],
                        fallback: DhizukuGlyphs.accountCircle,
                        size: 44,
                      ),
                      title: Text(
                        _accountName(accounts[index]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        _accountProviderLabel(accounts[index]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: prism.AppTextStyle.footnote.of(context).copyWith(
                          color: prism.Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: DhizukuTonalIconButton(
                        foregroundColor:
                            prism.Theme.of(context).colorScheme.error,
                        backgroundColor:
                            prism.Theme.of(context).colorScheme.errorContainer,
                        tooltip: tr(context, 'remove_account_tooltip'),
                        onPressed: () => _removeAccount(accounts[index]),
                        icon: const GlyphIcon(DhizukuGlyphs.delete),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _ActivationChoiceCards<T> extends StatefulWidget {
  const _ActivationChoiceCards({
    required this.choices,
    required this.value,
    required this.onChanged,
  });

  final List<(T, String, Glyph)> choices;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  State<_ActivationChoiceCards<T>> createState() =>
      _ActivationChoiceCardsState<T>();
}

class _ActivationChoiceCardsState<T> extends State<_ActivationChoiceCards<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _selectionScale =
      AnimationController.unbounded(vsync: this, value: 1);

  @override
  void didUpdateWidget(covariant _ActivationChoiceCards<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _selectionScale.value = 0.92;
      _selectionScale.animateWith(
        SpringSimulation(
          AppMotion.selectionSpring,
          _selectionScale.value,
          1,
          0,
        ),
      );
    }
  }

  @override
  void dispose() {
    _selectionScale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = prism.Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var index = 0; index < widget.choices.length; index++) ...[
          if (index > 0) const SizedBox(width: 12),
          Expanded(
            child: AnimatedBuilder(
              animation: _selectionScale,
              builder: (context, child) => Transform.scale(
                scale: widget.choices[index].$1 == widget.value
                    ? _selectionScale.value
                    : 1,
                child: child,
              ),
              child: Builder(
                builder: (context) {
                  final (value, label, icon) = widget.choices[index];
                  final selected = value == widget.value;
                  return AnimatedContainer(
                    duration: AppMotion.selectionCardDuration,
                    curve: AppMotion.enterCurve,
                    decoration: ShapeDecoration(
                      color: selected
                          ? colors.primaryContainer
                          : colors.surfaceContainerLow,
                      shape: prism.AppShape.xl,
                      shadows: selected
                          ? [
                              BoxShadow(
                                color: colors.primary.withValues(alpha: 0.12),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ]
                          : const [],
                    ),
                    child: DhizukuPressSurface(
                      fill: prism.Colors.transparent,
                      shape: prism.AppShape.xl,
                      look: selected
                          ? prism.PressLook.none
                          : prism.PressLook.tint,
                      selected: selected,
                      childFills: true,
                      onPressed: selected
                          ? () {}
                          : () {
                              HapticFeedback.selectionClick();
                              widget.onChanged(value);
                            },
                      padding: const EdgeInsets.all(12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 76),
                        child: Stack(
                          children: [
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedScale(
                                    scale: selected ? 1.08 : 1,
                                    duration: AppMotion.contentSwitchDuration,
                                    curve: AppMotion.activationSelectionCurve,
                                    child: GlyphIcon(
                                      icon,
                                      size: 24,
                                      color: selected
                                          ? colors.onPrimaryContainer
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    label,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: prism.AppTextStyle.subheadline.of(context, emphasized: true).copyWith(
                                          color: selected
                                              ? colors.onPrimaryContainer
                                              : colors.onSurface,
                                          fontWeight:
                                              AppTypography.adjustFontWeight(
                                                selected
                                                    ? FontWeight.w600
                                                    : FontWeight.w500,
                                              ),
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            Align(
                              alignment: AlignmentDirectional.topEnd,
                              child: AnimatedSwitcher(
                                duration: AppMotion.activationModeDuration,
                                transitionBuilder: (child, animation) =>
                                    ScaleTransition(
                                      scale: animation,
                                      child: FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      ),
                                    ),
                                child: selected
                                    ? GlyphIcon(
                                        DhizukuGlyphs.checkCircle,
                                        key: const ValueKey(true),
                                        size: 18,
                                        color: colors.primary,
                                      )
                                    : const SizedBox.square(
                                        key: ValueKey(false),
                                        dimension: 18,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class ActivationPage extends StatefulWidget {
  const ActivationPage({required this.initialMode, super.key});

  final String initialMode;

  @override
  State<ActivationPage> createState() => _ActivationPageState();
}

class _ActivationPageState extends State<ActivationPage> {
  late Future<List<Map<String, dynamic>>> _admins = DhizukuApi.getAdmins();
  String? _selected;
  String _ownerType = 'device';
  late String _mode = widget.initialMode;
  bool _busy = false;

  void _reload() => setState(() => _admins = DhizukuApi.getAdmins());

  String _adminKey(Map<String, dynamic> admin) =>
      '${admin['packageName']}/${admin['className']}';

  String? _currentAdminKey(List<Map<String, dynamic>> admins) {
    if (admins.isEmpty) return null;
    return admins.any((admin) => _adminKey(admin) == _selected)
        ? _selected
        : _adminKey(admins.first);
  }

  Future<void> _chooseAdmin(List<Map<String, dynamic>> admins) async {
    final selectedKey = _currentAdminKey(admins);
    if (selectedKey == null) return;
    final selected = await showDhizukuBottomSheet<String>(
      context,
      builder: (context) =>
          _AdminPickerSheet(admins: admins, selectedKey: selectedKey),
    );
    if (selected != null && mounted) {
      setState(() => _selected = selected);
    }
  }

  Future<void> _chooseOwnerType(String value) async {
    if (value != 'profile') {
      setState(() => _ownerType = value);
      return;
    }
    final confirmed = await showDhizukuDialog<bool>(
      context,
      (context) => prism.AlertDialog(
        title: tr(context, 'profile_owner_warning_title'),
        trailing: GlyphIcon(
          DhizukuGlyphs.warning,
          color: prism.Theme.of(context).colorScheme.tertiary,
        ),
        actions: [
          DhizukuTextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr(context, 'cancel')),
          ),
          DhizukuTextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(tr(context, 'confirm')),
          ),
        ],
        child: Text(tr(context, 'profile_owner_warning_dsp')),
      ),
    );
    if (confirmed == true && mounted) {
      setState(() => _ownerType = value);
    }
  }

  Future<void> _activate(List<Map<String, dynamic>> admins) async {
    if (_busy) return;
    final selectedKey = _currentAdminKey(admins);
    if (selectedKey == null) {
      showDhizukuBanner(
        context,
        tr(context, 'no_admins'),
        level: prism.BannerLevel.warning,
      );
      return;
    }
    final selected = admins.firstWhere(
      (item) => _adminKey(item) == selectedKey,
    );
    setState(() => _busy = true);
    if (_mode == 'shizuku' && _ownerType == 'device') {
      List<Map<String, dynamic>>? accountRows;
      try {
        accountRows =
            (await DhizukuApi.getAccountData(0))['accounts']
                as List<Map<String, dynamic>>;
      } catch (_) {}
      if (!mounted) return;
      if (accountRows?.isNotEmpty == true) {
        setState(() => _busy = false);
        final openAccounts = await showDhizukuDialog<bool>(
          context,
          (dialogContext) => prism.AlertDialog(
            title: tr(dialogContext, 'activation_failed'),
            actions: [
              DhizukuTextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(tr(dialogContext, 'cancel')),
              ),
              DhizukuTextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(tr(dialogContext, 'guide_open_accounts')),
              ),
            ],
            child: Text(
              tr(
                dialogContext,
                'activation_accounts_remaining',
              ).replaceAll('{count}', '${accountRows!.length}'),
            ),
          ),
        );
        if (openAccounts == true && mounted) {
          try {
            final opened = await DhizukuApi.openSystemAccountSettings();
            if (!opened && mounted) {
              _showActionError(
                context,
                tr(context, 'system_accounts_unavailable'),
              );
            }
          } catch (error) {
            if (mounted) _showActionError(context, error);
          }
        }
        return;
      }
    }
    bool? confirmed;
    try {
      confirmed = await showDhizukuDialog<bool>(
        context,
        (context) => prism.AlertDialog(
          title: tr(context, 'activate'),
          actions: [
            DhizukuTextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr(context, 'cancel')),
            ),
            DhizukuTextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(tr(context, 'confirm')),
            ),
          ],
          child: Text(
            tr(
              context,
              _mode == 'dhizuku'
                  ? 'activation_warning_dhizuku'
                  : _ownerType == 'profile'
                  ? 'activation_warning_shizuku_profile'
                  : 'activation_warning_shizuku_device',
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        showDhizukuBanner(
          context,
          '${tr(context, 'error')}: $error',
          level: prism.BannerLevel.error,
        );
      }
      return;
    }
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _busy = false);
      return;
    }
    var cancelRequested = false;
    var progressOpen = true;
    var retryAfterFailure = false;
    var openGuideAfterFailure = false;
    var openAccountsAfterFailure = false;
    unawaited(
      showDhizukuDialog<void>(
        context,
        (dialogContext) => PopScope(
          canPop: false,
          child: prism.AlertDialog(
            title: tr(dialogContext, 'activate'),
            actions: [
              DhizukuTextButton(
                onPressed: () async {
                  if (cancelRequested) return;
                  cancelRequested = true;
                  progressOpen = false;
                  try {
                    await DhizukuApi.cancelActivation();
                  } catch (_) {}
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                },
                child: Text(tr(dialogContext, 'cancel')),
              ),
            ],
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const prism.LinearProgressIndicator(),
                const SizedBox(height: 16),
                Text(tr(dialogContext, 'activation_running')),
              ],
            ),
          ),
        ),
        dismissible: false,
      ),
    );
    try {
      await DhizukuApi.activateOwner(
        packageName: selected['packageName'].toString(),
        className: selected['className'].toString(),
        ownerType: _ownerType,
        mode: _mode,
      );
      if (progressOpen && mounted) {
        progressOpen = false;
        Navigator.of(context).pop();
      }
      if (cancelRequested) {
        if (mounted) {
          showDhizukuBanner(context, tr(context, 'activation_cancelled'));
          _reload();
        }
        return;
      }
      if (!mounted) return;
      await showDhizukuDialog<void>(
        context,
        (dialogContext) => prism.AlertDialog(
          title: tr(dialogContext, 'activated'),
          actions: [
            DhizukuTextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(tr(dialogContext, 'finish')),
            ),
          ],
          child: Text(tr(dialogContext, 'activation_success')),
        ),
        dismissible: false,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        if (progressOpen) {
          progressOpen = false;
          Navigator.of(context).pop();
        }
        if (cancelRequested) {
          showDhizukuBanner(context, tr(context, 'activation_cancelled'));
          _reload();
          return;
        }
        final details = error.toString();
        final normalized = details.toLowerCase();
        final accountsRemain =
            normalized.contains('already some accounts') ||
            normalized.contains('accounts on the device');
        final action = await showDhizukuDialog<String>(
          context,
          (dialogContext) => prism.AlertDialog(
            title: tr(dialogContext, 'activation_failed'),
            actions: [
              DhizukuTextButton(
                onPressed: () => Navigator.pop(dialogContext, 'close'),
                child: Text(tr(dialogContext, 'cancel')),
              ),
              if (accountsRemain)
                DhizukuTextButton(
                  onPressed: () => Navigator.pop(dialogContext, 'accounts'),
                  child: Text(tr(dialogContext, 'guide_open_accounts')),
                ),
              DhizukuTextButton(
                onPressed: () => Navigator.pop(dialogContext, 'guide'),
                child: Text(tr(dialogContext, 'user_guide')),
              ),
              DhizukuTextButton(
                onPressed: () => Navigator.pop(dialogContext, 'retry'),
                child: Text(tr(dialogContext, 'retry')),
              ),
            ],
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  accountsRemain
                      ? tr(dialogContext, 'activation_accounts_blocked')
                      : tr(
                          dialogContext,
                          _mode == 'dhizuku'
                              ? 'activation_dhizuku_troubleshoot'
                              : 'activation_shizuku_troubleshoot',
                        ),
                ),
                const SizedBox(height: 12),
                Text(
                  tr(dialogContext, 'error_details'),
                  style: prism.AppTextStyle.subheadline.of(dialogContext, emphasized: true),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.22,
                  ),
                  child: SingleChildScrollView(
                    child: prism.SelectableText(
                      details,
                      style: prism.AppTextStyle.footnote.of(dialogContext),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: DhizukuTextButton(
                    onPressed: () => Navigator.pop(dialogContext, 'copy'),
                    child: Text(tr(dialogContext, 'copy_error')),
                  ),
                ),
              ],
            ),
          ),
        );
        retryAfterFailure = action == 'retry';
        openGuideAfterFailure = action == 'guide';
        openAccountsAfterFailure = action == 'accounts';
        if (action == 'copy') {
          await Clipboard.setData(ClipboardData(text: details));
          if (mounted) {
            showDhizukuBanner(context, tr(context, 'error_copied'));
          }
        }
      }
    } finally {
      if (progressOpen && mounted) Navigator.of(context).pop();
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (openAccountsAfterFailure) {
      final unavailableMessage = tr(context, 'system_accounts_unavailable');
      try {
        final opened = await DhizukuApi.openSystemAccountSettings();
        if (!opened && mounted) {
          _showActionError(context, unavailableMessage);
        }
      } catch (error) {
        if (mounted) _showActionError(context, error);
      }
    }
    if (!mounted) return;
    if (openGuideAfterFailure) {
      await Navigator.of(context)
          .push<void>(dhizukuPageRoute<void>((_) => const UserGuidePage()));
    }
    if (retryAfterFailure) await _activate(admins);
  }

  @override
  Widget build(BuildContext context) => DhizukuScaffold(
    appBar: DhizukuAppBar(title: Text(tr(context, 'activate'))),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _admins,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _LoadError(error: snapshot.error!, onRetry: _reload);
        }
        if (!snapshot.hasData) {
          return const Center(child: prism.ActivityIndicator.page());
        }
        final admins = snapshot.data!;
        if (admins.isEmpty) {
          return Center(child: Text(tr(context, 'no_admins')));
        }
        final currentSelection = _currentAdminKey(admins)!;
        final selectedAdmin = admins.firstWhere(
          (item) => _adminKey(item) == currentSelection,
        );
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DhizukuAnimatedEntry(
              index: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(context, 'activation_info'),
                    style: prism.AppTextStyle.body.of(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            DhizukuAnimatedEntry(
              index: 1,
              child: Column(
                children: [
                  DhizukuSectionTitle(tr(context, 'admin')),
                  DhizukuCard(
                    child: DhizukuListRow(
                      leading: _packageGlyphIcon(
                        context,
                        selectedAdmin['icon'],
                        fallback: DhizukuGlyphs.adminShield,
                        size: 44,
                      ),
                      title: Text(selectedAdmin['label'].toString()),
                      subtitle: Text(
                        selectedAdmin['packageName'].toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const GlyphIcon(Glyphs.chevronDown),
                      onPressed: () => _chooseAdmin(admins),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              alignment: Alignment.topCenter,
              duration: AppMotion.activationExpandDuration,
              curve: AppMotion.activationSelectionCurve,
              child: _mode == 'shizuku'
                  ? Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: DhizukuAnimatedEntry(
                        index: 2,
                        child: Column(
                          children: [
                            DhizukuSectionTitle(tr(context, 'owner_type')),
                            _ActivationChoiceCards<String>(
                              choices: [
                                (
                                  'device',
                                  tr(context, 'device'),
                                  DhizukuGlyphs.phoneAndroid,
                                ),
                                (
                                  'profile',
                                  tr(context, 'profile'),
                                  DhizukuGlyphs.workspaces,
                                ),
                              ],
                              value: _ownerType,
                              onChanged: _chooseOwnerType,
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 20),
            DhizukuAnimatedEntry(
              index: 3,
              child: Column(
                children: [
                  DhizukuSectionTitle(tr(context, 'activation_mode')),
                  _ActivationChoiceCards<String>(
                    choices: [
                      (
                        'dhizuku',
                        tr(context, 'dhizuku_mode'),
                        DhizukuGlyphs.shield,
                      ),
                      (
                        'shizuku',
                        tr(context, 'shizuku_mode'),
                        DhizukuGlyphs.terminal,
                      ),
                    ],
                    value: _mode,
                    onChanged: (value) => setState(() {
                      _mode = value;
                      if (_mode == 'dhizuku') _ownerType = 'device';
                    }),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      tr(
                        context,
                        _mode == 'dhizuku'
                            ? 'activation_dhizuku_detail'
                            : 'activation_shizuku_detail',
                      ),
                      style: prism.AppTextStyle.footnote.of(context).copyWith(
                        color: prism.Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            DhizukuAnimatedEntry(
              index: 4,
              child: DhizukuPressFeedback(
                enabled: !_busy,
                child: prism.FilledButton.icon(
                  onPressed: _busy ? null : () => _activate(admins),
                  style: prism.ButtonStyle.from(shape: const StadiumBorder()),
                  icon: AnimatedSwitcher(
                    duration: AppMotion.contentSwitchDuration,
                    child: _busy
                        ? prism.ActivityIndicator(
                            key: const ValueKey('busy'),
                            size: 18,
                            color: prism.Theme.of(context)
                                .colorScheme
                                .onPrimary,
                          )
                        : const GlyphIcon(
                            Glyphs.check,
                            key: ValueKey('ready'),
                          ),
                  ),
                  label: Text(tr(context, 'activate')),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _AdminPickerSheet extends StatelessWidget {
  const _AdminPickerSheet({required this.admins, required this.selectedKey});

  final List<Map<String, dynamic>> admins;
  final String selectedKey;

  @override
  Widget build(BuildContext context) {
    final colors = prism.Theme.of(context).colorScheme;
    return prism.Surface(
      color: colors.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 32,
                height: 4,
                decoration: ShapeDecoration(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.4),
                  shape: prism.AppShape.full,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(context, 'choose_admin_app'),
                        style: prism.AppTextStyle.title3.of(context, emphasized: true),
                      ),
                    ),
                    DhizukuIconButton(
                      tooltip: tr(context, 'cancel'),
                      onPressed: () => Navigator.pop(context),
                      icon: const GlyphIcon(Glyphs.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                  itemCount: admins.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, index) {
                    final admin = admins[index];
                    final key = '${admin['packageName']}/${admin['className']}';
                    final selected = key == selectedKey;
                    return DhizukuAnimatedEntry(
                      index: index,
                      animate: index < 8,
                      child: DhizukuPressSurface(
                        fill: selected
                            ? colors.secondaryContainer
                            : prism.Colors.transparent,
                        shape: prism.AppShape.xl,
                        look: prism.PressLook.tint,
                        onPressed: () => Navigator.pop(context, key),
                        childFills: true,
                        child: prism.ListRow(
                          leading: _packageGlyphIcon(
                            context,
                            admin['icon'],
                            fallback: DhizukuGlyphs.adminShield,
                            size: 44,
                          ),
                          title: Text(
                            admin['label'].toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            admin['packageName'].toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: selected
                              ? GlyphIcon(
                                  Glyphs.check,
                                  color: colors.onSecondaryContainer,
                                )
                              : null,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          minHeight: 72,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PermissionRequestPage extends StatefulWidget {
  const PermissionRequestPage({required this.data, super.key});

  final Map<String, dynamic> data;

  @override
  State<PermissionRequestPage> createState() => _PermissionRequestPageState();
}

class _PermissionRequestPageState extends State<PermissionRequestPage> {
  static const _duration = 15;
  late int _remaining = _duration;
  Timer? _timer;
  bool _responded = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _responded) return;
      setState(() => _remaining--);
      if (_remaining <= 0) _respond(false);
    });
  }

  Future<void> _respond(bool allow) async {
    if (_responded) return;
    _responded = true;
    _timer?.cancel();
    await DhizukuApi.respondPermission(allow);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DhizukuScaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: DhizukuAnimatedEntry(
              index: 0,
              child: DhizukuCard(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.data['icon'] is Uint8List)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            widget.data['icon'] as Uint8List,
                            width: 48,
                            height: 48,
                            errorBuilder: (_, _, _) => const GlyphIcon(
                              DhizukuGlyphs.privacy,
                              size: 40,
                            ),
                          ),
                        )
                      else
                        const GlyphIcon(DhizukuGlyphs.privacy, size: 40),
                      const SizedBox(height: 16),
                      Text(
                        '${widget.data['label'] ?? widget.data['packageName']} '
                        '${tr(context, 'permission_request_suffix')}',
                        style: prism.AppTextStyle.title3.of(context, emphasized: true),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.data['packageName']?.toString() ?? '',
                        style: prism.AppTextStyle.body.of(context),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 56,
                            child: prism.LinearProgressIndicator(
                              value: _remaining / _duration,
                              minHeight: 5,
                            ),
                          ),
                          const SizedBox(width: 10),
                          AnimatedSwitcher(
                            duration: AppMotion.contentSwitchDuration,
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.25),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: child,
                                  ),
                                ),
                            child: Text(
                              '$_remaining ${tr(context, 'auto_deny')}',
                              key: ValueKey(_remaining),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: DhizukuPressFeedback(
                          enabled: !_responded,
                          child: prism.FilledButton(
                            onPressed: _responded ? null : () => _respond(true),
                            child: Text(tr(context, 'allow')),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: DhizukuPressFeedback(
                          enabled: !_responded,
                          child: DhizukuTonalButton(
                            onPressed: _responded
                                ? null
                                : () => _respond(false),
                            label: Text(tr(context, 'deny')),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GlyphIcon(DhizukuGlyphs.cloudOff, size: 36),
          const SizedBox(height: 12),
          Text(error.toString(), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          prism.OutlinedButton.icon(
            onPressed: onRetry,
            icon: const GlyphIcon(DhizukuGlyphs.refresh),
            label: Text(tr(context, 'retry')),
          ),
        ],
      ),
    ),
  );
}

void _showActionError(BuildContext context, Object error) {
  showDhizukuBanner(
    context,
    '${tr(context, 'error')}: $error',
    level: prism.BannerLevel.error,
  );
}
