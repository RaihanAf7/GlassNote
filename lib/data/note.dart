import 'package:flutter/material.dart';

enum NoteColor {
  none(null, 'Tanpa warna'),
  rose(Color(0xFFE0558A), 'Merah muda'),
  amber(Color(0xFFE8890C), 'Kuning'),
  mint(Color(0xFF12A37A), 'Hijau'),
  sky(Color(0xFF3B9AE1), 'Biru'),
  violet(Color(0xFF7C5CE0), 'Ungu');

  const NoteColor(this.color, this.label);
  final Color? color;
  final String label;
}

enum NoteType { biasa, akun }

class Note {
  const Note({
    required this.id,
    this.title = '',
    this.body = '',
    this.color = NoteColor.none,
    this.type = NoteType.biasa,
    this.platform = '',
    this.email = '',
    this.password = '',
    this.locked = false,
    this.archived = false,
    this.trashed = false,
    required this.updatedAt,
    this.syncedAt,
  });

  factory Note.create({required String id, NoteType type = NoteType.biasa}) =>
      Note(id: id, type: type, updatedAt: DateTime.now());

  final String id;
  final String title;
  final String body;
  final NoteColor color;
  final NoteType type;
  final String platform;
  final String email;

  /// Selalu terenkripsi (AES-GCM). Jangan isi dengan teks polos.
  final String password;

  /// Jika [locked] true, [body] juga tersimpan terenkripsi (AES-GCM).
  final bool locked;
  final bool archived;
  final bool trashed;
  final DateTime updatedAt;
  final DateTime? syncedAt;

  Note copyWith({
    String? title,
    String? body,
    NoteColor? color,
    String? platform,
    String? email,
    String? password,
    bool? locked,
    bool? archived,
    bool? trashed,
    DateTime? updatedAt,
    DateTime? syncedAt,
  }) =>
      Note(
        id: id,
        title: title ?? this.title,
        body: body ?? this.body,
        color: color ?? this.color,
        type: type,
        platform: platform ?? this.platform,
        email: email ?? this.email,
        password: password ?? this.password,
        locked: locked ?? this.locked,
        archived: archived ?? this.archived,
        trashed: trashed ?? this.trashed,
        updatedAt: updatedAt ?? this.updatedAt,
        syncedAt: syncedAt ?? this.syncedAt,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'color': color.name,
        'type': type.name,
        'platform': platform,
        'email': email,
        'password': password,
        'locked': locked,
        'archived': archived,
        'trashed': trashed,
        'updatedAt': updatedAt.toIso8601String(),
        'syncedAt': syncedAt?.toIso8601String(),
      };

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: j['id'] as String,
        title: (j['title'] ?? '') as String,
        body: (j['body'] ?? '') as String,
        color: NoteColor.values.asNameMap()[j['color']] ?? NoteColor.none,
        type: NoteType.values.asNameMap()[j['type']] ?? NoteType.biasa,
        platform: (j['platform'] ?? '') as String,
        email: (j['email'] ?? '') as String,
        password: (j['password'] ?? '') as String,
        locked: (j['locked'] ?? false) as bool,
        archived: (j['archived'] ?? false) as bool,
        trashed: (j['trashed'] ?? false) as bool,
        updatedAt: DateTime.parse(j['updatedAt'] as String),
        syncedAt: j['syncedAt'] == null
            ? null
            : DateTime.parse(j['syncedAt'] as String),
      );
}
