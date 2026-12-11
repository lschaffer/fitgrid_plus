import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/fitgrid_plus_controller.dart';
import '../models/fitgrid_plus_column.dart';
import '../models/fitgrid_plus_editing_options.dart';
import '../models/fitgrid_plus_events.dart';

/// Modal popup form dialog for adding or editing rows in [FitGridPlus].
///
/// Supports DevExtreme-style popup editing with:
/// - Only displaying columns where [FitGridPlusColumn.isEditable] is `true`.
/// - Automatic column ordering via [FitGridPlusColumn.editorIndex].
/// - Flexible form layouts: [FitGridPlusFormLayoutMode.row], [FitGridPlusFormLayoutMode.wrap],
///   [FitGridPlusFormLayoutMode.grid], and [FitGridPlusFormLayoutMode.custom].
/// - Standard Material editors: text, number, currency, date picker, switch/boolean, dropdown/select.
/// - Custom column [FitGridPlusColumn.editorBuilder] overrides.
/// - Validation feedback and [FitGridPlusEditingOptions.beforeSave] lifecycle enforcement.
class FitGridPlusFormDialog extends StatefulWidget {
  final FitGridPlusController controller;
  final String? title;

  const FitGridPlusFormDialog({super.key, required this.controller, this.title});

  /// Opens the [FitGridPlusFormDialog] modally.
  ///
  /// Returns `true` if saved successfully, or `false`/`null` if cancelled.
  static Future<bool?> show(
    BuildContext context, {
    required FitGridPlusController controller,
    String? title,
  }) {
    return showGeneralDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Dismiss',
      barrierColor: const Color(0x80000000),
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        Widget content = FitGridPlusFormDialog(controller: controller, title: title);

        final hasLoc =
            Localizations.of<MaterialLocalizations>(
              dialogContext,
              MaterialLocalizations,
            ) !=
            null;
        if (!hasLoc) {
          content = Localizations(
            locale: const Locale('en', 'US'),
            delegates: const [
              DefaultMaterialLocalizations.delegate,
              DefaultWidgetsLocalizations.delegate,
            ],
            child: content,
          );
        }

        return SafeArea(child: content);
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return FadeTransition(
          opacity: anim1,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.95, end: 1.0).animate(
              CurvedAnimation(parent: anim1, curve: Curves.easeOutCubic),
            ),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<FitGridPlusFormDialog> createState() => _FitGridPlusFormDialogState();
}

class _FitGridPlusFormDialogState extends State<FitGridPlusFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _textControllers = {};
  final Set<String> _notifiedPreparedFields = {};
  bool _isSaving = false;
  String? _generalError;

  @override
  void initState() {
    super.initState();
    _initTextControllers();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    for (final c in _textControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _initTextControllers() {
    final draft = widget.controller.draftRow ?? {};
    for (final col in widget.controller.columns) {
      if (col.isEditable) {
        final val = draft[col.field];
        String strVal = '';
        if (val != null) {
          if (val is DateTime) {
            strVal = DateFormat('yyyy-MM-dd').format(val);
          } else {
            strVal = val.toString();
          }
        }
        _textControllers[col.field] = TextEditingController(text: strVal);
      }
    }
  }

  List<FitGridPlusColumn> _getOrderedEditableColumns() {
    final editableCols = widget.controller.columns
        .where((c) => c.isEditable)
        .toList();

    editableCols.sort((a, b) {
      if (a.editorIndex != null && b.editorIndex != null) {
        return a.editorIndex!.compareTo(b.editorIndex!);
      }
      if (a.editorIndex != null) return -1;
      if (b.editorIndex != null) return 1;
      return 0;
    });

    return editableCols;
  }

  FitGridPlusEditorType _resolveEditorType(FitGridPlusColumn col) {
    if (col.editorType != null) return col.editorType!;
    switch (col.type) {
      case FitGridPlusColumnType.number:
        return FitGridPlusEditorType.number;
      case FitGridPlusColumnType.currency:
        return FitGridPlusEditorType.currency;
      case FitGridPlusColumnType.date:
        return FitGridPlusEditorType.date;
      case FitGridPlusColumnType.datetime:
        return FitGridPlusEditorType.dateTime;
      case FitGridPlusColumnType.boolean:
        return FitGridPlusEditorType.boolean;
      case FitGridPlusColumnType.select:
        return FitGridPlusEditorType.select;
      case FitGridPlusColumnType.text:
      case FitGridPlusColumnType.sparkline:
        return FitGridPlusEditorType.text;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final options = widget.controller.editingOptions;
    final draft = widget.controller.draftRow ?? {};
    final isAdding = widget.controller.isAddingRow;

    final dialogTitle =
        widget.title ??
        options.popupTitle ??
        (isAdding ? 'Add Record' : 'Edit Record');

    final orderedColumns = _getOrderedEditableColumns();
    final screenSize = MediaQuery.sizeOf(context);
    final isMobile = screenSize.width < 600;

    final effectiveLayout = isMobile
        ? const FitGridPlusFormLayout.row()
        : options.formLayout;

    if (isMobile) {
      return Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Cancel',
              onPressed: _isSaving ? null : _onCancel,
            ),
            title: Text(
              dialogTitle,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilledButton.tonal(
                  onPressed: _isSaving ? null : _onSave,
                  child: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save'),
                ),
              ),
            ],
          ),
          body: Form(
            key: _formKey,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_generalError != null) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: colorScheme.error.withAlpha(120),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 20,
                            color: colorScheme.error,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _generalError!,
                              style: TextStyle(
                                color: colorScheme.onErrorContainer,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  _buildFormContent(
                    context,
                    effectiveLayout,
                    orderedColumns,
                    draft,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check, size: 18),
                    label: Text(_isSaving ? 'Saving...' : 'Save Changes'),
                    onPressed: _isSaving ? null : _onSave,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _isSaving ? null : _onCancel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      elevation: 8,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: options.popupWidth,
          maxHeight:
              options.popupHeight ?? (MediaQuery.sizeOf(context).height * 0.85),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Dialog Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: isDark
                    ? colorScheme.surfaceContainerHighest
                    : const Color(0xFFF8FAFC),
                border: Border(
                  bottom: BorderSide(
                    color: isDark
                        ? colorScheme.outlineVariant.withAlpha(80)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      dialogTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    tooltip: 'Close',
                    onPressed: _isSaving ? null : _onCancel,
                  ),
                ],
              ),
            ),

            // Form Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_generalError != null) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: colorScheme.error.withAlpha(120),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.error_outline,
                                size: 20,
                                color: colorScheme.error,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _generalError!,
                                  style: TextStyle(
                                    color: colorScheme.onErrorContainer,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      _buildFormContent(
                        context,
                        options.formLayout,
                        orderedColumns,
                        draft,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Dialog Footer
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: isDark
                    ? colorScheme.surfaceContainerHighest
                    : const Color(0xFFF8FAFC),
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? colorScheme.outlineVariant.withAlpha(80)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Cancel'),
                    onPressed: _isSaving ? null : _onCancel,
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    icon: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check, size: 18),
                    label: Text(_isSaving ? 'Saving...' : 'Save'),
                    onPressed: _isSaving ? null : _onSave,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormContent(
    BuildContext context,
    FitGridPlusFormLayout layout,
    List<FitGridPlusColumn> columns,
    Map<String, dynamic> draft,
  ) {
    if (layout.mode == FitGridPlusFormLayoutMode.custom &&
        layout.formBuilder != null) {
      return layout.formBuilder!(
        context,
        draft,
        (col, val) => widget.controller.updateDraftValue(col, val),
      );
    }

    final fieldWidgets = columns
        .map((col) => _buildColumnField(context, col, draft))
        .toList();

    switch (layout.mode) {
      case FitGridPlusFormLayoutMode.wrap:
        return Wrap(
          spacing: layout.fieldSpacing,
          runSpacing: layout.rowSpacing,
          children: fieldWidgets
              .map((w) => SizedBox(width: layout.fieldWidth ?? 240.0, child: w))
              .toList(),
        );

      case FitGridPlusFormLayoutMode.grid:
        final colsCount = layout.columns ?? 2;
        final rows = <Widget>[];
        for (var i = 0; i < fieldWidgets.length; i += colsCount) {
          final rowChildren = <Widget>[];
          for (var j = 0; j < colsCount; j++) {
            if (j > 0) rowChildren.add(SizedBox(width: layout.fieldSpacing));
            final index = i + j;
            if (index < fieldWidgets.length) {
              rowChildren.add(Expanded(child: fieldWidgets[index]));
            } else {
              rowChildren.add(const Expanded(child: SizedBox()));
            }
          }
          if (rows.isNotEmpty) {
            rows.add(SizedBox(height: layout.rowSpacing));
          }
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: rowChildren,
            ),
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );

      case FitGridPlusFormLayoutMode.row:
      case FitGridPlusFormLayoutMode.custom:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < fieldWidgets.length; i++) ...[
              if (i > 0) SizedBox(height: layout.rowSpacing),
              fieldWidgets[i],
            ],
          ],
        );
    }
  }

  Widget _buildColumnField(
    BuildContext context,
    FitGridPlusColumn col,
    Map<String, dynamic> draft,
  ) {
    final value = draft[col.field];
    final errorText = widget.controller.validationErrors[col.field];
    final events = widget.controller.events;

    final prep = FitGridPlusEditorPreparingEvent(
      row: draft,
      rowIndex: widget.controller.editingRowIndex,
      column: col,
      field: col.field,
      value: value,
      isNewRow: widget.controller.isAddingRow,
      mode: FitGridPlusEditMode.form,
      editorOptions: col.editorOptions != null
          ? Map<String, dynamic>.from(col.editorOptions!)
          : null,
      setValue: (newVal) {
        widget.controller.updateDraftValue(col.field, newVal);
        final tc = _textControllers[col.field];
        if (tc != null) {
          final nextStr = newVal?.toString() ?? '';
          if (tc.text != nextStr) tc.text = nextStr;
        }
      },
    );
    events.onEditorPreparing?.call(prep);

    if (_notifiedPreparedFields.add(col.field) &&
        events.onEditorPrepared != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        events.onEditorPrepared?.call(
          FitGridPlusEditorPreparedEvent(
            row: draft,
            rowIndex: widget.controller.editingRowIndex,
            column: col,
            field: col.field,
            mode: FitGridPlusEditMode.form,
          ),
        );
      });
    }

    final isLocked = prep.disabled || prep.readOnly;
    final effectiveOptions = prep.editorOptions ?? col.editorOptions;

    if (prep.customEditor != null) {
      return prep.customEditor!;
    }

    if (col.customEditorBuilder != null) {
      final editorCtx = FitGridPlusEditorContext(
        column: col,
        value: value,
        row: draft,
        rowIndex: widget.controller.editingRowIndex,
        mode: FitGridPlusEditMode.form,
        isNewRow: widget.controller.isAddingRow,
        readOnly: prep.readOnly,
        disabled: prep.disabled,
        errorText: errorText,
        editorOptions: effectiveOptions,
        onChanged: (newVal) {
          if (!isLocked) {
            widget.controller.updateDraftValue(col.field, newVal);
          }
        },
        setFieldValue: (f, v) {
          widget.controller.updateDraftValue(f, v);
          final tc = _textControllers[f];
          if (tc != null) {
            final nextStr = v?.toString() ?? '';
            if (tc.text != nextStr) tc.text = nextStr;
          }
        },
        onCommit: _onSave,
        onCancel: _onCancel,
      );
      return col.customEditorBuilder!(context, editorCtx);
    }

    if (col.editorBuilder != null) {
      final theme = Theme.of(context);
      final customWidget = col.editorBuilder!(
        context,
        value,
        (newVal) {
          if (!isLocked) {
            widget.controller.updateDraftValue(col.field, newVal);
          }
        },
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              col.title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          AbsorbPointer(
            absorbing: isLocked,
            child: Opacity(
              opacity: prep.disabled ? 0.55 : 1.0,
              child: customWidget,
            ),
          ),
          if (errorText != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text(
                errorText,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      );
    }

    final editorType = _resolveEditorType(col);

    switch (editorType) {
      case FitGridPlusEditorType.boolean:
        return _buildBooleanField(
          context,
          col,
          value,
          errorText,
          readOnly: isLocked,
          disabled: prep.disabled,
        );

      case FitGridPlusEditorType.select:
        return _buildSelectField(
          context,
          col,
          value,
          errorText,
          readOnly: isLocked,
          disabled: prep.disabled,
          optionsOverride: effectiveOptions,
        );

      case FitGridPlusEditorType.date:
      case FitGridPlusEditorType.dateTime:
        return _buildDateField(
          context,
          col,
          value,
          errorText,
          readOnly: isLocked,
          disabled: prep.disabled,
        );

      case FitGridPlusEditorType.currency:
        return _buildCurrencyField(
          context,
          col,
          value,
          errorText,
          readOnly: isLocked,
          disabled: prep.disabled,
          optionsOverride: effectiveOptions,
        );

      case FitGridPlusEditorType.number:
        return _buildNumberField(
          context,
          col,
          value,
          errorText,
          readOnly: isLocked,
          disabled: prep.disabled,
          optionsOverride: effectiveOptions,
        );

      case FitGridPlusEditorType.text:
        return _buildTextField(
          context,
          col,
          value,
          errorText,
          readOnly: isLocked,
          disabled: prep.disabled,
          optionsOverride: effectiveOptions,
        );
    }
  }

  Widget _buildTextField(
    BuildContext context,
    FitGridPlusColumn col,
    dynamic value,
    String? errorText, {
    bool readOnly = false,
    bool disabled = false,
    Map<String, dynamic>? optionsOverride,
  }) {
    final controller = _textControllers[col.field]!;
    final placeholder =
        (optionsOverride ?? col.editorOptions)?['placeholder'] as String?;

    return TextFormField(
      controller: controller,
      enabled: !disabled,
      readOnly: readOnly,
      decoration: InputDecoration(
        labelText: col.title,
        hintText: placeholder,
        border: const OutlineInputBorder(),
        errorText: errorText,
        suffixIcon: !readOnly && !disabled && controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  controller.clear();
                  widget.controller.updateDraftValue(col.field, null);
                },
              )
            : null,
      ),
      onChanged: (val) {
        widget.controller.updateDraftValue(col.field, val.isEmpty ? null : val);
      },
      validator: col.validator != null ? (v) => col.validator!(v) : null,
    );
  }

  Widget _buildNumberField(
    BuildContext context,
    FitGridPlusColumn col,
    dynamic value,
    String? errorText, {
    bool readOnly = false,
    bool disabled = false,
    Map<String, dynamic>? optionsOverride,
  }) {
    final controller = _textControllers[col.field]!;
    final placeholder =
        (optionsOverride ?? col.editorOptions)?['placeholder'] as String?;

    return TextFormField(
      controller: controller,
      enabled: !disabled,
      readOnly: readOnly,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      decoration: InputDecoration(
        labelText: col.title,
        hintText: placeholder,
        border: const OutlineInputBorder(),
        errorText: errorText,
      ),
      onChanged: (val) {
        final parsed = num.tryParse(val);
        widget.controller.updateDraftValue(
          col.field,
          parsed ?? (val.isEmpty ? null : val),
        );
      },
      validator: col.validator != null
          ? (v) => col.validator!(num.tryParse(v ?? '') ?? v)
          : null,
    );
  }

  Widget _buildCurrencyField(
    BuildContext context,
    FitGridPlusColumn col,
    dynamic value,
    String? errorText, {
    bool readOnly = false,
    bool disabled = false,
    Map<String, dynamic>? optionsOverride,
  }) {
    final controller = _textControllers[col.field]!;
    final prefix =
        (optionsOverride ?? col.editorOptions)?['prefix'] as String? ?? '\$ ';

    return TextFormField(
      controller: controller,
      enabled: !disabled,
      readOnly: readOnly,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      decoration: InputDecoration(
        labelText: col.title,
        prefixText: prefix,
        border: const OutlineInputBorder(),
        errorText: errorText,
      ),
      onChanged: (val) {
        final parsed = num.tryParse(val);
        widget.controller.updateDraftValue(
          col.field,
          parsed ?? (val.isEmpty ? null : val),
        );
      },
      validator: col.validator != null
          ? (v) => col.validator!(num.tryParse(v ?? '') ?? v)
          : null,
    );
  }

  Widget _buildDateField(
    BuildContext context,
    FitGridPlusColumn col,
    dynamic value,
    String? errorText, {
    bool readOnly = false,
    bool disabled = false,
  }) {
    final controller = _textControllers[col.field]!;
    final isDateTime = col.editorType == FitGridPlusEditorType.dateTime;

    return TextFormField(
      controller: controller,
      enabled: !disabled,
      readOnly: true,
      onTap: (readOnly || disabled)
          ? null
          : () => _pickDate(context, col, controller),
      decoration: InputDecoration(
        labelText: col.title,
        border: const OutlineInputBorder(),
        errorText: errorText,
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!readOnly && !disabled && controller.text.isNotEmpty)
              IconButton(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: const Icon(Icons.clear, size: 16),
                tooltip: 'Clear',
                onPressed: () {
                  controller.clear();
                  widget.controller.updateDraftValue(col.field, null);
                },
              ),
            IconButton(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: Icon(
                isDateTime
                    ? Icons.access_time_outlined
                    : Icons.calendar_today_outlined,
                size: 18,
              ),
              tooltip: isDateTime ? 'Select Date & Time' : 'Select Date',
              onPressed: (readOnly || disabled)
                  ? null
                  : () => _pickDate(context, col, controller),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
      validator: col.validator != null ? (v) => col.validator!(v) : null,
    );
  }

  Future<void> _pickDate(
    BuildContext context,
    FitGridPlusColumn col,
    TextEditingController controller,
  ) async {
    final currentVal = widget.controller.draftRow?[col.field];
    DateTime initialDate = DateTime.now();
    if (currentVal is DateTime) {
      initialDate = currentVal;
    } else if (currentVal != null) {
      final parsed = DateTime.tryParse(currentVal.toString());
      if (parsed != null) initialDate = parsed;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      if (col.editorType == FitGridPlusEditorType.dateTime) {
        if (!context.mounted) return;
        final pickedTime = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.fromDateTime(initialDate),
        );
        final dt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          pickedTime?.hour ?? 0,
          pickedTime?.minute ?? 0,
        );
        final formatted = DateFormat('yyyy-MM-dd HH:mm').format(dt);
        controller.text = formatted;
        widget.controller.updateDraftValue(col.field, formatted);
      } else {
        final formatted = DateFormat('yyyy-MM-dd').format(picked);
        controller.text = formatted;
        widget.controller.updateDraftValue(col.field, formatted);
      }
    }
  }

  Widget _buildBooleanField(
    BuildContext context,
    FitGridPlusColumn col,
    dynamic value,
    String? errorText, {
    bool readOnly = false,
    bool disabled = false,
  }) {
    final boolVal = value == true || value.toString().toLowerCase() == 'true';
    final theme = Theme.of(context);

    return FormField<bool>(
      initialValue: boolVal,
      validator: col.validator != null ? (v) => col.validator!(v) : null,
      builder: (state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: (state.hasError || errorText != null)
                      ? theme.colorScheme.error
                      : theme.colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(4),
              ),
              child: SwitchListTile(
                dense: true,
                title: Text(col.title),
                value: boolVal,
                onChanged: (readOnly || disabled)
                    ? null
                    : (val) {
                        state.didChange(val);
                        widget.controller.updateDraftValue(col.field, val);
                      },
              ),
            ),
            if (state.hasError || errorText != null)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 12),
                child: Text(
                  state.errorText ?? errorText!,
                  style: TextStyle(
                    color: theme.colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildSelectField(
    BuildContext context,
    FitGridPlusColumn col,
    dynamic value,
    String? errorText, {
    bool readOnly = false,
    bool disabled = false,
    Map<String, dynamic>? optionsOverride,
  }) {
    final optsMap = optionsOverride ?? col.editorOptions;
    final options = <String>[];
    if (optsMap?['items'] is List) {
      for (final item in optsMap!['items'] as List) {
        options.add(item.toString());
      }
    } else if (col.selectOptions != null) {
      options.addAll(col.selectOptions!);
    }

    final strVal = value?.toString();
    final effectiveValue = options.contains(strVal) ? strVal : null;

    return DropdownButtonFormField<String>(
      isExpanded: true,
      initialValue: effectiveValue,
      decoration: InputDecoration(
        labelText: col.title,
        border: const OutlineInputBorder(),
        errorText: errorText,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
      ),
      icon: const Icon(Icons.arrow_drop_down),
      items: options
          .map(
            (opt) => DropdownMenuItem<String>(
              value: opt,
              child: Text(opt, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (readOnly || disabled)
          ? null
          : (val) {
              widget.controller.updateDraftValue(col.field, val);
            },
      validator: col.validator != null ? (v) => col.validator!(v) : null,
    );
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isSaving = true;
      _generalError = null;
    });

    try {
      final err = await widget.controller.saveEdit();
      if (!mounted) return;
      if (err != null) {
        setState(() {
          _isSaving = false;
          _generalError = err;
        });
      } else if (widget.controller.lastSaveWasCanceled) {
        setState(() {
          _isSaving = false;
        });
      } else {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _generalError = e.toString();
      });
    }
  }

  Future<void> _onCancel() async {
    final canceled = await widget.controller.cancelEditAsync();
    if (!mounted) return;
    if (canceled) {
      Navigator.of(context).pop(false);
    }
  }
}
