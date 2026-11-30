import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:provider/provider.dart';
import 'package:viper4windows/l10n/app_localizations.dart';
import 'package:viper4windows/models/viper_state.dart';
import 'package:viper4windows/theme/app_colors.dart';

class PresetPage extends StatefulWidget {
  const PresetPage({super.key});

  @override
  State<PresetPage> createState() => _PresetPageState();
}

class _PresetPageState extends State<PresetPage> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showRenameDialog(ViperState state, S l, String oldName) {
    final controller = TextEditingController(text: oldName);
    showDialog(
      context: context,
      builder: (ctx) => ContentDialog(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 200),
        title: Text(l.renameTitle),
        content: TextBox(
          controller: controller,
          placeholder: l.presetName,
          autofocus: true,
        ),
        actions: [
          Button(child: Text(l.cancel), onPressed: () => Navigator.pop(ctx)),
          FilledButton(
            onPressed: () {
              final newName = controller.text.trim();
              if (newName.isNotEmpty && newName != oldName) {
                state.renamePreset(oldName, newName);
              }
              Navigator.pop(ctx);
            },
            child: Text(l.save),
          ),
        ],
      ),
    );
  }

  void _confirmUpdate(ViperState state, S l, String name) {
    showDialog(
      context: context,
      builder: (ctx) => ContentDialog(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 200),
        title: Text(l.presetUpdateTitle),
        content: Text(l.presetUpdateConfirm(name)),
        actions: [
          Button(child: Text(l.cancel), onPressed: () => Navigator.pop(ctx)),
          FilledButton(
            onPressed: () {
              state.savePreset(name);
              Navigator.pop(ctx);
            },
            child: Text(l.update),
          ),
        ],
      ),
    );
  }

  void _confirmLoad(ViperState state, S l, String name) {
    showDialog(
      context: context,
      builder: (ctx) => ContentDialog(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 200),
        title: Text(l.presetLoadTitle),
        content: Text(l.presetLoadConfirm(name)),
        actions: [
          Button(child: Text(l.cancel), onPressed: () => Navigator.pop(ctx)),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              final result = state.loadPreset(name);
              if (result >= 0) {
                displayInfoBar(
                  context,
                  builder: (ctx, close) => InfoBar(
                    title: Text('${l.load}: $name'),
                    severity: InfoBarSeverity.success,
                    action: IconButton(
                      icon: const Icon(FluentIcons.clear),
                      onPressed: close,
                    ),
                  ),
                );
              }
            },
            child: Text(l.load),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(ViperState state, S l, String name) {
    showDialog(
      context: context,
      builder: (ctx) => ContentDialog(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 200),
        title: Text(l.presetDeleteTitle),
        content: Text(l.presetDeleteConfirm(name)),
        actions: [
          Button(child: Text(l.cancel), onPressed: () => Navigator.pop(ctx)),
          FilledButton(
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.all(const Color(0xFFCF6679)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              state.deletePreset(name);
            },
            child: Text(l.delete),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ViperState>();
    final l = S.of(context)!;
    final modeLabel = state.isCurrentDeviceHeadphone ? l.headphone : l.speaker;

    return ScaffoldPage.scrollable(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          l.pagePresets,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    l.saveCurrentSettings,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.enabledText,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      modeLabel,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextBox(
                      controller: _nameController,
                      placeholder: l.presetName,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.enabledText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final name = _nameController.text.trim();
                      if (name.isEmpty) return;
                      state.savePreset(name);
                      _nameController.clear();
                    },
                    child: Text(l.save),
                  ),
                  const SizedBox(width: 8),
                  Button(
                    onPressed: () async {
                      final files = await FilePicker.pickFiles(
                        dialogTitle: l.importPreset,
                        type: FileType.custom,
                        allowedExtensions: ['json'],
                      );
                      for (final file in files) {
                        if (file.path != null) state.importPreset(file.path!);
                      }
                    },
                    child: Text(l.importBtn),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Expander(
            initiallyExpanded: true,
            header: Row(
              children: [
                Text(
                  l.navPresets,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.enabledText,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(FluentIcons.refresh, size: 14),
                  onPressed: state.refreshFileLists,
                ),
              ],
            ),
            content: state.presetFiles.isEmpty
                ? Text(
                    l.selectPreset,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.disabledText,
                    ),
                  )
                : Column(
                    children: [
                      for (final preset in state.presetFiles)
                        _buildPresetRow(state, l, preset),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildPresetRow(ViperState state, S l, String name) {
    final info = state.presetInfo(name);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Expander(
        initiallyExpanded: false,
        header: Row(
          children: [
            Icon(
              FluentIcons.text_document_edit,
              size: 14,
              color: AppColors.subtitleText,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.enabledText,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Padding(
          padding: const EdgeInsets.only(left: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _infoRow('Created', _formatTimestamp(info?.createdAt ?? 0)),
              _infoRow('Updated', _formatTimestamp(info?.updatedAt ?? 0)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _actionButton(
                    icon: FluentIcons.download,
                    label: l.load,
                    onPressed: () => _confirmLoad(state, l, name),
                  ),
                  _actionButton(
                    icon: FluentIcons.sync,
                    label: l.update,
                    color: const Color(0xFFB794F6),
                    onPressed: () => _confirmUpdate(state, l, name),
                  ),
                  _actionButton(
                    icon: FluentIcons.folder_open,
                    label: 'Reveal',
                    color: const Color(0xFFB794F6),
                    onPressed: () => state.revealPreset(name),
                  ),
                  _actionButton(
                    icon: FluentIcons.edit,
                    label: l.renameTitle,
                    onPressed: () => _showRenameDialog(state, l, name),
                  ),
                  _actionButton(
                    icon: FluentIcons.delete,
                    label: l.delete,
                    onPressed: () => _confirmDelete(state, l, name),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    Color? color,
  }) {
    final activeColor =
        color ??
        (icon == FluentIcons.delete
            ? const Color(0xFFCF6679)
            : AppColors.accent);
    return GestureDetector(
      onTap: onPressed,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: activeColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.enabledText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.subtitleText,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.enabledText,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(int ms) {
    if (ms <= 0) return 'N/A';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} ${two(dt.hour)}:${two(dt.minute)}';
  }
}
