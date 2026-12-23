// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class TestValueKey<T> extends ValueKey<T> {
  const TestValueKey(super.value);
}

@immutable
class NotEquals {
  const NotEquals();
  @override
  bool operator ==(Object other) => false;
  @override
  int get hashCode => 0;
}

class _KeyedWidget extends StatelessWidget {
  const _KeyedWidget({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox();
}

class _Counter extends StatefulWidget {
  const _Counter({super.key});

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  // Regression test for https://github.com/flutter/flutter/issues/159224.
  test('Widget.key accepts any Object and exposes it as a Key', () {
    // A non-Key Object is wrapped in a ValueKey.
    const Widget fromString = _KeyedWidget(key: 'this is a key');
    expect(fromString.key, const ValueKey<Object>('this is a key'));
    expect(fromString.key, isA<ValueKey<Object>>());

    final object = Object();
    final Widget fromObject = _KeyedWidget(key: object);
    expect(fromObject.key, ValueKey<Object>(object));

    const Widget fromInt = _KeyedWidget(key: 3);
    expect(fromInt.key, const ValueKey<Object>(3));

    // An existing Key is returned unchanged.
    const valueKey = ValueKey<String>('existing');
    const Widget fromValueKey = _KeyedWidget(key: valueKey);
    expect(identical(fromValueKey.key, valueKey), isTrue);

    final uniqueKey = UniqueKey();
    final Widget fromUniqueKey = _KeyedWidget(key: uniqueKey);
    expect(identical(fromUniqueKey.key, uniqueKey), isTrue);

    // A GlobalKey is returned unchanged.
    final GlobalKey globalKey = GlobalKey();
    final Widget fromGlobalKey = _KeyedWidget(key: globalKey);
    expect(identical(fromGlobalKey.key, globalKey), isTrue);
    expect(fromGlobalKey.key, isA<GlobalKey>());

    final GlobalObjectKey globalObjectKey = GlobalObjectKey(object);
    final Widget fromGlobalObjectKey = _KeyedWidget(key: globalObjectKey);
    expect(identical(fromGlobalObjectKey.key, globalObjectKey), isTrue);

    // A null key stays null.
    const Widget withoutKey = _KeyedWidget();
    expect(withoutKey.key, isNull);
  });

  test('Widget factories and static builders accept any Object as key', () {
    final Widget positioned = Positioned.directional(
      key: 'positioned',
      textDirection: .ltr,
      child: const SizedBox(),
    );
    expect(positioned.key, const ValueKey<Object>('positioned'));

    const layoutId = LayoutId(key: 'layout', id: 'id', child: SizedBox());
    expect(layoutId.key, const ValueKey<Object>('layout'));

    final Widget semantics = Semantics(key: 'semantics', child: const SizedBox());
    expect(semantics.key, const ValueKey<Object>('semantics'));

    final Widget mediaQuery = MediaQuery.withNoTextScaling(key: 'media', child: const SizedBox());
    expect(mediaQuery.key, const ValueKey<Object>('media'));
  });

  // Regression test for https://github.com/flutter/flutter/issues/159224.
  test('LayoutId is const and uses its id as the key when no key is given', () {
    // A non-Key id is wrapped in a ValueKey.
    const layoutId = LayoutId(id: 'id', child: SizedBox());
    expect(layoutId.key, const ValueKey<Object>('id'));

    // An id that is itself a Key is used unchanged.
    const idKey = ValueKey<String>('id');
    const keyLayoutId = LayoutId(id: idKey, child: SizedBox());
    expect(identical(keyLayoutId.key, idKey), isTrue);

    // An explicit key still takes precedence over the id.
    const explicit = LayoutId(key: 'layout', id: 'id', child: SizedBox());
    expect(explicit.key, const ValueKey<Object>('layout'));
  });

  test('Widget.canUpdate compares wrapped Object keys by value', () {
    expect(Widget.canUpdate(const _KeyedWidget(key: 'a'), const _KeyedWidget(key: 'a')), isTrue);
    expect(Widget.canUpdate(const _KeyedWidget(key: 'a'), const _KeyedWidget(key: 'b')), isFalse);
    final GlobalKey globalKey = GlobalKey();
    expect(Widget.canUpdate(_KeyedWidget(key: globalKey), _KeyedWidget(key: globalKey)), isTrue);
    expect(Widget.canUpdate(_KeyedWidget(key: globalKey), _KeyedWidget(key: GlobalKey())), isFalse);
  });

  testWidgets('Object keys preserve state', (WidgetTester tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: .ltr,
        child: Row(
          children: <Widget>[
            _Counter(key: 'first'),
            _Counter(key: 'second'),
          ],
        ),
      ),
    );
    final State first = tester.state(find.byKey(const ValueKey<Object>('first')));
    final State second = tester.state(find.byKey(const ValueKey<Object>('second')));

    await tester.pumpWidget(
      const Directionality(
        textDirection: .ltr,
        child: Row(
          children: <Widget>[
            _Counter(key: 'second'),
            _Counter(key: 'first'),
          ],
        ),
      ),
    );
    expect(identical(tester.state(find.byKey(const ValueKey<Object>('first'))), first), isTrue);
    expect(identical(tester.state(find.byKey(const ValueKey<Object>('second'))), second), isTrue);
  });

  testWidgets('A GlobalKey key can move', (WidgetTester tester) async {
    final GlobalKey globalKey = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: Row(
          children: <Widget>[
            _Counter(key: globalKey),
            const _Counter(key: 'other'),
          ],
        ),
      ),
    );
    final State state = tester.state(find.byKey(globalKey));
    await tester.pumpWidget(
      Directionality(
        textDirection: .ltr,
        child: Row(
          children: <Widget>[
            const _Counter(key: 'other'),
            _Counter(key: globalKey),
          ],
        ),
      ),
    );
    expect(identical(globalKey.currentContext!.widget.key, globalKey), isTrue);
    expect(identical(tester.state(find.byKey(globalKey)), state), isTrue);
  });

  testWidgets('Keys', (WidgetTester tester) async {
    expect(ValueKey<int>(nonconst(3)) == ValueKey<int>(nonconst(3)), isTrue);
    expect(ValueKey<num>(nonconst(3)) == ValueKey<int>(nonconst(3)), isFalse);
    expect(ValueKey<int>(nonconst(3)) == ValueKey<int>(nonconst(2)), isFalse);
    expect(const ValueKey<double>(double.nan) == const ValueKey<double>(double.nan), isFalse);

    expect(Key(nonconst('')) == ValueKey<String>(nonconst('')), isTrue);
    expect(ValueKey<String>(nonconst('')) == ValueKey<String>(nonconst('')), isTrue);
    expect(TestValueKey<String>(nonconst('')) == ValueKey<String>(nonconst('')), isFalse);
    expect(TestValueKey<String>(nonconst('')) == TestValueKey<String>(nonconst('')), isTrue);

    expect(ValueKey<String>(nonconst('')) == ValueKey<dynamic>(nonconst('')), isFalse);
    expect(TestValueKey<String>(nonconst('')) == TestValueKey<dynamic>(nonconst('')), isFalse);

    expect(UniqueKey() == UniqueKey(), isFalse);
    final k = UniqueKey();
    expect(UniqueKey() == UniqueKey(), isFalse);
    expect(k == k, isTrue);

    expect(ValueKey<LocalKey>(k) == ValueKey<LocalKey>(k), isTrue);
    expect(ValueKey<LocalKey>(k) == ValueKey<UniqueKey>(k), isFalse);
    expect(ObjectKey(k) == ObjectKey(k), isTrue);

    final NotEquals constNotEquals = nonconst(const NotEquals());
    expect(ValueKey<NotEquals>(constNotEquals) == ValueKey<NotEquals>(constNotEquals), isFalse);
    expect(ObjectKey(constNotEquals) == ObjectKey(constNotEquals), isTrue);

    final Object constObject = nonconst(const Object());
    expect(ObjectKey(constObject) == ObjectKey(constObject), isTrue);
    expect(ObjectKey(nonconst(Object())) == ObjectKey(nonconst(Object())), isFalse);

    expect(const ValueKey<bool>(true), hasOneLineDescription);
    expect(UniqueKey(), hasOneLineDescription);
    expect(const ObjectKey(true), hasOneLineDescription);
    expect(GlobalKey(), hasOneLineDescription);
    expect(GlobalKey(debugLabel: 'hello'), hasOneLineDescription);
    expect(const GlobalObjectKey(true), hasOneLineDescription);
  });
}
