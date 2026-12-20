# Reprendre sur Mac

La distribution est en attente. Aucun envoi à Apple n’a été effectué.

1. Installer Xcode, un simulateur iPhone, CocoaPods et Flutter 3.47.4 sur macOS. Vérifier l’environnement avec `flutter doctor -v`.
2. Depuis la racine du projet, lancer `bash tool/ios_simulator.sh`. Le script installe les dépendances verrouillées, analyse le code et exécute le parcours de démo sur simulateur.
3. Ouvrir `ios/Runner.xcworkspace`. Dans Runner → Signing & Capabilities, sélectionner son équipe Apple et vérifier l’identifiant provisoire `app.weatherinsights.mobile`. Le projet cible iOS 15 ou plus récent. Pour un essai personnel, un compte Apple classique permet une signature temporaire dans Xcode.
4. Tester sur iPhone le changement de thème, la recherche, les réglages, puis le refus et l’autorisation de la géolocalisation et des notifications. Le widget d’écran d’accueil est implémenté uniquement sur Android.

## TestFlight

La diffusion de sa propre bêta demande une équipe inscrite à l’Apple Developer Program. Enregistrer l’identifiant définitif et créer la fiche dans App Store Connect. Utiliser une origine HTTPS pour le serveur météo et un numéro de build inédit.

```bash
flutter build ipa --release --build-number=1 --dart-define=WEATHER_API_URL=https://meteo.example.org
```

Remplacer le domaine d’exemple par le véritable serveur. Valider l’archive dans Xcode Organizer et la transmettre à App Store Connect lorsque la distribution est décidée. Après traitement, renseigner les informations requises et s’ajouter à un groupe de test interne dans TestFlight.

Le fichier codemagic.yaml fournit deux processus manuels facultatifs. ios-check vérifie le simulateur et compile sans signature. ios-testflight nécessite l’intégration App Store Connect weather-insights, un certificat de distribution, un profil et la variable WEATHER_API_URL. Il charge le build dans App Store Connect pour affectation manuelle aux testeurs internes, sans soumission automatique à la revue externe ni à l’App Store. Adapter le bundle identifier et vérifier la numérotation avant son premier usage. Aucun processus distant n’a été lancé.

[Guide Flutter pour iOS](https://docs.flutter.dev/deployment/ios) · [Comptes Apple](https://developer.apple.com/help/account/basics/about-your-developer-account) · [Testeurs internes](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/) · [Configuration Codemagic](https://docs.codemagic.io/yaml-quick-start/building-a-flutter-app/)
