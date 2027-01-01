// No page draws a title; its name is only for screen readers. A test that wants to know which page is open asks for its name.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The page called [name] (its heading for screen readers), drawn or not.
Finder pageNamed(String name) => find.byWidgetPredicate((w) => w is Semantics && w.properties.header == true && w.properties.label == name, description: 'the page named "$name"');
