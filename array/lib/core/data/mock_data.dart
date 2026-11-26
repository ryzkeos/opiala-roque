import 'models.dart';

class MockData {
  MockData._();

  static const List<CollectionSlot> slots = [
    CollectionSlot(index: 0, label: 'PHP 1000', market_count: 9, my_count: 1),
    CollectionSlot(index: 1, label: 'PHP 500', market_count: 27, my_count: 2),
    CollectionSlot(index: 2, label: 'PHP 200', market_count: 12, my_count: 0),
    CollectionSlot(index: 3, label: 'PHP 100', market_count: 31, my_count: 1),
    CollectionSlot(index: 4, label: 'PHP 50', market_count: 18, my_count: 0),
    CollectionSlot(index: 5, label: 'PHP 20', market_count: 24, my_count: 1),
    CollectionSlot(index: 6, label: '20 peso coin', market_count: 8, my_count: 0),
    CollectionSlot(index: 7, label: '10 peso coin', market_count: 19, my_count: 0),
    CollectionSlot(index: 8, label: '5 peso coin', market_count: 22, my_count: 0),
    CollectionSlot(index: 9, label: '1 peso coin', market_count: 40, my_count: 0),
    CollectionSlot(index: 10, label: 'Commemorative', market_count: 6, my_count: 0),
    CollectionSlot(index: 11, label: 'Error / misprint', market_count: 0, my_count: 0),
  ];

  static List<Listing> market_listings() => [
        Listing(
          id: 'l1',
          title: '1987 NDS - Uncirculated',
          denomination: 'PHP 500',
          series: 'New Design Series',
          year: 1987,
          condition: 'Uncirculated',
          price: 4500,
          seller_name: 'Mark R.',
          slot_index: 1,
          is_rare: true,
          serial: 'AB 123456',
          notes: 'Minor fold on corner. Price higher due to rarity and low print run.',
          seller_sales: 24,
        ),
        Listing(
          id: 'l2',
          title: '1987 NDS Replacement - Fine',
          denomination: 'PHP 500',
          series: 'New Design Series',
          year: 1987,
          condition: 'Fine',
          price: 3200,
          seller_name: 'Ana L.',
          slot_index: 1,
          is_rare: true,
          serial: 'BB 884210',
          notes: 'Replacement note, light handling.',
          seller_sales: 11,
        ),
        Listing(
          id: 'l3',
          title: '2001 Series - Very good',
          denomination: 'PHP 500',
          series: '2001 Series',
          year: 2001,
          condition: 'Very good',
          price: 1800,
          seller_name: 'Ben T.',
          slot_index: 1,
          serial: 'CD 552901',
          seller_sales: 8,
        ),
        Listing(
          id: 'l4',
          title: '2010 Series - Good',
          denomination: 'PHP 500',
          series: '2010 Series',
          year: 2010,
          condition: 'Good',
          price: 950,
          seller_name: 'Carlo D.',
          slot_index: 1,
          serial: 'EF 100332',
          seller_sales: 5,
        ),
        Listing(
          id: 'l5',
          title: '2018 Series - Circulated',
          denomination: 'PHP 500',
          series: '2018 Series',
          year: 2018,
          condition: 'Circulated',
          price: 700,
          seller_name: 'Liza M.',
          slot_index: 1,
          serial: 'GH 771204',
          seller_sales: 3,
        ),
      ];

  static List<Listing> latest_listings() => [
        Listing(
          id: 'l6',
          title: '1969 Series',
          denomination: 'PHP 100',
          series: '1969 Series',
          year: 1969,
          condition: 'Good condition',
          price: 950,
          seller_name: 'Mark R.',
          slot_index: 3,
          seller_sales: 24,
        ),
        Listing(
          id: 'l7',
          title: '1985 NDS',
          denomination: 'PHP 20',
          series: 'New Design Series',
          year: 1985,
          condition: 'Uncirculated',
          price: 300,
          seller_name: 'Ana L.',
          slot_index: 5,
          seller_sales: 11,
        ),
      ];

  static Listing featured_one() => Listing(
        id: 'f1',
        title: '1987',
        denomination: 'PHP 500',
        series: 'New Design Series',
        year: 1987,
        condition: 'Uncirculated',
        price: 4500,
        seller_name: 'Mark R.',
        slot_index: 1,
        is_rare: true,
        serial: 'AB 123456',
        notes: 'Minor fold on corner. Price higher due to rarity and low print run.',
        seller_sales: 24,
      );

  static Listing featured_two() => Listing(
        id: 'f2',
        title: '2010',
        denomination: 'PHP 1000',
        series: '2010 Series',
        year: 2010,
        condition: 'Uncirculated',
        price: 2200,
        seller_name: 'Carlo D.',
        slot_index: 0,
        is_rare: true,
        serial: 'ZZ 000451',
        notes: 'Low serial number.',
        seller_sales: 5,
      );

  static List<Listing> shop_listings() => [
        Listing(
          id: 's1',
          title: '1987 NDS',
          denomination: 'PHP 500',
          series: 'New Design Series',
          year: 1987,
          condition: 'Uncirculated',
          price: 4500,
          seller_name: 'Juan Dela Cruz',
          slot_index: 1,
          is_rare: true,
          buyer_count: 3,
          views: 120,
          saved: 8,
          serial: 'AB 123456',
        ),
        Listing(
          id: 's2',
          title: '1969 Series',
          denomination: 'PHP 100',
          series: '1969 Series',
          year: 1969,
          condition: 'Good',
          price: 950,
          seller_name: 'Juan Dela Cruz',
          slot_index: 3,
          buyer_count: 1,
          views: 64,
          saved: 3,
        ),
        Listing(
          id: 's3',
          title: '1985 NDS',
          denomination: 'PHP 20',
          series: 'New Design Series',
          year: 1985,
          condition: 'Uncirculated',
          price: 300,
          seller_name: 'Juan Dela Cruz',
          slot_index: 5,
          status: ListingStatus.sold,
          views: 40,
          saved: 2,
        ),
        Listing(
          id: 's5',
          title: '1998 Series',
          denomination: 'PHP 500',
          series: '1998 Series',
          year: 1998,
          condition: 'Fine',
          price: 1200,
          seller_name: 'Juan Dela Cruz',
          slot_index: 1,
          status: ListingStatus.sold,
          views: 88,
          saved: 4,
        ),
        Listing(
          id: 's4',
          title: '2010',
          denomination: 'PHP 1000',
          series: '2010 Series',
          year: 2010,
          condition: 'Uncirculated',
          price: 2200,
          seller_name: 'Juan Dela Cruz',
          slot_index: 0,
          status: ListingStatus.draft,
        ),
      ];

  static const List<ChatThread> seller_chats = [
    ChatThread(
      id: 'c1',
      person_name: 'Liza M.',
      item_label: 'PHP 500 - 1987 NDS',
      last_message: 'Payment sent, please confirm.',
      time_label: '2m',
      tag: ChatTag.paid,
      unread: true,
    ),
    ChatThread(
      id: 'c2',
      person_name: 'Carlo D.',
      item_label: 'PHP 500 - 1987 NDS',
      last_message: 'Can you lower the price a bit?',
      time_label: '1h',
      tag: ChatTag.inquiry,
      unread: true,
    ),
    ChatThread(
      id: 'c3',
      person_name: 'Ben T.',
      item_label: 'PHP 100 - 1969',
      last_message: 'Is this still available?',
      time_label: 'Yesterday',
      tag: ChatTag.inquiry,
    ),
    ChatThread(
      id: 'c4',
      person_name: 'Ana L.',
      item_label: 'PHP 20 - 1985',
      last_message: 'Thanks! Received the item.',
      time_label: 'Mon',
      tag: ChatTag.sold,
    ),
  ];

  static const List<ChatThread> buyer_chats = [
    ChatThread(
      id: 'b1',
      person_name: 'Mark R.',
      item_label: 'PHP 500 - 1987 NDS',
      last_message: 'Is the PHP 500 still available?',
      time_label: '2m',
      tag: ChatTag.inquiry,
      unread: true,
    ),
    ChatThread(
      id: 'b2',
      person_name: 'Liza M.',
      item_label: 'PHP 100 - 1969',
      last_message: 'Payment sent, please confirm.',
      time_label: '1h',
      tag: ChatTag.paid,
      unread: true,
    ),
    ChatThread(
      id: 'b3',
      person_name: 'Ana L.',
      item_label: 'PHP 20 - 1985',
      last_message: 'Thanks! Meet up on Saturday?',
      time_label: 'Yesterday',
      tag: ChatTag.inquiry,
    ),
    ChatThread(
      id: 'b4',
      person_name: 'Carlo D.',
      item_label: 'PHP 500 - 1987 NDS',
      last_message: 'Can you lower the price a bit?',
      time_label: 'Mon',
      tag: ChatTag.inquiry,
    ),
  ];

  static const List<ChatMessage> buyer_conversation = [
    ChatMessage(text: 'Hi! Is the PHP 500 (1987) still available?', from_me: false),
    ChatMessage(text: 'Yes, still available. Uncirculated.', from_me: true),
    ChatMessage(text: 'Can I see more photos of the back?', from_me: false),
    ChatMessage(text: 'Sure, sending now.', from_me: true),
    ChatMessage(text: '', from_me: true, is_photo: true),
    ChatMessage(text: 'Great. I will avail it.', from_me: false),
  ];

  static const List<ChatMessage> seller_conversation = [
    ChatMessage(text: 'Hi! I would like to avail the PHP 500 (1987).', from_me: false),
    ChatMessage(text: 'Sure! You can pay via GCash or bank transfer.', from_me: true),
    ChatMessage(text: 'Payment sent, please confirm.', from_me: false),
  ];

  static const List<BuyerEntry> item_buyers = [
    BuyerEntry(name: 'Liza M.', date_label: 'Availed - Mar 12', status: BuyerStatus.paid),
    BuyerEntry(name: 'Carlo D.', date_label: 'Availed - Mar 10', status: BuyerStatus.pending),
    BuyerEntry(name: 'Ben T.', date_label: 'Inquired - Mar 9', status: BuyerStatus.chatting),
  ];

  static const List<PurchaseEntry> purchases = [
    PurchaseEntry(label: 'PHP 100 - 1969 Series', price: 950, status: PurchaseStatus.to_pay),
    PurchaseEntry(label: 'PHP 20 - 1985 NDS', price: 300, status: PurchaseStatus.shipped),
    PurchaseEntry(label: 'PHP 500 - 1987 NDS', price: 4500, status: PurchaseStatus.completed),
  ];

  static List<Listing> listings_for_slot(CollectionSlot slot) {
    if (slot.index == 1) {
      final base = market_listings();
      final extra = <Listing>[];
      for (var i = 0; i < 5; i++) {
        extra.add(
          Listing(
            id: 'l1_extra_$i',
            title: '${2005 + i} Series - ${conditions[(i + 2) % conditions.length]}',
            denomination: slot.label,
            series: '${2005 + i} Series',
            year: 2005 + i,
            condition: conditions[(i + 2) % conditions.length],
            price: 640 - i * 40,
            seller_name: _sellers[i % _sellers.length],
            slot_index: 1,
            serial: 'XK 20${i}41${i}',
            seller_sales: 2 + i,
          ),
        );
      }
      return [...base, ...extra];
    }
    final total = slot.market_count > 8 ? 8 : slot.market_count;
    return List.generate(total, (i) {
      final year = 1985 + i * 4;
      final condition = conditions[i % conditions.length];
      return Listing(
        id: 'slot_${slot.index}_$i',
        title: '$year Series - $condition',
        denomination: slot.label,
        series: '$year Series',
        year: year,
        condition: condition,
        price: 150 + (total - i) * 180 + slot.index * 25,
        seller_name: _sellers[(i + slot.index) % _sellers.length],
        slot_index: slot.index,
        is_rare: i == 0,
        serial: 'SN ${100000 + slot.index * 1000 + i * 37}',
        seller_sales: 3 + i,
      );
    });
  }

  static const List<String> _sellers = [
    'Mark R.',
    'Ana L.',
    'Ben T.',
    'Carlo D.',
    'Liza M.',
  ];

  static const List<String> conditions = [
    'Uncirculated',
    'Almost uncirculated',
    'Very fine',
    'Fine',
    'Very good',
    'Good',
    'Circulated',
  ];

  static const List<String> denominations = [
    'PHP 1000',
    'PHP 500',
    'PHP 200',
    'PHP 100',
    'PHP 50',
    'PHP 20',
    '20 peso coin',
    '10 peso coin',
    '5 peso coin',
    '1 peso coin',
    'Commemorative',
    'Error / misprint',
  ];
}
