import '../models/chat_models.dart';

abstract final class MockChatData {
  static List<ChatThread> build(DateTime now) {
    return <ChatThread>[
      ChatThread(
        id: 'c1',
        technicianId: 't1',
        technicianName: 'Mahmoud Hassan',
        profession: 'Plumber',
        bookingId: 'SN-1024',
        unreadCount: 1,
        messages: <ChatMessage>[
          ChatMessage(
            id: 'm1',
            senderIsMe: true,
            text: 'Hello Mahmoud, the kitchen sink is leaking underneath.',
            sentAt: now.subtract(const Duration(minutes: 45)),
          ),
          ChatMessage(
            id: 'm2',
            senderIsMe: false,
            text:
                'I reviewed the inspection photo. I uploaded the final quote on booking #SN-1024.',
            sentAt: now.subtract(const Duration(minutes: 12)),
          ),
        ],
      ),
      ChatThread(
        id: 'c2',
        technicianId: 't2',
        technicianName: 'Karim Adel',
        profession: 'Electrician',
        bookingId: 'SN-1025',
        unreadCount: 0,
        messages: <ChatMessage>[
          ChatMessage(
            id: 'm3',
            senderIsMe: true,
            text: 'Are you available tomorrow around 12 PM?',
            sentAt: now.subtract(const Duration(hours: 5)),
          ),
          ChatMessage(
            id: 'm4',
            senderIsMe: false,
            text: 'Yes, confirmed for 12:00 PM. I will bring spare sockets.',
            sentAt: now.subtract(const Duration(hours: 4, minutes: 30)),
          ),
        ],
      ),
    ];
  }
}
