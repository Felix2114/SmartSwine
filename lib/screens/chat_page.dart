import 'package:flutter/material.dart';

import '../services/huggingface_chat_service.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  static const _pink = Color.fromARGB(255, 211, 35, 166);
  static const _welcome =
      '¡Hola! Soy el asistente de SmartSwine. Pregúntame sobre alimentación, cuidados, salud o crianza de cerdos.';
  final _service = HuggingFaceChatService();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _messages = <ChatMessage>[];
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _service.dispose();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    final message = ChatMessage(role: 'user', content: text);
    setState(() {
      _messages.add(message);
      _error = null;
      _sending = true;
    });
    _controller.clear();
    _scrollToBottom();
    try {
      final reply = await _service.sendMessage(_messages);
      if (!mounted) return;
      setState(
        () => _messages.add(ChatMessage(role: 'assistant', content: reply)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _messages.removeLast();
        _controller.text = text;
        _error =
            error is ChatServiceException
                ? error.message
                : 'No se pudo enviar el mensaje. Inténtalo de nuevo.';
      });
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final messages = [
      const ChatMessage(role: 'assistant', content: _welcome),
      ..._messages,
    ];
    return Scaffold(
      backgroundColor: const Color(0xfff8e8ff),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: _pink,
        title: const Text('Asistente porcino'),
        actions: [
          IconButton(
            tooltip: 'Limpiar conversación',
            onPressed:
                _sending
                    ? null
                    : () => setState(() {
                      _messages.clear();
                      _error = null;
                    }),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  final isUser = message.role == 'user';
                  return Align(
                    alignment:
                        isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 400),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isUser ? _pink : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: SelectableText(
                        message.content,
                        style: TextStyle(
                          color: isUser ? Colors.white : Colors.black87,
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_sending)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('Consultando...'),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Text(
                  _error!,
                  style: TextStyle(color: Colors.red.shade800),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: !_sending,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Pregunta sobre cerdos...',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Enviar',
                    onPressed: _sending ? null : _sendMessage,
                    style: IconButton.styleFrom(backgroundColor: _pink),
                    icon: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
