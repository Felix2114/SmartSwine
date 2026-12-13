import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_swine/services/huggingface_chat_service.dart';

http.Response completion(String text) => http.Response(
  jsonEncode({
    'choices': [
      {
        'message': {'content': text},
      },
    ],
  }),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  const question = ChatMessage(role: 'user', content: '¿Qué comen los cerdos?');

  test(
    'clasifica la consulta y envía el contexto con instrucciones porcinas',
    () async {
      final requests = <Map<String, dynamic>>[];
      final service = HuggingFaceChatService(
        accessToken: 'test-token',
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer test-token');
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          return completion(
            requests.length == 1 ? 'SI' : 'Una dieta equilibrada.',
          );
        }),
      );

      expect(await service.sendMessage([question]), 'Una dieta equilibrada.');
      expect(requests, hasLength(2));
      expect(
        requests[1]['messages'][0]['content'],
        contains('exclusivamente en cerdos'),
      );
      expect(requests[1]['messages'][1]['content'], question.content);
    },
  );

  test('rechaza temas ajenos sin solicitar una respuesta al modelo', () async {
    var calls = 0;
    final service = HuggingFaceChatService(
      accessToken: 'test-token',
      client: MockClient((request) async {
        calls++;
        return completion('NO');
      }),
    );
    expect(
      await service.sendMessage([
        const ChatMessage(
          role: 'user',
          content: '¿Cuál es la capital de Francia?',
        ),
      ]),
      HuggingFaceChatService.refusal,
    );
    expect(calls, 1);
  });

  test('no envía una solicitud sin token o a una URL insegura', () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      return completion('SI');
    });
    final missingToken = HuggingFaceChatService(
      client: client,
      accessToken: '',
    );
    final unsafeEndpoint = HuggingFaceChatService(
      client: client,
      accessToken: 'test-token',
      endpoint: Uri.parse('http://example.com'),
    );
    await expectLater(
      missingToken.sendMessage([question]),
      throwsA(isA<ChatServiceException>()),
    );
    await expectLater(
      unsafeEndpoint.sendMessage([question]),
      throwsA(isA<ChatServiceException>()),
    );
    expect(calls, 0);
  });

  test('explica el error de facturación 402', () async {
    final service = HuggingFaceChatService(
      accessToken: 'test-token',
      client: MockClient((request) async => http.Response('', 402)),
    );
    await expectLater(
      service.sendMessage([question]),
      throwsA(
        isA<ChatServiceException>().having(
          (error) => error.message,
          'mensaje',
          contains('créditos'),
        ),
      ),
    );
  });

  test(
    'maneja errores y respuestas inválidas sin exponer el cuerpo del servidor',
    () async {
      final service = HuggingFaceChatService(
        accessToken: 'test-token',
        client: MockClient(
          (request) async => http.Response('detalle privado', 401),
        ),
      );
      await expectLater(
        service.sendMessage([question]),
        throwsA(
          predicate(
            (e) =>
                e is ChatServiceException &&
                !e.message.contains('detalle privado'),
          ),
        ),
      );
      final invalid = HuggingFaceChatService(
        accessToken: 'test-token',
        client: MockClient((request) async => http.Response('{}', 200)),
      );
      await expectLater(
        invalid.sendMessage([question]),
        throwsA(isA<ChatServiceException>()),
      );
    },
  );
}
