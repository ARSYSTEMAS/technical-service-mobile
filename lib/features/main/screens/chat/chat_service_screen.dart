import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:tsmobile/core/theme/app.styles.dart';
import 'package:tsmobile/models/messages_model.dart';
import 'package:tsmobile/providers/message_provider.dart';
import 'package:tsmobile/providers/tikets_provider.dart';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:tsmobile/theme/tema.dart';

class ChatScreen extends StatefulWidget {
  static const String route = 'chat-client-ticket-route';
  final String ticketId;

  ChatScreen({Key? key, required this.ticketId}) : super(key: key);

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final TextEditingController _controller = TextEditingController();
  late PusherChannelsClient client;
  late StreamSubscription<ChannelReadEvent> messageSubscription;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    connectToPusher();
    startPeriodicFetch();
  }

  @override
  void dispose() {
    messageSubscription.cancel();
    client.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      connectToPusher();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      client.disconnect();
    }
  }

  void connectToPusher() async {
    PusherChannelsPackageLogger.enableLogs();

    const options = PusherChannelsOptions.fromCluster(
      host: '3.137.100.242',
      scheme: 'wss',
      cluster: 'qcxvi4ijlcw1bddsmfyq',
      key: 'vabvfgptnghqkzsbh1xz',
      port: 8080,
    );

    client = PusherChannelsClient.websocket(
      options: options,
      connectionErrorHandler: (exception, trace, refresh) async {
        print("Error de conexión: $exception");
        refresh();
      },
    );

    final channel =
        client.publicChannel('App.Models.Ticket.${widget.ticketId}');

    messageSubscription = channel.bind('NewComment').listen((event) {
      final newMessage = Message.fromJson(event.data as Map<String, dynamic>);
      Provider.of<MessageProvider>(context, listen: false)
          .addMessage(newMessage);
    });

    client.onConnectionEstablished.listen((_) {
      channel.subscribeIfNotUnsubscribed();
    });

    unawaited(client.connect());
  }

  void startPeriodicFetch() {
    _timer = Timer.periodic(Duration(seconds: 5), (Timer timer) {
      fetchMessages();
    });
  }

  Future<void> fetchMessages() async {
    try {
      await Provider.of<MessageProvider>(context, listen: false)
          .loadMessages("Ticket", int.parse(widget.ticketId));
    } catch (e) {
      print('Error al cargar los mensajes: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDarkMode ? AppColors.darkBackground : AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: isDarkMode ? AppColors.darkOnPrimary : AppColors.onPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        backgroundColor: AppColors.primary,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ticket #${widget.ticketId}',
              style: AppStyle.txtPoppinsSemiBold18White,
            ),
            Consumer<TicketProvider>(
              builder: (context, ticketProvider, child) {
                final ticket = ticketProvider.ticketInfo;
                return Text(
                  ticket?.customerName ?? 'Cargando...',
                  style: TextStyle(
                    color: AppColors.onPrimary.withOpacity(0.8),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                );
              },
            ),
          ],
        ),
        elevation: 0,
      ),
      body: FutureBuilder<void>(
        future: Provider.of<MessageProvider>(context, listen: false)
            .loadMessages("Ticket", int.parse(widget.ticketId)),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
                child: Text('Error al cargar los mensajes: ${snapshot.error}'));
          } else {
            return Consumer<MessageProvider>(
              builder: (context, messageProvider, child) {
                final messages = messageProvider.messages;
                messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));

                return Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          final timeString =
                              DateFormat('HH:mm').format(message.createdAt);
                          final isOwnMessage = message.commentatorType ==
                              "App\\Models\\Technical";

                          return Padding(
                            padding: const EdgeInsets.symmetric(
                                vertical: 4, horizontal: 16),
                            child: Align(
                              alignment: isOwnMessage
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth:
                                      MediaQuery.of(context).size.width * 0.75,
                                ),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12, horizontal: 16),
                                decoration: BoxDecoration(
                                  color: isOwnMessage
                                      ? AppColors.primary
                                      : isDarkMode
                                          ? AppColors.darkSurface
                                          : AppColors.surface,
                                  borderRadius: BorderRadius.only(
                                    topLeft: const Radius.circular(16),
                                    topRight: const Radius.circular(16),
                                    bottomLeft:
                                        Radius.circular(isOwnMessage ? 16 : 4),
                                    bottomRight:
                                        Radius.circular(isOwnMessage ? 4 : 16),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: isOwnMessage
                                      ? CrossAxisAlignment.end
                                      : CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      message.comment,
                                      style: TextStyle(
                                        color: isOwnMessage
                                            ? AppColors.onPrimary
                                            : isDarkMode
                                                ? AppColors.darkTextPrimary
                                                : AppColors.textPrimary,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      timeString,
                                      style: TextStyle(
                                        color: isOwnMessage
                                            ? AppColors.onPrimary
                                                .withOpacity(0.7)
                                            : isDarkMode
                                                ? AppColors.darkTextSecondary
                                                : AppColors.textSecondary,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: isDarkMode
                            ? AppColors.darkSurface
                            : AppColors.surface,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              style: TextStyle(
                                color: isDarkMode
                                    ? AppColors.darkTextPrimary
                                    : AppColors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Escribe un mensaje...',
                                hintStyle: TextStyle(
                                  color: isDarkMode
                                      ? AppColors.darkTextSecondary
                                      : AppColors.textSecondary,
                                ),
                                filled: true,
                                fillColor: isDarkMode
                                    ? AppColors.darkBackground
                                    : AppColors.background,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: Icon(
                                Icons.send,
                                color: AppColors.onPrimary,
                              ),
                              onPressed: () =>
                                  sendMessage(context, _controller.text),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          }
        },
      ),
    );
  }

  void sendMessage(BuildContext context, String text) async {
    if (text.isNotEmpty) {
      final messageProvider =
          Provider.of<MessageProvider>(context, listen: false);
      final messageSend = Message(
        id: 0, // Placeholder ID, will be set by the backend
        commentableType: "Ticket",
        commentableId: int.parse(widget.ticketId),
        commentatorType: "",
        commentatorId: 17, // Example ID
        comment: text,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      try {
        await messageProvider.addMessage(messageSend);
        await messageProvider.loadMessages(
            'Ticket', int.parse(widget.ticketId));
        _controller.clear();
      } catch (e) {
        print('Error enviando el mensaje: $e');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text('Error enviando el mensaje. Por favor, inténtalo de nuevo.'),
        ));
      }
    }
  }
}
