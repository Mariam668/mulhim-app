import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_data.dart';
import '../services/file_download.dart';
import '../services/messages_store.dart';
import '../theme/app_theme.dart';
import '../widgets/info_sheet.dart';

/// قائمة المحادثات (الرسائل المباشرة بين الشركات والمبتكرين)
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Text('الرسائل', style: GoogleFonts.tajawal(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: messagesStore,
          builder: (context, _) {
            final threads = messagesStore.threads;
            if (threads.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Text(
                    'لا توجد محادثات بعد.\nتبدأ الشركة المحادثة من صفحة الحل أو الفكرة، ويقدر المبتكر يرد عليها هنا.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted, height: 1.8),
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: threads.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final t = threads[i];
                final me = FirebaseAuth.instance.currentUser?.uid;
                final initial = t.otherName.trim().isEmpty ? '?' : String.fromCharCodes(t.otherName.trim().runes.take(1));
                return Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ChatScreen(otherUid: t.otherUid, otherName: t.otherName)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppColors.primaryLight,
                          child: Text(initial, style: GoogleFonts.tajawal(fontWeight: FontWeight.bold, color: AppColors.primary)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(t.otherName, style: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 2),
                            Text(
                              '${t.last.fromUid == me ? 'أنت: ' : ''}${t.last.text}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textSecondary),
                            ),
                          ]),
                        ),
                        Text(timeAgoText(t.last.createdAt), style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
                      ]),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// محادثة مباشرة مع طرف واحد
class ChatScreen extends StatefulWidget {
  final String otherUid, otherName;

  /// عنوان الحل/الفكرة اللي بدأت منها المحادثة (يظهر أعلى الشاشة)
  final String? contextTitle;
  const ChatScreen({super.key, required this.otherUid, required this.otherName, this.contextTitle});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final err = await messagesStore.send(toUid: widget.otherUid, toName: widget.otherName, text: text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (err != null) {
      showSnack(context, err);
    } else {
      _input.clear();
      _toBottom();
    }
  }

  Future<void> _attach() async {
    if (_sending) return;
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg'],
      withData: true,
    );
    final f = res?.files.single;
    if (f == null || f.bytes == null) return;
    if (f.bytes!.length > MessagesStore.maxFileBytes) {
      if (mounted) showSnack(context, 'حجم المستند كبير، الحد الأقصى 600 كيلوبايت');
      return;
    }
    setState(() => _sending = true);
    final err = await messagesStore.send(
      toUid: widget.otherUid,
      toName: widget.otherName,
      text: _input.text,
      fileName: f.name,
      fileBytes: f.bytes,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (err != null) {
      showSnack(context, err);
    } else {
      _input.clear();
      _toBottom();
    }
  }

  Future<void> _download(ChatMessage m) async {
    try {
      final bytes = m.fileBytes;
      if (bytes == null) return;
      final ok = await downloadFile(m.fileName ?? 'document', bytes);
      if (mounted && ok) showSnack(context, 'تم حفظ المستند');
    } catch (e) {
      if (mounted) showSnack(context, 'تعذّر حفظ المستند');
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: Column(children: [
          Text(widget.otherName, style: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w800)),
          if (widget.contextTitle != null)
            Text('بخصوص: ${widget.contextTitle}', style: GoogleFonts.tajawal(fontSize: 10, color: AppColors.textMuted)),
        ]),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListenableBuilder(
              listenable: messagesStore,
              builder: (context, _) {
                final msgs = messagesStore.withUser(widget.otherUid);
                _toBottom();
                if (msgs.isEmpty) {
                  return Center(child: Text('ابدأ المحادثة بكتابة رسالتك', style: GoogleFonts.tajawal(fontSize: 12, color: AppColors.textMuted)));
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: msgs.length,
                  itemBuilder: (context, i) {
                    final m = msgs[i];
                    final mine = m.fromUid == me;
                    return Align(
                      alignment: mine ? AlignmentDirectional.centerStart : AlignmentDirectional.centerEnd,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: mine ? AppColors.primary : AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          if (m.hasFile)
                            InkWell(
                              onTap: () => _download(m),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 6),
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: mine ? Colors.white24 : AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(Icons.description_outlined, size: 18, color: mine ? Colors.white : AppColors.primary),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(m.fileName ?? '',
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.bold, color: mine ? Colors.white : AppColors.primary)),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(Icons.download, size: 16, color: mine ? Colors.white : AppColors.primary),
                                ]),
                              ),
                            ),
                          if (!(m.hasFile && m.text == 'مستند: ${m.fileName}'))
                            Text(m.text, style: GoogleFonts.tajawal(fontSize: 13, height: 1.6, color: mine ? Colors.white : AppColors.textPrimary)),
                          const SizedBox(height: 3),
                          Text(timeAgoText(m.createdAt),
                              style: GoogleFonts.tajawal(fontSize: 9, color: mine ? Colors.white70 : AppColors.textMuted)),
                        ]),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            color: AppColors.surface,
            child: Row(children: [
              IconButton(
                tooltip: 'إرفاق مستند',
                onPressed: _sending ? null : _attach,
                icon: const Icon(Icons.attach_file, color: AppColors.textSecondary),
              ),
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                  style: GoogleFonts.tajawal(fontSize: 13),
                  decoration: const InputDecoration(hintText: 'اكتب رسالتك...'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: _sending ? null : _send,
                icon: _sending
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send, size: 18, color: Colors.white),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}