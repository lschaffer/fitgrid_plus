import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/fitgrid_table.dart';

/// Localizable strings for both core [FitGrid] and enterprise [FitGridPlus] UI.
///
/// Subclass and override only the getters you need; anything left untouched
/// defaults to English. Pass to a single grid via `FitGridPlus(strings: ...)`,
/// wrap a subtree with [FitGridPlusLocalizations], or install
/// [FitGridPlusStringsDelegate] in `MaterialApp.localizationsDelegates`.
@immutable
class FitGridPlusStrings extends FitGridStrings {
  /// Creates English default strings for [FitGridPlus].
  const FitGridPlusStrings();

  // ---------------------------------------------------------------- toolbar

  /// Tooltip/label for adding a new record.
  String get addRecord => 'Add Record';

  /// Tooltip for toggling the top grouping panel.
  String get toggleGroupPanel => 'Toggle Group Panel';

  /// Menu item label when the grouping panel is hidden.
  String get showGroupPanel => 'Show Group Panel';

  /// Menu item label when the grouping panel is visible.
  String get hideGroupPanel => 'Hide Group Panel';

  /// Tooltip for toggling the inline column filter row.
  String get toggleFilterRow => 'Toggle Filter Row';

  /// Menu item label when the filter row is hidden.
  String get showFilterRow => 'Show Filter Row';

  /// Menu item label when the filter row is visible.
  String get hideFilterRow => 'Hide Filter Row';

  /// Label/tooltip for opening the Filter Builder dialog.
  String get filterBuilder => 'Filter Builder';

  /// Tooltip for opening the Filter Builder dialog from the bottom Filter Panel.
  String get openFilterBuilder => 'Open Filter Builder';

  /// Label/tooltip for opening the Column Chooser & Pinning dialog.
  String get columnChooser => 'Columns & Pinning';

  /// Label/tooltip for switching from Card Feed back to Grid view.
  String get switchToGridView => 'Switch to Grid View';

  /// Label/tooltip for switching from Grid view to Card Feed view.
  String get switchToCardView => 'Switch to Card / Feed View';

  /// Tooltip for undoing the last edit action.
  String get undo => 'Undo';

  /// Tooltip for redoing the last undone edit action.
  String get redo => 'Redo';

  /// Tooltip/label for resetting grid state.
  String get resetGridState => 'Reset Grid State';

  /// Tooltip for the export format menu button.
  String get exportData => 'Export Data';

  /// Label for exporting the grid to Excel (.xlsx).
  String get exportExcel => 'Export to Excel (.xlsx)';

  /// Label for exporting the grid to CSV (.csv).
  String get exportCsv => 'Export to CSV (.csv)';

  /// Tooltip for opening the Data Quality Auditor dialog.
  String get dataQualityAuditor => 'Data Quality Auditor & Cleaner';

  /// Label/tooltip for opening the Pivot Table Field Chooser.
  String get pivotTable => 'Pivot Table (Field Chooser)...';

  /// Label/tooltip when a pivot configuration is already active.
  String get configurePivotTable => 'Configure Pivot Table';

  /// Tooltip for toggling the split pivot chart.
  String get togglePivotChart => 'Toggle Pivot Chart';

  /// Tooltip for exiting pivot mode back to normal table view.
  String get exitPivot => 'Exit Pivot (Return to Table)';

  /// Placeholder hint inside the toolbar search input.
  String get searchPlaceholder => 'Search...';

  /// Tooltip for the mobile toolbar overflow menu.
  String get gridActions => 'Grid Actions';

  // --------------------------------------------------------- column chooser

  /// Title for the interactive Column Chooser dialog.
  String get columnChooserTitle => 'Columns & Pinning';

  /// Hint text inside the column search input.
  String get searchColumnsHint => 'Search columns...';

  /// Tooltip for pinning a column to the start/left edge.
  String get pinLeft => 'Pin Left';

  /// Tooltip for pinning a column to the end/right edge.
  String get pinRight => 'Pin Right';

  /// Tooltip for unpinning a column.
  String get unpinColumn => 'Unpin Column';

  /// Short badge displayed on left-pinned columns.
  String get pinnedLeftBadge => 'Left';

  /// Short badge displayed on right-pinned columns.
  String get pinnedRightBadge => 'Right';

  /// Label for resetting column order, visibility, widths, and pinning.
  String get resetLayout => 'Reset Layout';

  /// Summary readout showing visible vs total column counts.
  String visibleColumnsSummary(int visible, int total) =>
      '$visible of $total visible';

  // ----------------------------------------------------------- filter panel

  /// Call-to-action label shown when the bottom filter panel has no expression.
  String get createFilter => 'Create Filter';

  /// Tooltip for enabling the active filter expression.
  String get enableFilterTooltip => 'Enable filter';

  /// Tooltip for temporarily disabling the active filter expression.
  String get disableFilterTooltip => 'Disable filter';

  /// Tooltip for clearing the filter expression from the bottom filter panel.
  String get clearFilterTooltip => 'Clear filter';

  // ----------------------------------------------------------------- export

  /// Snackbar message shown after a successful file export.
  String exportSuccess(String path) => 'Table exported successfully to $path';

  /// Snackbar message shown when file export fails.
  String exportFailed(String error) => 'Export failed: $error';
}

/// Built-in German localization covering both core [FitGridStrings] and
/// enterprise [FitGridPlusStrings].
class FitGridPlusStringsDe extends FitGridPlusStrings {
  /// Creates German strings for [FitGridPlus].
  const FitGridPlusStringsDe();

  // ------------------------------------------------------- core column menu
  @override
  String get sortAscending => 'Aufsteigend sortieren';
  @override
  String get sortDescending => 'Absteigend sortieren';
  @override
  String get clearSort => 'Sortierung entfernen';
  @override
  String get filterMenuItem => 'Filtern…';
  @override
  String get clearFilter => 'Filter löschen';
  @override
  String get pinToStart => 'Links fixieren';
  @override
  String get pinToEnd => 'Rechts fixieren';
  @override
  String get unpin => 'Lösen';
  @override
  String get sizeToFit => 'Breite anpassen';
  @override
  String get sizeAllColumnsToFit => 'Alle Spalten anpassen';
  @override
  String get hideColumn => 'Spalte ausblenden';
  @override
  String get columnsMenuItem => 'Spalten…';

  // ----------------------------------------------------------- core header
  @override
  String columnMenuLabel(String column) => 'Spaltenmenü für $column';
  @override
  String get sortedAscending => 'aufsteigend sortiert';
  @override
  String get sortedDescending => 'absteigend sortiert';
  @override
  String get notSorted => 'nicht sortiert';
  @override
  String sortPriority(int priority) => ', Sortierpriorität $priority';

  // ------------------------------------------------------------- core rows
  @override
  String groupHeader(String label, {required bool expanded}) =>
      '$label, ${expanded ? 'aufgeklappt' : 'eingeklappt'}';
  @override
  String get selectAll => 'Alle auswählen';
  @override
  String get clearSelection => 'Auswahl aufheben';
  @override
  String get loading => 'Lädt';
  @override
  String get copy => 'Kopieren';
  @override
  String get copyWithHeaders => 'Mit Überschriften kopieren';
  @override
  String get copyCell => 'Zelle kopieren';
  @override
  String filterToValue(String value) => 'Nur „$value“ anzeigen';
  @override
  String filterOutValue(String value) => '„$value“ ausblenden';
  @override
  String get clearAllFilters => 'Alle Filter löschen';
  @override
  String get expandAllGroups => 'Alle Gruppen aufklappen';
  @override
  String get collapseAllGroups => 'Alle Gruppen einklappen';
  @override
  String get noRows => 'Keine Zeilen';
  @override
  String get couldNotLoadRows => 'Zeilen konnten nicht geladen werden';

  // ------------------------------------------------------------ core pager
  @override
  String pageRange(int first, int last, int total) =>
      total == 0 ? noRows : '$first–$last von $total';
  @override
  String get rowsPerPage => 'Zeilen';
  @override
  String get firstPage => 'Erste Seite';
  @override
  String get previousPage => 'Vorherige Seite';
  @override
  String get nextPage => 'Nächste Seite';
  @override
  String get lastPage => 'Letzte Seite';

  // ---------------------------------------------------- core filter dialog
  @override
  String filterDialogTitle(String column) => '$column filtern';
  @override
  String get condition => 'Bedingung';
  @override
  String get value => 'Wert';
  @override
  String get from => 'Von';
  @override
  String get to => 'Bis';
  @override
  String get searchValues => 'Werte suchen';
  @override
  String get selectAllValues => '(Alle auswählen)';
  @override
  String get selectAllShownValues => '(Alle angezeigten)';
  @override
  String get blankValue => '(Leer)';
  @override
  String get clear => 'Löschen';
  @override
  String get cancel => 'Abbrechen';
  @override
  String get apply => 'Anwenden';

  // -------------------------------------------------------- core filter row
  @override
  String get filterRowHint => 'Filter';
  @override
  String get filterRowAll => 'Alle';
  @override
  String filterRowSelected(int count) => '$count ausgewählt';
  @override
  String filterRowLabel(String column) => '$column filtern';

  // --------------------------------------------------- core column chooser
  @override
  String get columns => 'Spalten';
  @override
  String get showAll => 'Alle anzeigen';
  @override
  String get done => 'Fertig';

  // --------------------------------------------------------------- toolbar
  @override
  String get addRecord => 'Datensatz hinzufügen';
  @override
  String get toggleGroupPanel => 'Gruppierungsleiste umschalten';
  @override
  String get showGroupPanel => 'Gruppierungsleiste anzeigen';
  @override
  String get hideGroupPanel => 'Gruppierungsleiste ausblenden';
  @override
  String get toggleFilterRow => 'Filterzeile umschalten';
  @override
  String get showFilterRow => 'Filterzeile anzeigen';
  @override
  String get hideFilterRow => 'Filterzeile ausblenden';
  @override
  String get filterBuilder => 'Filter-Assistent';
  @override
  String get openFilterBuilder => 'Filter-Assistent öffnen';
  @override
  String get columnChooser => 'Spalten & Fixierung';
  @override
  String get switchToGridView => 'Zur Tabellenansicht wechseln';
  @override
  String get switchToCardView => 'Zur Kartenansicht wechseln';
  @override
  String get undo => 'Rückgängig';
  @override
  String get redo => 'Wiederholen';
  @override
  String get resetGridState => 'Tabelle zurücksetzen';
  @override
  String get exportData => 'Daten exportieren';
  @override
  String get exportExcel => 'Als Excel exportieren (.xlsx)';
  @override
  String get exportCsv => 'Als CSV exportieren (.csv)';
  @override
  String get dataQualityAuditor => 'Datenqualität prüfen & bereinigen';
  @override
  String get pivotTable => 'Pivot-Tabelle (Feldauswahl)...';
  @override
  String get configurePivotTable => 'Pivot-Tabelle konfigurieren';
  @override
  String get togglePivotChart => 'Pivot-Diagramm umschalten';
  @override
  String get exitPivot => 'Pivot beenden (Tabelle anzeigen)';
  @override
  String get searchPlaceholder => 'Suchen...';
  @override
  String get gridActions => 'Tabellenaktionen';

  // -------------------------------------------------------- column chooser
  @override
  String get columnChooserTitle => 'Spalten & Fixierung';
  @override
  String get searchColumnsHint => 'Spalten suchen...';
  @override
  String get pinLeft => 'Links fixieren';
  @override
  String get pinRight => 'Rechts fixieren';
  @override
  String get unpinColumn => 'Fixierung lösen';
  @override
  String get pinnedLeftBadge => 'Links';
  @override
  String get pinnedRightBadge => 'Rechts';
  @override
  String get resetLayout => 'Layout zurücksetzen';
  @override
  String visibleColumnsSummary(int visible, int total) =>
      '$visible von $total sichtbar';

  // ---------------------------------------------------------- filter panel
  @override
  String get createFilter => 'Filter erstellen';
  @override
  String get enableFilterTooltip => 'Filter aktivieren';
  @override
  String get disableFilterTooltip => 'Filter deaktivieren';
  @override
  String get clearFilterTooltip => 'Filter löschen';

  // ---------------------------------------------------------------- export
  @override
  String exportSuccess(String path) => 'Tabelle erfolgreich exportiert: $path';
  @override
  String exportFailed(String error) => 'Export fehlgeschlagen: $error';
}

/// Provides [FitGridPlusStrings] to all [FitGridPlus] descendants in [child].
class FitGridPlusLocalizations extends InheritedWidget {
  /// The resolved localization strings for this subtree.
  final FitGridPlusStrings strings;

  /// Creates an inherited localization scope for [FitGridPlus].
  const FitGridPlusLocalizations({
    required this.strings,
    required super.child,
    super.key,
  });

  /// Looks up the nearest [FitGridPlusStrings] in the widget tree, falling back
  /// to [FitGridPlusStringsDelegate] or English defaults.
  static FitGridPlusStrings of(BuildContext context) {
    final inherited = context
        .dependOnInheritedWidgetOfExactType<FitGridPlusLocalizations>();
    return inherited?.strings ??
        Localizations.of<FitGridPlusStrings>(context, FitGridPlusStrings) ??
        const FitGridPlusStrings();
  }

  @override
  bool updateShouldNotify(FitGridPlusLocalizations oldWidget) =>
      strings != oldWidget.strings;
}

/// [LocalizationsDelegate] resolving [FitGridPlusStrings] per [Locale].
class FitGridPlusStringsDelegate
    extends LocalizationsDelegate<FitGridPlusStrings> {
  /// Resolver returning localized [FitGridPlusStrings] for a [Locale].
  final FitGridPlusStrings Function(Locale locale) resolve;

  /// Creates a delegate that resolves [FitGridPlusStrings] using [resolve].
  const FitGridPlusStringsDelegate(this.resolve);

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<FitGridPlusStrings> load(Locale locale) =>
      SynchronousFuture<FitGridPlusStrings>(resolve(locale));

  @override
  bool shouldReload(FitGridPlusStringsDelegate old) => resolve != old.resolve;
}
