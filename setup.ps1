# Windows PowerShell: .\setup.ps1
$ErrorActionPreference = "Stop"
flutter create --org com.glassnote --project-name glassnote --platforms android,ios .
flutter pub add flutter_riverpod go_router hive_flutter flutter_secure_storage crypto encrypt `
  firebase_core firebase_auth google_sign_in cloud_firestore intl uuid shared_preferences `
  home_widget google_fonts package_info_plus local_auth
flutter pub get
flutter analyze
Write-Host "Selesai. Jalankan: flutter run"
