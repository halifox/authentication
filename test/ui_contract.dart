import 'package:flutter/material.dart' as material;
import 'package:flutter_test/flutter_test.dart';

// Material types are referenced only for negative assertions, never constructed.
void expectNoMaterialWidgets(WidgetTester tester) {
  final forbidden = tester.allWidgets.where(
    (widget) =>
        widget is material.MaterialApp ||
        widget is material.Material ||
        widget is material.Theme ||
        widget is material.Scaffold ||
        widget is material.AppBar ||
        widget is material.Tooltip ||
        widget is material.Scrollbar ||
        widget is material.SelectableText ||
        widget is material.SelectionArea ||
        widget is material.AdaptiveTextSelectionToolbar ||
        widget is material.TextSelectionToolbar ||
        widget is material.Dialog ||
        widget is material.Card ||
        widget is material.ListTile ||
        widget is material.TextField ||
        widget is material.InputDecorator ||
        widget is material.ButtonStyleButton ||
        widget is material.IconButton ||
        widget is material.InkResponse ||
        widget is material.Switch ||
        widget is material.Checkbox ||
        widget is material.Radio ||
        widget is material.DropdownButton ||
        widget is material.PopupMenuButton ||
        widget is material.SnackBar ||
        widget is material.CircularProgressIndicator ||
        widget is material.LinearProgressIndicator ||
        widget is material.NavigationBar ||
        widget is material.BottomNavigationBar ||
        widget is material.TabBar ||
        widget is material.SearchBar ||
        widget is material.SearchAnchor ||
        widget is material.ReorderableListView ||
        (widget is material.Icon && widget.icon?.fontFamily == 'MaterialIcons'),
  );
  expect(
    forbidden.map((widget) => widget.runtimeType).toSet(),
    isEmpty,
    reason: 'Every mounted application surface, including inactive routes, must be free of Material controls.',
  );
}
