import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uparjon/app/router/routes.dart';
import 'package:uparjon/core/ui/app_button.dart';
import 'package:uparjon/features/earn/data/earn_models.dart';
import 'package:uparjon/features/earn/presentation/earn_screen.dart';
import 'package:uparjon/features/earn/presentation/quiz_screen.dart';
import 'package:uparjon/features/earn/presentation/survey_screen.dart';

import '../../support/earn_fixtures.dart';
import '../../support/fake_api.dart';
import '../../support/pump_app.dart';

/// Mandatory onboarding (`docs/API Docs V4/Flutter hand-off Mandatory
/// onboarding.md`): the onboarding cards are ordinary surveys and quizzes,
/// so these check the five small app changes the hand-off asks for.
void main() {
  Future<void> open(
    WidgetTester tester,
    FakeApi api,
    String route,
    String id, {
    Map<String, Object> prefs = const {},
  }) async {
    await pumpApp(tester, api: api, signedIn: true, prefs: prefs);
    await goTo(tester, Routes.home);
    router(tester).pushNamed(route, pathParameters: {'id': id});
    await tester.pumpAndSettle();
  }

  VoidCallback? handlerOf(WidgetTester tester, String label) =>
      tester.widget<AppButton>(find.widgetWithText(AppButton, label)).onPressed;

  /// "Your vibe": pick 1 to 3 of five.
  const vibe = {
    'id': 'v1',
    'questionText': 'What do you enjoy?',
    'questionType': 'MULTIPLE_CHOICE',
    'required': true,
    'minVal': 1,
    'maxVal': 3,
    'options': [
      {'id': 'a', 'optionText': 'Music'},
      {'id': 'b', 'optionText': 'Sports'},
      {'id': 'c', 'optionText': 'Cooking'},
      {'id': 'd', 'optionText': 'Travel'},
      {'id': 'e', 'optionText': 'Games'},
    ],
  };

  /// "Brain teaser": exactly 2 topics.
  const topics = {
    'id': 't1',
    'questionText': 'Pick your quiz topics',
    'questionType': 'MULTIPLE_CHOICE',
    'required': true,
    'minVal': 2,
    'maxVal': 2,
    'options': [
      {'id': 'h', 'optionText': 'History'},
      {'id': 's', 'optionText': 'Science'},
      {'id': 'f', 'optionText': 'Football'},
    ],
  };

  FakeApi surveyApi({
    List<Map<String, dynamic>> questions = const [vibe],
    FakeReply? submit,
  }) => FakeApi({
    ...earnRoutes(),
    'POST /mobile/surveys/s-1/heartbeat': ok({'status': 'ACTIVE'}),
    'POST /mobile/surveys/s-1/discard': ok(null),
    'POST /mobile/surveys/s-1/submit':
        submit ?? ok({'rewardAmount': 58, 'rewardHeld': true}),
    'GET /mobile/surveys/s-1': ok({
      'id': 's-1',
      'title': 'Your vibe',
      'rewardAmount': 58,
      'questions': questions,
    }),
  });

  group('pick limits', () {
    test('read minVal / maxVal on multiple choice only', () {
      final q = SurveyQuestion.fromJson(vibe);
      expect(q.minPicks, 1);
      expect(q.maxPicks, 3);
      expect(q.pickHint, 'Pick up to 3');
      expect(SurveyQuestion.fromJson(topics).pickHint, 'Pick 2');

      // Unset limits keep the old behaviour.
      final open = SurveyQuestion.fromJson({
        ...vibe,
        'minVal': null,
        'maxVal': null,
      });
      expect(open.maxPicks, isNull);
      expect(open.pickHint, 'Select all that apply.');

      // A rating's bounds are its scale, not a pick count.
      final rating = SurveyQuestion.fromJson({
        'id': 'r',
        'questionType': 'RATING',
        'minVal': 1,
        'maxVal': 5,
      });
      expect(rating.pickHint, isNull);
      expect(rating.maxPicks, isNull);
    });

    test('an answer counts only within the pick range', () {
      final q = SurveyQuestion.fromJson(topics);
      SurveyAnswer picks(List<String> ids) =>
          SurveyAnswer(questionId: 't1', optionIds: ids);

      expect(q.isAnswered(null), isFalse);
      expect(q.isAnswered(picks(['h'])), isFalse);
      expect(q.isAnswered(picks(['h', 's'])), isTrue);
      expect(q.isAnswered(picks(['h', 's', 'f'])), isFalse);
    });

    testWidgets('the survey shows the limit, caps picks and waits for the '
        'minimum', (tester) async {
      final api = surveyApi(questions: const [topics]);
      await open(tester, api, Routes.survey, 's-1');

      expect(find.textContaining('Pick 2', findRichText: true), findsOneWidget);
      expect(handlerOf(tester, 'Submit'), isNull);

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(handlerOf(tester, 'Submit'), isNull, reason: 'one of two');

      await tester.tap(find.text('Science'));
      await tester.pumpAndSettle();
      // A third pick is refused, not added.
      await tester.tap(find.text('Football'));
      await tester.pumpAndSettle();
      expect(handlerOf(tester, 'Submit'), isNotNull);

      await tester.tap(find.widgetWithText(InkWell, 'Submit'));
      await tester.pumpAndSettle();
      expect(api.bodyOf('POST /mobile/surveys/s-1/submit'), {
        'answers': [
          {
            'questionId': 't1',
            'optionIds': ['h', 's'],
          },
        ],
        'deviceId': isNotEmpty,
      });
    });
  });

  // Onboarding rewards wait in the pending balance until the last card.
  testWidgets('a held survey reward says it is under review', (tester) async {
    final api = surveyApi();
    await open(tester, api, Routes.survey, 's-1');

    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, 'Submit'));
    await tester.pumpAndSettle();

    expect(find.text('Success'), findsOneWidget);
    expect(find.textContaining('under review'), findsOneWidget);
    expect(find.textContaining('will be added to your wallet'), findsNothing);
  });

  testWidgets('a held quiz reward says it is under review', (tester) async {
    final api = FakeApi({
      ...earnRoutes(),
      'GET /mobile/quizzes/q-1': ok({
        'id': 'q-1',
        'title': 'Brain teaser · 2',
        'questions': [
          {
            'id': 'q1',
            'questionText': 'Who wrote the national anthem?',
            'options': [
              {'id': 'o1', 'optionText': 'Rabindranath Tagore'},
            ],
          },
        ],
      }),
      'POST /mobile/quizzes/q-1/submit': ok({
        'score': 0,
        'totalQuestions': 1,
        // Every answer pays on the onboarding quiz.
        'passed': true,
        'rewardAmount': 2,
        'rewardHeld': true,
      }),
    });
    await open(tester, api, Routes.quiz, 'q-1');

    await tester.tap(find.text('Rabindranath Tagore'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, 'Submit'));
    await tester.pumpAndSettle();

    expect(find.text('Success'), findsOneWidget);
    expect(find.textContaining('under review'), findsOneWidget);
  });

  group('ONBOARDING_REQUIRED', () {
    FakeReply refused() => apiError(
      'ONBOARDING_REQUIRED',
      status: 403,
      message: 'Complete onboarding first',
    );

    testWidgets('opening another survey goes back to the Uparjon tab', (
      tester,
    ) async {
      final api = surveyApi();
      api.routes['GET /mobile/surveys/s-1'] = refused();
      await open(tester, api, Routes.survey, 's-1');

      expect(find.byType(SurveyScreen), findsNothing);
      expect(find.byType(EarnScreen), findsOneWidget);
      expect(
        find.text('Finish your welcome surveys first to unlock more tasks.'),
        findsOneWidget,
      );
      // A rule about progress, not an expired session.
      expect(find.text('Complete onboarding first'), findsNothing);
      expect(api.callCount('POST /auth/refresh'), 0);
    });

    testWidgets('a quiz refused on submit goes back too', (tester) async {
      final api = FakeApi({
        ...earnRoutes(),
        'GET /mobile/quizzes/q-1': ok({
          'id': 'q-1',
          'title': 'General knowledge',
          'questions': [
            {
              'id': 'q1',
              'questionText': 'Capital of Bangladesh?',
              'options': [
                {'id': 'o1', 'optionText': 'Dhaka'},
              ],
            },
          ],
        }),
        'POST /mobile/quizzes/q-1/submit': refused(),
      });
      await open(tester, api, Routes.quiz, 'q-1');

      await tester.tap(find.text('Dhaka'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, 'Submit'));
      await tester.pumpAndSettle();

      expect(find.byType(QuizScreen), findsNothing);
      expect(find.byType(EarnScreen), findsOneWidget);
    });

    testWidgets('a campaign ad refused at start goes back too', (tester) async {
      final ad = contentItem();
      final api = FakeApi({
        ...earnRoutes(ads: [ad]),
        'GET /mobile/content/ad-1': ok({'item': ad, 'questions': []}),
        'POST /ad-views/start': refused(),
      });
      await open(tester, api, Routes.contentItem, 'ad-1');

      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();

      expect(find.byType(EarnScreen), findsOneWidget);
      expect(find.text('Could not verify'), findsNothing);
    });
  });

  // Onboarding cards come back in the app's language.
  testWidgets('every request says which language to answer in', (tester) async {
    final api = surveyApi();
    await open(tester, api, Routes.survey, 's-1');
    expect(api.headersOf('GET /mobile/surveys/s-1')!['Accept-Language'], 'en');
  });

  testWidgets('Bangla asks for Bangla', (tester) async {
    final api = surveyApi();
    await open(tester, api, Routes.survey, 's-1', prefs: {'locale': 'bn'});
    expect(api.headersOf('GET /mobile/surveys/s-1')!['Accept-Language'], 'bn');
  });
}
