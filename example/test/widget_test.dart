import 'package:flutter_test/flutter_test.dart';
import 'package:wrapped_story/wrapped_story.dart';
import 'package:wrapped_story_example/main.dart';
import 'package:wrapped_story_example/slides.dart';

void main() {
  testWidgets('home page offers the story', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    expect(find.text('Play story'), findsOneWidget);
    expect(find.byType(TopoGlowBackground), findsOneWidget);
  });

  test('the story has every kind of slide', () {
    final slides = buildSlides();
    expect(slides.map((s) => s.id).toSet(), hasLength(slides.length));
    expect(
      slides.map((s) => s.background.kind),
      containsAll([
        WrappedBackgroundKind.glow,
        WrappedBackgroundKind.image,
        WrappedBackgroundKind.video,
      ]),
    );
  });
}
