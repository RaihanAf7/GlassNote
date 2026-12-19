#!/usr/bin/env bash
# Jalankan sekali di folder proyek ini: bash setup.sh
set -e
flutter create --org com.glassnote --project-name glassnote --platforms android,ios .
flutter pub add flutter_riverpod go_router hive_flutter flutter_secure_storage crypto encrypt \
  firebase_core firebase_auth google_sign_in cloud_firestore intl uuid shared_preferences \
  home_widget google_fonts package_info_plus local_auth
flutter pub add hive_flutter
flutter pub get
flutter analyze
echo "Selesai. Jalankan: flutter run"
