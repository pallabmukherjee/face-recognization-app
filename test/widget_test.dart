import 'package:flutter_test/flutter_test.dart';
import 'package:face_recognition_app/main.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FaceRecognitionApp());
    expect(find.text('Face Recognition App'), findsOneWidget);
  });
}