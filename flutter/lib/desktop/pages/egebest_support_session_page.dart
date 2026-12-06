import 'package:dash_chat_2/dash_chat_2.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import '../../common.dart';
import '../../models/chat_model.dart';
import '../widgets/egebest_brand.dart';

class EgebestSupportSessionPage extends StatefulWidget {
  const EgebestSupportSessionPage({super.key});
  @override
  State<EgebestSupportSessionPage> createState() =>
      _EgebestSupportSessionPageState();
}

class _EgebestSupportSessionPageState extends State<EgebestSupportSessionPage> {
  final _text = TextEditingController();
  int? _selected;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _send(int id, String peer) {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    final model = gFFI.chatModel;
    model.changeCurrentKey(MessageKey(peer, id));
    model.send(
        ChatMessage(text: text, user: model.me, createdAt: DateTime.now()));
    _text.clear();
  }

  @override
  Widget build(BuildContext context) => Theme(
      data: ThemeData(
          brightness: Brightness.light,
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFC71935)),
          fontFamily: 'Segoe UI'),
      child: Scaffold(
          backgroundColor: const Color(0xFFF5F6F9),
          body: AnimatedBuilder(
              animation: Listenable.merge([gFFI.serverModel, gFFI.chatModel]),
              builder: (context, _) {
                final clients = gFFI.serverModel.clients
                    .where((c) =>
                        c.authorized && !c.disconnected && !c.isFileTransfer)
                    .toList();
                final matching = clients.where((c) => c.id == (_selected ?? gFFI.chatModel.currentKey.connId));
                final client = matching.isNotEmpty
                    ? matching.first
                    : (clients.isEmpty ? null : clients.first);
                final messages = client == null
                    ? <ChatMessage>[]
                    : gFFI
                            .chatModel
                            .messages[MessageKey(client.peerId, client.id)]
                            ?.chatMessages ??
                        <ChatMessage>[];
                return Column(children: [
                  DragToMoveArea(
                      child: SizedBox(
                          height: 42,
                          child: Row(children: [
                            const SizedBox(width: 18),
                            const Expanded(
                                child: Text('EgeBEST Remote · Destek oturumu')),
                            IconButton(
                                tooltip: 'Küçült',
                                onPressed: () => windowManager.minimize(),
                                icon: const Icon(Icons.remove)),
                            IconButton(
                                tooltip: 'Oturumu sonlandır ve kapat',
                                onPressed: () => windowManager.close(),
                                icon: const Icon(Icons.close)),
                          ]))),
                  const Padding(
                      padding: EdgeInsets.fromLTRB(24, 16, 24, 16),
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: EgebestBrand())),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: clients.length > 1
                          ? DropdownButtonFormField<int>(
                              value: client?.id,
                              decoration: const InputDecoration(
                                  labelText: 'Teknisyen',
                                  border: OutlineInputBorder()),
                              items: clients
                                  .map((c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Text(c.name.isEmpty
                                          ? 'Teknisyen ${c.peerId}'
                                          : c.name)))
                                  .toList(),
                              onChanged: (id) => setState(() => _selected = id))
                          : Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                  client == null
                                      ? 'Aktif destek oturumu yok'
                                      : '${client.name.isEmpty ? "Teknisyen" : client.name} bağlı',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600)))),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  Expanded(
                      child: messages.isEmpty
                          ? const Center(
                              child: Padding(
                                  padding: EdgeInsets.all(24),
                                  child: Text(
                                      'Teknisyeninizle buradan yazışabilirsiniz.\nMesajlar destek oturumu boyunca bu pencerede görünür.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: Color(0xFF64748B),
                                          height: 1.6))))
                          : ListView.builder(
                              reverse: true,
                              padding: const EdgeInsets.all(20),
                              itemCount: messages.length,
                              itemBuilder: (context, i) {
                                final message = messages[i];
                                final own =
                                    message.user.id == gFFI.chatModel.me.id;
                                return Align(
                                    alignment: own
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Container(
                                        constraints:
                                            const BoxConstraints(maxWidth: 330),
                                        margin:
                                            const EdgeInsets.only(bottom: 10),
                                        padding: const EdgeInsets.all(14),
                                        decoration: BoxDecoration(
                                            color: own
                                                ? const Color(0xFFC71935)
                                                : Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(14)),
                                        child: SelectableText(message.text,
                                            style: TextStyle(
                                                color: own
                                                    ? Colors.white
                                                    : const Color(0xFF172033),
                                                height: 1.4))));
                              })),
                  Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: Row(children: [
                        Expanded(
                            child: TextField(
                                controller: _text,
                                enabled: client != null,
                                maxLength: 4000,
                                decoration: const InputDecoration(
                                    hintText: 'Mesajınızı yazın',
                                    counterText: '',
                                    border: OutlineInputBorder()),
                                onSubmitted: (_) {
                                  if (client != null) {
                                    _send(client.id, client.peerId);
                                  }
                                })),
                        const SizedBox(width: 8),
                        IconButton.filled(
                            tooltip: 'Gönder',
                            onPressed: client == null
                                ? null
                                : () => _send(client.id, client.peerId),
                            icon: const Icon(Icons.send_outlined)),
                      ])),
                  Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                              onPressed: client == null
                                  ? null
                                  : () => gFFI.serverModel
                                      .closeAll(byOperator: true),
                              icon: Icon(client == null
                                  ? Icons.check_circle_outline
                                  : Icons.stop_circle_outlined),
                              label: Text(client == null
                                  ? 'Bağlantıya hazır'
                                  : 'Bağlantıyı sonlandır')))),
                ]);
              })));
}
