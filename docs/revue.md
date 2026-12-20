# Weather Insights · Revue locale de la refonte

## Décision

Les quatre problèmes signalés lors de la revue locale ont été corrigés. La prochaine étape est une validation sur appareils physiques avec des données réelles.

## Diagnostic et choix

L’ancien accueil démarrait avec le chargement actif sans requête initiale. Il réunissait dans 1 081 lignes des responsabilités liées au réseau, à la navigation, aux animations et aux réglages. Le calcul de la pression moyenne divisait deux fois la somme par le nombre de relevés. Les tests dépendaient d’un fichier de configuration absent.

Deux approches étaient possibles. Une reprise visuelle seule aurait conservé les problèmes de concurrence entre requêtes. La refonte retenue garde Flutter, les modèles et Hive, avec un contrôleur dédié aux recherches et des widgets séparés pour l’accueil, les prévisions et les réglages. L’accueil compte désormais 286 lignes. Les graphiques passent de 1 057 à 401 lignes.

Le tableau de bord distingue la moyenne quotidienne des prévisions par créneau. Les heures sont en UTC. Les comparaisons jour et nuit utilisent des plages fixes en UTC, ce qui limite leur pertinence pour les villes distantes. Une prochaine évolution devrait intégrer le fuseau de la ville et les horaires solaires.

## Suivi des quatre constats Bugbot

| Point | Correction | Vérification |
|---|---|---|
| Conservation des coordonnées GPS | Les recherches par coordonnées ne passent plus par Hive. Au démarrage, le cache supprime les clés GPS historiques et les données périmées. | Deux localisations successives, nettoyage répété et réouverture de la base avec préservation des villes valides. |
| Autorisations de notification | Les notifications sont désactivées par défaut. Le réglage tient compte de la réponse du système et de la préférence locale. Au retour dans l’application, une vérification silencieuse actualise le réglage. | Tests des canaux natifs simulés sur iOS et Android avec refus, accord, révocation et rétablissement. |
| Actualisations concurrentes | Seule la dernière requête réseau pour une même ville peut écrire dans Hive. Une simple lecture du cache ne bloque pas cette écriture. | Deux services reçoivent les réponses dans l’ordre inverse. Le test relit la valeur sur disque. Un second test simule une lecture pendant l’actualisation. |
| Version minimale de Dart | Le manifeste, le verrouillage et le README indiquent Dart 3.11.0 au minimum. | Installation avec verrouillage strict sur Dart 3.13.3. La version minimale n’a pas été exécutée séparément. |

## Vérifications avant publication

La suite couvre les services, les réglages et les écrans Flutter. Les captures ont été générées en mode démo avec le moteur de test Flutter. Les appels HTTP et les réponses système des tests sont simulés.

- Valider les prévisions avec OpenWeather en direct, ainsi que la carte, les widgets et la géolocalisation sur appareil.
- Sur iOS et Android, vérifier le premier lancement sans demande, puis activer les notifications, refuser et rétablir l’autorisation dans les réglages système.
- Confirmer l’identifiant provisoire app.weatherinsights.mobile et fournir la signature de distribution. La signature Android de débogage est réservée aux essais.
- Compiler iOS sur macOS et tester la distribution sur appareil avant publication.
