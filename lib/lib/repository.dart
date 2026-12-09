import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class AnnouncementRepository {
  static const _adsKey = 'announcements_v1';
  static const _favKey = 'favorites_v1';
  static const _chatKey = 'chat_messages_v1';
  static const _blockedKey = 'blocked_ads_v1';

  Future<List<Announcement>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_adsKey);
    if (raw == null) {
      final seeded = _seed();
      await saveAll(seeded);
      return seeded;
    }
    return (jsonDecode(raw) as List)
        .map((e) => Announcement.fromMap(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> saveAll(List<Announcement> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _adsKey, jsonEncode(list.map((e) => e.toMap()).toList()));
  }

  Future<void> add(Announcement a) async {
    final list = await loadAll();
    list.insert(0, a);
    await saveAll(list);
  }

  Future<void> delete(String id) async {
    final list = await loadAll();
    list.removeWhere((a) => a.id == id);
    await saveAll(list);
  }

  Future<Set<String>> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_favKey) ?? []).toSet();
  }

  Future<void> toggleFavorite(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final favs = (prefs.getStringList(_favKey) ?? []).toSet();
    favs.contains(id) ? favs.remove(id) : favs.add(id);
    await prefs.setStringList(_favKey, favs.toList());
  }

  Future<Set<String>> loadBlockedAds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_blockedKey) ?? []).toSet();
  }

  Future<void> blockAd(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final blocked = (prefs.getStringList(_blockedKey) ?? []).toSet();
    blocked.add(id);
    await prefs.setStringList(_blockedKey, blocked.toList());
  }

  Future<List<ChatMessage>> loadMessages(String announcementId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_chatKey);
    if (raw == null) {
      final seeded = _seedMessages(announcementId);
      await saveAllMessages(seeded);
      return seeded;
    }
    final all = (jsonDecode(raw) as List)
        .map((e) => ChatMessage.fromMap(Map<String, dynamic>.from(e)))
        .toList();
    final filtered = all.where((m) => m.announcementId == announcementId).toList();
    filtered.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return filtered;
  }

  Future<void> saveAllMessages(List<ChatMessage> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _chatKey, jsonEncode(list.map((e) => e.toMap()).toList()));
  }

  Future<void> sendMessage(ChatMessage msg) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_chatKey);
    List<ChatMessage> all = [];
    if (raw != null) {
      all = (jsonDecode(raw) as List)
          .map((e) => ChatMessage.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    }
    all.add(msg);
    await prefs.setString(_chatKey, jsonEncode(all.map((e) => e.toMap()).toList()));
  }

  List<ChatMessage> _seedMessages(String announcementId) {
    final now = DateTime.now();
    return [
      ChatMessage(
        id: 'm1_$announcementId',
        announcementId: announcementId,
        senderName: 'Vendeur',
        text: 'Bonjour ! Cet article est toujours disponible. Intéressé ?',
        createdAt: now.subtract(const Duration(minutes: 30)),
        isMe: false,
      ),
    ];
  }

  List<Announcement> _seed() {
    final now = DateTime.now();
    return [
      Announcement(id: 's1', title: 'iPhone 13 Pro 128 Go', description: 'Très bon état, facture disponible, boîte complète.', price: 65000, categoryId: 'electronique', city: 'Alger', contactPhone: '0555 00 00 01', type: 'vente', createdAt: now.subtract(const Duration(hours: 2))),
      Announcement(id: 's2', title: 'Toyota Yaris 2019 essence', description: '78 000 km, entretien à jour, papiers en règle.', price: 1800000, categoryId: 'vehicules', city: 'Oran', contactPhone: '0555 00 00 02', type: 'vente', createdAt: now.subtract(const Duration(hours: 5))),
      Announcement(id: 's3', title: 'Cherche appartement F3 à louer', description: 'Budget 40 000 DA/mois, centre-ville de préférence.', price: 40000, categoryId: 'immobilier', city: 'Constantine', contactPhone: '0555 00 00 03', type: 'achat', createdAt: now.subtract(const Duration(days: 1))),
      Announcement(id: 's4', title: 'Canapé d angle 5 places', description: 'Tissu gris, très confortable, cause déménagement.', price: 45000, categoryId: 'maison', city: 'Alger', contactPhone: '0555 00 00 04', type: 'vente', createdAt: now.subtract(const Duration(days: 2))),
      Announcement(id: 's5', title: 'Cours de soutien maths', description: 'Niveau lycée, à domicile ou en ligne.', price: 2500, categoryId: 'services', city: 'Blida', contactPhone: '0555 00 00 05', type: 'vente', createdAt: now.subtract(const Duration(days: 3))),
    ];
  }
}
