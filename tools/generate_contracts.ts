import fs from 'fs';
import path from 'path';

const projectRoot = path.resolve(__dirname, '..');
const docsDir = path.resolve(projectRoot, 'docs');
const adminTypesDir = path.resolve(projectRoot, 'admin/src/types');
const libModelsDir = path.resolve(projectRoot, 'lib/core/models');

if (!fs.existsSync(docsDir)) fs.mkdirSync(docsDir, { recursive: true });
if (!fs.existsSync(adminTypesDir)) fs.mkdirSync(adminTypesDir, { recursive: true });
if (!fs.existsSync(libModelsDir)) fs.mkdirSync(libModelsDir, { recursive: true });

// 1. Generate OpenAPI 3.1 JSON Specification
const openApiSpec = {
  openapi: '3.1.0',
  info: {
    title: 'Prep404 Distributed Core API Specification',
    version: '1.0.0',
    description: 'Authoritative OpenAPI contract for Prep404 Mobile, Admin Studio, and Edge services.',
    contact: {
      name: 'Prep404 Engineering Team',
      email: 'engineering@prep404.com',
    },
  },
  servers: [
    { url: 'http://localhost:4040', description: 'Local Fastify Core Daemon' },
    { url: 'https://api.prep404.com', description: 'Production Edge Gateway' },
  ],
  paths: {
    '/api/v1/admission-plan/patterns': {
      get: {
        summary: 'Query dynamic admission test patterns and blueprints',
        parameters: [
          { name: 'universityCode', in: 'query', schema: { type: 'string' } },
          { name: 'category', in: 'query', schema: { type: 'string' } },
        ],
        responses: {
          '200': {
            description: 'List of admission test patterns',
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  properties: {
                    success: { type: 'boolean' },
                    count: { type: 'integer' },
                    patterns: {
                      type: 'array',
                      items: { $ref: '#/components/schemas/AdmissionPattern' },
                    },
                  },
                },
              },
            },
          },
        },
      },
    },
    '/api/v1/exam/{slug}/submit': {
      post: {
        summary: 'Submit candidate exam answers for authoritative scoring',
        parameters: [{ name: 'slug', in: 'path', required: true, schema: { type: 'string' } }],
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: { $ref: '#/components/schemas/ExamSubmissionRequest' },
            },
          },
        },
        responses: {
          '200': {
            description: 'Scoring receipt and percentile analysis',
            content: {
              'application/json': {
                schema: { $ref: '#/components/schemas/ExamScoringResponse' },
              },
            },
          },
        },
      },
    },
    '/api/v1/user/onboarding': {
      post: {
        summary: 'Submit candidate onboarding setup profile',
        requestBody: {
          required: true,
          content: {
            'application/json': {
              schema: { $ref: '#/components/schemas/UserProfileSync' },
            },
          },
        },
        responses: {
          '200': {
            description: 'Candidate profile saved receipt',
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  properties: {
                    success: { type: 'boolean' },
                    message: { type: 'string' },
                    user: { $ref: '#/components/schemas/UserProfileSync' },
                  },
                },
              },
            },
          },
        },
      },
    },
  },
  components: {
    schemas: {
      QuestionOption: {
        type: 'object',
        required: ['id', 'text'],
        properties: {
          id: { type: 'string', description: 'Option identifier (A, B, C, D)' },
          text: { type: 'string', description: 'Option text or LaTeX body' },
        },
      },
      Question: {
        type: 'object',
        required: ['id', 'questionText', 'options'],
        properties: {
          id: { type: 'string', format: 'uuid' },
          questionText: { type: 'string' },
          hasMath: { type: 'boolean', default: false },
          options: { type: 'array', items: { $ref: '#/components/schemas/QuestionOption' } },
          difficultyRating: { type: 'number', default: 1.0 },
        },
      },
      AdmissionSection: {
        type: 'object',
        required: ['name', 'marks', 'weight'],
        properties: {
          name: { type: 'string' },
          marks: { type: 'integer' },
          weight: { type: 'integer' },
          topics: { type: 'array', items: { type: 'string' } },
        },
      },
      AdmissionPattern: {
        type: 'object',
        required: ['id', 'universityId', 'universityCode', 'slug', 'patternName', 'totalMarks', 'durationMinutes', 'sections'],
        properties: {
          id: { type: 'string', format: 'uuid' },
          universityId: { type: 'string', format: 'uuid' },
          universityCode: { type: 'string' },
          slug: { type: 'string' },
          patternName: { type: 'string' },
          totalMarks: { type: 'number' },
          durationMinutes: { type: 'integer' },
          hasNegativeMarking: { type: 'boolean' },
          negativeMarkingPenalty: { type: 'number' },
          sections: { type: 'array', items: { $ref: '#/components/schemas/AdmissionSection' } },
        },
      },
      ExamSubmissionRequest: {
        type: 'object',
        required: ['examId', 'answers', 'timeSpentSeconds'],
        properties: {
          examId: { type: 'string', format: 'uuid' },
          sessionId: { type: 'string', format: 'uuid' },
          answers: { type: 'object', additionalProperties: { type: 'string' } },
          timeSpentSeconds: { type: 'integer' },
        },
      },
      ExamScoringResponse: {
        type: 'object',
        required: ['success', 'submissionId', 'score', 'correctCount', 'wrongCount', 'unansweredCount', 'accuracyPercent'],
        properties: {
          success: { type: 'boolean' },
          submissionId: { type: 'string', format: 'uuid' },
          score: { type: 'number' },
          correctCount: { type: 'integer' },
          wrongCount: { type: 'integer' },
          unansweredCount: { type: 'integer' },
          accuracyPercent: { type: 'number' },
          rank: { type: 'integer' },
          percentile: { type: 'number' },
        },
      },
      UserProfileSync: {
        type: 'object',
        required: ['id', 'fullName', 'email', 'academicBatch', 'targetUniversities'],
        properties: {
          id: { type: 'string' },
          fullName: { type: 'string' },
          email: { type: 'string', format: 'email' },
          phone: { type: 'string' },
          academicBatch: { type: 'string' },
          targetUniversities: { type: 'array', items: { type: 'string' } },
          studyHorizonDays: { type: 'integer', default: 30 },
        },
      },
    },
  },
};

const openApiPath = path.resolve(docsDir, 'openapi.json');
fs.writeFileSync(openApiPath, JSON.stringify(openApiSpec, null, 2), 'utf-8');
console.log(`[Contract Generator] Wrote OpenAPI spec to ${openApiPath}`);

// 2. Generate TypeScript Contract Interfaces for Admin Studio
const tsContracts = `/**
 * AUTO-GENERATED FILE - DO NOT EDIT MANUALLY.
 * Generated by tools/generate_contracts.ts from shared OpenAPI specification.
 */

export interface QuestionOptionContract {
  id: string;
  text: string;
}

export interface QuestionContract {
  id: string;
  questionText: string;
  hasMath: boolean;
  options: QuestionOptionContract[];
  difficultyRating: number;
}

export interface AdmissionSectionContract {
  name: string;
  marks: number;
  weight: number;
  topics: string[];
}

export interface AdmissionPatternContract {
  id: string;
  universityId: string;
  universityCode: string;
  slug: string;
  patternName: string;
  totalMarks: number;
  durationMinutes: number;
  hasNegativeMarking: boolean;
  negativeMarkingPenalty: number;
  sections: AdmissionSectionContract[];
}

export interface ExamSubmissionRequestContract {
  examId: string;
  sessionId?: string;
  answers: Record<string, string>;
  timeSpentSeconds: number;
}

export interface ExamScoringResponseContract {
  success: boolean;
  submissionId: string;
  score: number;
  correctCount: number;
  wrongCount: number;
  unansweredCount: number;
  accuracyPercent: number;
  rank?: number;
  percentile?: number;
}

export interface UserProfileSyncContract {
  id: string;
  fullName: string;
  email: string;
  phone?: string;
  academicBatch: string;
  targetUniversities: string[];
  studyHorizonDays: number;
}
`;

const adminTypesPath = path.resolve(adminTypesDir, 'generated_contracts.ts');
fs.writeFileSync(adminTypesPath, tsContracts, 'utf-8');
console.log(`[Contract Generator] Wrote TypeScript contract to ${adminTypesPath}`);

// 3. Generate Dart Contract Classes for Flutter Mobile App
const dartContracts = `// AUTO-GENERATED FILE - DO NOT EDIT MANUALLY.
// Generated by tools/generate_contracts.ts from shared OpenAPI specification.
import 'negative_marking.dart';

class QuestionOptionContract {
  final String id;
  final String text;

  const QuestionOptionContract({required this.id, required this.text});

  factory QuestionOptionContract.fromJson(Map<String, dynamic> json) =>
      QuestionOptionContract(
        id: json['id']?.toString() ?? '',
        text: json['text']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {'id': id, 'text': text};
}

class QuestionContract {
  final String id;
  final String questionText;
  final bool hasMath;
  final List<QuestionOptionContract> options;
  final double difficultyRating;

  const QuestionContract({
    required this.id,
    required this.questionText,
    this.hasMath = false,
    required this.options,
    this.difficultyRating = 1.0,
  });

  factory QuestionContract.fromJson(Map<String, dynamic> json) =>
      QuestionContract(
        id: json['id']?.toString() ?? '',
        questionText: json['questionText']?.toString() ?? '',
        hasMath: json['hasMath'] as bool? ?? false,
        options: (json['options'] as List? ?? [])
            .map((o) => QuestionOptionContract.fromJson(o as Map<String, dynamic>))
            .toList(),
        difficultyRating: (json['difficultyRating'] as num?)?.toDouble() ?? 1.0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'questionText': questionText,
        'hasMath': hasMath,
        'options': options.map((o) => o.toJson()).toList(),
        'difficultyRating': difficultyRating,
      };
}

class AdmissionSectionContract {
  final String name;
  final int marks;
  final int weight;
  final List<String> topics;

  const AdmissionSectionContract({
    required this.name,
    required this.marks,
    required this.weight,
    this.topics = const [],
  });

  factory AdmissionSectionContract.fromJson(Map<String, dynamic> json) =>
      AdmissionSectionContract(
        name: json['name']?.toString() ?? '',
        marks: (json['marks'] as num?)?.toInt() ?? 0,
        weight: (json['weight'] as num?)?.toInt() ?? 0,
        topics: (json['topics'] as List? ?? []).map((t) => t.toString()).toList(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'marks': marks,
        'weight': weight,
        'topics': topics,
      };
}

class AdmissionPatternContract {
  final String id;
  final String universityId;
  final String universityCode;
  final String slug;
  final String patternName;
  final double totalMarks;
  final int durationMinutes;
  final bool hasNegativeMarking;
  final double negativeMarkingPenalty;
  final List<AdmissionSectionContract> sections;

  const AdmissionPatternContract({
    required this.id,
    required this.universityId,
    required this.universityCode,
    required this.slug,
    required this.patternName,
    required this.totalMarks,
    required this.durationMinutes,
    required this.hasNegativeMarking,
    required this.negativeMarkingPenalty,
    required this.sections,
  });

  factory AdmissionPatternContract.fromJson(Map<String, dynamic> json) =>
      AdmissionPatternContract(
        id: json['id']?.toString() ?? '',
        universityId: json['universityId']?.toString() ?? '',
        universityCode: json['universityCode']?.toString() ?? '',
        slug: json['slug']?.toString() ?? '',
        patternName: json['patternName']?.toString() ?? '',
        totalMarks: (json['totalMarks'] as num?)?.toDouble() ?? 100.0,
        durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 120,
        // not stated -> the university's catalog value -> none; never assumed on at 0.25
        hasNegativeMarking: json['hasNegativeMarking'] as bool? ??
            (NegativeMarking.resolve(json, universityCode: json['universityCode']?.toString()) > 0),
        negativeMarkingPenalty:
            NegativeMarking.resolve(json, universityCode: json['universityCode']?.toString()),
        sections: (json['sections'] as List? ?? [])
            .map((s) => AdmissionSectionContract.fromJson(s as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'universityId': universityId,
        'universityCode': universityCode,
        'slug': slug,
        'patternName': patternName,
        'totalMarks': totalMarks,
        'durationMinutes': durationMinutes,
        'hasNegativeMarking': hasNegativeMarking,
        'negativeMarkingPenalty': negativeMarkingPenalty,
        'sections': sections.map((s) => s.toJson()).toList(),
      };
}

class ExamSubmissionRequestContract {
  final String examId;
  final String? sessionId;
  final Map<String, String> answers;
  final int timeSpentSeconds;

  const ExamSubmissionRequestContract({
    required this.examId,
    this.sessionId,
    required this.answers,
    required this.timeSpentSeconds,
  });

  Map<String, dynamic> toJson() => {
        'examId': examId,
        if (sessionId != null) 'sessionId': sessionId,
        'answers': answers,
        'timeSpentSeconds': timeSpentSeconds,
      };
}

class ExamScoringResponseContract {
  final bool success;
  final String submissionId;
  final double score;
  final int correctCount;
  final int wrongCount;
  final int unansweredCount;
  final double accuracyPercent;
  final int? rank;
  final double? percentile;

  const ExamScoringResponseContract({
    required this.success,
    required this.submissionId,
    required this.score,
    required this.correctCount,
    required this.wrongCount,
    required this.unansweredCount,
    required this.accuracyPercent,
    this.rank,
    this.percentile,
  });

  factory ExamScoringResponseContract.fromJson(Map<String, dynamic> json) =>
      ExamScoringResponseContract(
        success: json['success'] as bool? ?? false,
        submissionId: json['submissionId']?.toString() ?? '',
        score: (json['score'] as num?)?.toDouble() ?? 0.0,
        correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
        wrongCount: (json['wrongCount'] as num?)?.toInt() ?? 0,
        unansweredCount: (json['unansweredCount'] as num?)?.toInt() ?? 0,
        accuracyPercent:
            (json['accuracyPercent'] as num?)?.toDouble() ?? 0.0,
        rank: (json['rank'] as num?)?.toInt(),
        percentile: (json['percentile'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'success': success,
        'submissionId': submissionId,
        'score': score,
        'correctCount': correctCount,
        'wrongCount': wrongCount,
        'unansweredCount': unansweredCount,
        'accuracyPercent': accuracyPercent,
        if (rank != null) 'rank': rank,
        if (percentile != null) 'percentile': percentile,
      };
}
`;

const libModelsPath = path.resolve(libModelsDir, 'generated_contracts.dart');
fs.writeFileSync(libModelsPath, dartContracts, 'utf-8');
console.log(`[Contract Generator] Wrote Dart contract to ${libModelsPath}`);
