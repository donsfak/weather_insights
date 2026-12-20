# Weather Insights

[Accueil](docs/accueil.png) · [Mobile](docs/mobile.png) · [Web](docs/web.png)

## Tester dans Android Studio

1. Ouvrir le dossier **weather_insights-main** avec **File → Open**. Le fichier pubspec.yaml doit être à la racine du projet ouvert.
2. Sélectionner **Weather Insights** dans la liste des configurations. Si Android Studio demande le chemin de Flutter sur ce PC, indiquer `$HOME/development/flutter`.
3. Dans **Tools → Device Manager**, démarrer **Weather_Insights_API_35** si nécessaire. Sélectionner cet appareil puis cliquer sur **Run ▶**.
4. Rechercher **Abidjan** avec Internet ou choisir **Explorer la démo** pour les données simulées. Dans les paramètres, changer la langue, les unités ou retrouver une ville enregistrée.

En mode Debug, quand WEATHER_API_URL est absente, les recherches par ville utilisent [Open-Meteo](https://open-meteo.com/) et GeoNames. Les prévisions UTC sont regroupées sur trois heures. Les recherches transmettent le nom de ville au service de géocodage et les coordonnées de la ville au fournisseur. Le mode de test sans clé est réservé aux [usages non commerciaux](https://open-meteo.com/en/terms). Données adaptées sous [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). La qualité de l’air, les prévisions GPS et la couche de température nécessitent le serveur OpenWeather. Le mode démo reste disponible sans réseau.

Commandes équivalentes depuis la racine, avec Flutter 3.47.4 et Dart 3.13.3 utilisés localement. Le projet demande Dart 3.11.0 au minimum dans la série 3.x.

```bash
flutter pub get --enforce-lockfile
flutter emulators --launch Weather_Insights_API_35
flutter devices
flutter run -d emulator-5554
```

Adapter le dernier identifiant à la sortie de flutter devices. Pour l’intégration sur appareil, lancer `flutter test integration_test/mobile_test.dart -d emulator-5554`, puis relancer la configuration normale.

## Serveur OpenWeather

Le client ne reçoit que l’origine publique WEATHER_API_URL. La clé reste côté serveur. Ne jamais passer un fichier contenant des secrets à Flutter. Remplacer toute clé précédemment distribuée dans une version cliente.

Depuis la racine, avec Node.js 22, copier le modèle une seule fois et compléter server/.env localement.

```bash
cp -n server/.env.example server/.env
node --env-file=server/.env server/start.mjs
```

Dans un autre terminal, connecter l’émulateur au serveur de développement.

```bash
flutter run -d emulator-5554 --dart-define=WEATHER_API_URL=http://10.0.2.2:8080
```

Ou tester sur le Web avec l’origine WEB_ORIGIN du modèle.

```bash
flutter run -d chrome --web-port=7357 --dart-define=WEATHER_API_URL=http://127.0.0.1:8080
```

Lancement local avec Docker en remplacement de Node sur l’hôte.

```bash
docker build -t weather-insights-api:local server
docker run --rm --read-only --cap-drop ALL --env-file server/.env -p 127.0.0.1:8080:8080 weather-insights-api:local
```

En déploiement, fournir OPENWEATHER_KEY_FILE via un secret monté ou OPENWEATHER_API_KEY via le gestionnaire de secrets de l’hébergeur. Placer le service derrière HTTPS, désactiver les journaux contenant les paramètres GPS, configurer WEB_ORIGIN pour le site et adapter REQUESTS_PER_MINUTE au quota. Le budget est global par processus et inclut les tuiles. Le serveur ne gère pas l’identité des clients. Avant ouverture publique, prévoir une politique de quota par client et une limite commune en cas de réplication. Le contrôle /healthz vérifie le démarrage du serveur, sans consommer de requête OpenWeather.

## Vérifications

```bash
node --test server/proxy.test.mjs
dart run tool/check_preview.dart
dart analyze --fatal-infos
flutter test
flutter build apk --debug
```

## Distribution différée

L’identifiant provisoire est `app.weatherinsights.mobile`. Vérifier sa disponibilité avant l’enregistrement dans les boutiques. Le mode Release exige une origine HTTPS pour les prévisions réelles. Le build Android de distribution exige une configuration de signature distincte via WEATHER_SIGNING_FILE ou android/key.properties. Le modèle android/key.properties.example ne contient aucun secret.

[TestFlight sur le futur Mac](docs/ios.md) · [Suivi de la revue](docs/revue.md)
