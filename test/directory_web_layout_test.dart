import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/utils/directory_web_layout.dart';
import 'package:prarobdho95/widgets/directory_master_detail.dart';

void main() {
  test('master-detail split starts at 900px of the Directory pane', () {
    expect(DirectoryWebLayout.useMasterDetail(899), isFalse);
    expect(DirectoryWebLayout.useMasterDetail(900), isTrue);
    expect(DirectoryWebLayout.useMasterDetail(1280), isTrue);
  });

  testWidgets('split uses the Directory pane, not the window width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              SizedBox(width: 80, child: ColoredBox(color: Colors.grey)),
              Expanded(
                child: DirectoryMasterDetail(
                  list: ColoredBox(
                    key: Key('directory-list-pane'),
                    color: Colors.white,
                  ),
                  detail: ColoredBox(
                    key: Key('directory-detail-pane'),
                    color: Colors.blue,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final paneWidth = tester.getSize(find.byType(DirectoryMasterDetail)).width;
    final listWidth = tester.getSize(find.byKey(const Key('directory-list-pane'))).width;
    final detailWidth =
        tester.getSize(find.byKey(const Key('directory-detail-pane'))).width;

    expect(paneWidth, 1200);
    expect(listWidth, closeTo(paneWidth * 0.7, 2));
    expect(detailWidth, closeTo(paneWidth * 0.3, 2));
    expect(detailWidth, greaterThan(350));
  });
}
