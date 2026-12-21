# Weather Insights

Weather Insights est une application Flutter en français par défaut. Elle affiche les conditions actuelles, les prévisions et les probabilités de pluie à l’heure de la ville recherchée. Les graphiques proposent aussi une lecture chiffrée.

## Aperçu sur Pixel 6

Ces captures montrent Abidjan sur Android 15 avec les données météo et de qualité de l’air d’[OpenWeather](https://openweathermap.org/) via Railway. L’indice UV correspond au maximum prévu pour la journée par [Open-Meteo](https://open-meteo.com/). Sélectionner une image pour l’agrandir.

| Météo locale | Comment s’habiller, air et UV | Prévisions |
|:---:|:---:|:---:|
| <a href="docs/mobile.png"><img src="docs/mobile.png" alt="Abidjan de nuit, ciel couvert, ressenti de 26 °C et humidité de 100 %" width="250"></a> | <a href="docs/air.png"><img src="docs/air.png" alt="Vêtements légers et respirants pour une nuit chaude et humide, qualité de l’air et indice UV maximal du jour" width="250"></a> | <a href="docs/previsions.png"><img src="docs/previsions.png" alt="Prévisions par tranches de trois heures et températures par jour" width="250"></a> |

| Tendances | Analyses avancées | Profil météo |
|:---:|:---:|:---:|
| <a href="docs/graphiques.png"><img src="docs/graphiques.png" alt="Températures minimales et maximales et probabilité de pluie sur 24 heures" width="250"></a> | <a href="docs/analyses.png"><img src="docs/analyses.png" alt="Courbes de température et d’humidité avec filtres et valeurs détaillées" width="250"></a> | <a href="docs/profil.png"><img src="docs/profil.png" alt="Diagramme radar et moyennes des indicateurs sur les créneaux du jour" width="250"></a> |

| Carte thermique | Accueil | Paramètres |
|:---:|:---:|:---:|
| <a href="docs/thermique.png"><img src="docs/thermique.png" alt="Températures minimales, moyennes et maximales par jour" width="250"></a> | <a href="docs/accueil.png"><img src="docs/accueil.png" alt="Recherche par ville et accès aux lieux enregistrés" width="250"></a> | <a href="docs/parametres.png"><img src="docs/parametres.png" alt="Unités, langue, notifications et lieux enregistrés" width="250"></a> |

À Abidjan, avec un ressenti de 26 °C et 100 % d’humidité sous un ciel couvert, la carte **Comment s’habiller** propose des vêtements légers et respirants. Les conseils tiennent compte du ressenti, de l’humidité, du vent et des conditions de jour ou de nuit.

## Tester dans Android Studio

1. Ouvrir le dossier **weather_insights-main** avec **File → Open**. Le fichier pubspec.yaml doit être à la racine du projet ouvert.
2. Sélectionner **Weather Insights** dans la liste des configurations. Si Android Studio demande le chemin de Flutter sur ce PC, indiquer `$HOME/development/flutter`.
3. Dans **Tools → Device Manager**, démarrer **Weather_Insights_API_35** si nécessaire. Sélectionner cet appareil puis cliquer sur **Run ▶**.
4. Rechercher **Abidjan** avec Internet ou choisir **Explorer la démo** pour les données simulées. Dans les paramètres, changer la langue, les unités ou retrouver une ville enregistrée.

Pour tester le serveur après son déploiement, sélectionner **Weather Insights - Railway** dans Android Studio. Cette configuration passe uniquement le domaine public au client.

En mode Debug, quand WEATHER_API_URL est absente, les recherches par ville utilisent [Open-Meteo](https://open-meteo.com/) et GeoNames. La carte principale affiche les conditions actuelles et leur horodatage. Les prévisions sont regroupées par tranches de trois heures à l’heure de la ville. Le décalage UTC fourni au chargement reste fixe pour la période affichée. Les extrêmes couvrent les créneaux disponibles, parfois une partie de la journée. Les recherches transmettent le nom de ville au service de géocodage et les coordonnées de la ville au fournisseur. Le mode de test sans clé est réservé aux [usages non commerciaux](https://open-meteo.com/en/terms). Données adaptées sous [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). La qualité de l’air, les prévisions GPS et la couche de température nécessitent le serveur OpenWeather. Le mode démo reste disponible sans réseau.

Commandes équivalentes depuis la racine, avec Flutter 3.47.4 et Dart 3.13.3 utilisés localement. Le projet demande Dart 3.11.0 au minimum dans la série 3.x.

```bash
flutter pub get --enforce-lockfile
flutter emulators --launch Weather_Insights_API_35
flutter devices
flutter run -d emulator-5554
```

Adapter le dernier identifiant à la sortie de flutter devices. Pour l’intégration sur appareil, lancer `flutter test integration_test/mobile_test.dart -d emulator-5554`, puis relancer la configuration normale.

## Serveur OpenWeather

Déployer le proxy avec la route `GET /v1/current?lat=…&lon=…` pour les conditions actuelles. Chaque actualisation hors cache consomme un appel OpenWeather supplémentaire. Si cette route est indisponible, l’application affiche la moyenne des créneaux prévus et l’heure de téléchargement des prévisions.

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

### Déploiement sur Railway

Le service Node se déploie indépendamment du client Flutter. Dans Railway, relier le service au dépôt GitHub sur `main` et renseigner ces paramètres avant le premier déploiement.

| Paramètre | Valeur |
|---|---|
| Root Directory | `/server` |
| Dockerfile | `Dockerfile` dans le dossier du service |
| Watch Paths | `/server/**` |
| Healthcheck | `/healthz`, délai de 60 secondes |
| Redémarrage | `ON_FAILURE`, 3 tentatives maximum |
| OPENWEATHER_API_KEY | Clé privée à saisir dans les variables du service Railway |
| PORT | Fourni par Railway |
| WEB_ORIGIN | Pour le client Web uniquement, origine HTTPS exacte du site sans barre finale |

Ces réglages sont appliqués directement au service Railway. Conserver une seule réplique tant que la limite de requêtes est en mémoire. Après le déploiement, tester les données réelles depuis la racine du projet. Ce test consomme deux appels OpenWeather.

```bash
export WEATHER_API_URL=https://weather-insights-api-production.up.railway.app
node tool/check_weather_api.mjs
flutter run --dart-define="WEATHER_API_URL=$WEATHER_API_URL"
```

Pour les builds de distribution, utiliser la même origine publique dans la variable `WEATHER_API_URL` du pipeline. Voir la [configuration des monorepos Railway](https://docs.railway.com/deployments/monorepo).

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
