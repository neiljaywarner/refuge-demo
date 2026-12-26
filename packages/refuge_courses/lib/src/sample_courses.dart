import 'package:refuge_courses/src/models/course.dart';
import 'package:refuge_courses/src/models/course_lesson.dart';
import 'package:refuge_courses/src/models/course_section.dart';
import 'package:refuge_courses/src/models/lesson_quiz_question.dart';
import 'package:refuge_courses/src/models/lesson_resource.dart';

/// Public demo playback id already used by `refuge_course_video` tests.
const demoCoursePlaybackId = 'DS00Spx1CV902MCtPj5WknGlR102V5HFkDe';

/// Generic sample catalog for the example app and widget tests.
final genericSampleCourses = <Course>[
  Course(
    id: 'community-building-101',
    title: 'Community Building 101',
    description: 'Host a first gathering, set shared norms, and keep notes.',
    sections: [
      CourseSection(
        id: 'cb-start',
        title: 'Getting started',
        order: 1,
        lessons: [
          const CourseLesson(
            id: 'cb-welcome',
            sectionId: 'cb-start',
            title: 'Welcome',
            order: 1,
            summary: 'See how a short course is organized.',
            markdownContent:
                'This lesson introduces the outline, the player, and how progress is saved.\n\n'
                '- Open the outline\n'
                '- Play the lesson video when you are ready\n'
                '- Mark the lesson complete',
            videoPlaybackId: demoCoursePlaybackId,
            videoDuration: 95,
          ),
          CourseLesson(
            id: 'cb-norms',
            sectionId: 'cb-start',
            title: 'Shared norms',
            order: 2,
            summary: 'Agree on a few habits before the first session.',
            markdownContent:
                'Pick two norms the group can keep. Write them down so later lessons can refer back.',
            reflectionPrompt: 'Which two norms would you keep for a first gathering?',
            quiz: [
              LessonQuizQuestion(
                id: 'cb-norms-q1',
                prompt: 'What should a first gathering publish before it starts?',
                options: const [
                  'A private attendee list',
                  'A short agenda and shared norms',
                  'Unrelated announcements',
                ],
                correctIndex: 1,
              ),
            ],
          ),
        ],
      ),
      CourseSection(
        id: 'cb-practice',
        title: 'Practice',
        order: 2,
        lessons: [
          const CourseLesson(
            id: 'cb-gathering',
            sectionId: 'cb-practice',
            title: 'Host a first gathering',
            order: 1,
            summary: 'Use the checklist and worksheet.',
            markdownContent: 'Walk through the checklist, then save a short reflection.',
            resources: [
              LessonResource(
                title: 'Gathering checklist',
                url: 'https://example.com/community-building/checklist.pdf',
                kind: .pdf,
              ),
              LessonResource(
                title: 'Norms worksheet',
                url: 'https://example.com/community-building/norms',
                kind: .link,
              ),
            ],
            reflectionPrompt: 'What is one thing you will prepare before hosting?',
          ),
        ],
      ),
    ],
  ),
  Course(
    id: 'product-craft-basics',
    title: 'Product Craft Basics',
    description: 'Write a small problem statement and review a simple draft.',
    sections: [
      CourseSection(
        id: 'pc-start',
        title: 'Drafting',
        order: 1,
        lessons: [
          const CourseLesson(
            id: 'pc-problem',
            sectionId: 'pc-start',
            title: 'Name the problem',
            order: 1,
            summary: 'Describe the learner problem in one paragraph.',
            markdownContent: 'Write who it is for, what is hard today, and what better looks like.',
            reflectionPrompt: 'What problem will your draft try to solve?',
          ),
        ],
      ),
    ],
  ),
];
