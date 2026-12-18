import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/local/session_storage.dart';
import '../../data/repositories/mapss_repository.dart';

/// Current UI language ('en' | 'ar'), persisted between launches.
class LocaleCubit extends Cubit<Locale> {
  LocaleCubit(SessionStorage storage, MapssRepository repo)
      : _storage = storage,
        _repo = repo,
        super(Locale(storage.languageCode ?? 'en')) {
    _repo.setLanguage(state.languageCode);
  }

  final SessionStorage _storage;
  final MapssRepository _repo;

  bool get isArabic => state.languageCode == 'ar';

  void toggle() => set(isArabic ? 'en' : 'ar');

  Future<void> set(String code) async {
    _repo.setLanguage(code);
    emit(Locale(code));
    await _storage.setLanguageCode(code);
  }
}
