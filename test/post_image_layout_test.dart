import 'package:flutter_test/flutter_test.dart';
import 'package:prarobdho95/models/post_image_layout.dart';

void main() {
  test('resolve(auto, 3) is heroLeft', () {
    expect(
      PostImageLayout.auto.resolve(3),
      PostImageLayout.heroLeft,
    );
  });

  test('resolve(grid, 2) falls back to split', () {
    expect(
      PostImageLayout.grid.resolve(2),
      PostImageLayout.split,
    );
  });

  test('default layouts follow photo count', () {
    expect(PostImageLayouts.defaultForCount(1), PostImageLayout.full);
    expect(PostImageLayouts.defaultForCount(2), PostImageLayout.split);
    expect(PostImageLayouts.defaultForCount(3), PostImageLayout.heroLeft);
    expect(PostImageLayouts.defaultForCount(4), PostImageLayout.grid);
    expect(PostImageLayouts.defaultForCount(5), PostImageLayout.collage);
    expect(PostImageLayouts.defaultForCount(10), PostImageLayout.collage);
  });

  test('collage of 5 exposes four cells and +1 on cell 3', () {
    final cells = PostImageLayout.collage.cells(5);
    expect(cells, hasLength(4));
    expect(cells[3].imageIndex, 3);
    expect(cells[3].overflowCount, 1);
    expect(cells.take(3).every((cell) => cell.overflowCount == null), isTrue);
  });

  test('appendCapped keeps 10 and reports overflow', () {
    final current = List<int>.generate(8, (i) => i);
    final result = PostImageLayouts.appendCapped(current, [8, 9, 10, 11]);
    expect(result.kept, [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(result.overflow, 2);
  });

  test('heroLeft cells cover the frame', () {
    final cells = PostImageLayout.heroLeft.cells(3);
    expect(cells, hasLength(3));
    expect(cells[0].left, 0);
    expect(cells[0].width, closeTo(2 / 3, 0.001));
    expect(cells[1].left, closeTo(2 / 3, 0.001));
    expect(cells[1].height, closeTo(0.5, 0.001));
    expect(cells[2].top, closeTo(0.5, 0.001));
  });
}
