# Projet-multiplateforme

---
## Dépôt git :
https://github.com/VoLtoR1/Projet-multiplateforme
---

La clé pour utilisé API FIRMS doit être mis dans un fichier .env au niveau des assets.
Le fichier doit être écrit de cette façon API_KEY_NASA_FIRMS = "la clé de l'API"

pour l'autorisation de la géolocalisation on'a ajouter ces deux lignes sur androïde dans le fichier AndroidManifest.xml:
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>

### Installation et exécution
Depuis le dossier `apipanneauxsolaire/` :

```bash
flutter pub get
flutter run
```

*(Pour compiler l'APK Android en mode release : `flutter build apk --release`)*

---

## APIs utilisées

| Fonctionnalité | API / Source de données | Rôle |
| --- | --- | --- |
| **Recherche & Carte** | OpenStreetMap (**Nominatim**) + `flutter_map` | Géocodage (ville $\leftrightarrow$ coordonnées GPS) et affichage cartographique. |
| **Fonctionnalité 1 et 4 – Climat & Feux** | **NASA POWER** (`T2M`) & **NASA FIRMS** (VIIRS) | Historique des températures moyennes et détection des feux de forêt (requêtes découpées par tranches de 5 jours max). |
| **Fonctionnalité 2 – Solaire** | **NASA POWER** (`ALLSKY_SFC_SW_DWN`) | Données climatologiques d'irradiance solaire moyenne mensuelle (en $\text{kWh/m}^2/\text{jour}$). |
| **Fonctionnalité 3 – Rentabilité** | **CRE** via `data.gouv.fr` (Tarif Bleu Option Base) | Récupération dynamique du prix TTC du kWh en vigueur (6 kVA Base). |


---

## Architecture (`Provider` & Cache)

* **Gestion d'état (`Provider`)** : un `MultiProvider` dans `main.dart` partage les données entre tous les onglets :
  * `DonneesRecherche` centralise la localisation (`villeActuel`, `lat`, `long`, `rayon`) pour éviter de répéter les appels Nominatim, et synchronise automatiquement la puissance (`puissanceKwc`) et la production annuelle (`productionAnnuelleKwh`) de la **F2 vers la F3**.
  * `DonneesFavoris` gère les villes favorites en local via `shared_preferences`.
* **Cache mémoire** : `SolarService`, `CreService`, `RechauffementService` et `FeuxForetService`  mettent en cache les réponses API en mémoire afin de limiter les appels réseau redondants lors de la navigation.

---

# Fonctionnalité 1
calcule de la pente d'une droite de tendance en °C par décennie :
    -calcule l'année moyenne de toutes les années : ∑ années / nombre d'années
    -calcule de la température moyenne de tous les températures : ∑ températures / nombre de températures
    cacule de la pente : num / den par année:
        - num : la somme des écart entre la température et la température moyenne fois écart entre l'année et l'année moyenne :
            ∑ (température - température moyenne) * (année - année moyenne)
        - den : la somme des écart entre la température et la température moyenne au carré :
            ∑ (température - température moyenne)²
    équation de la doite : température moyenne = pente * année moyenne + b donc b = température moyenne - pente * année moyenne
    pente par décennie : pente * 10

calcule de l'écart entre la moyenne de dix première années et des dix dernière:
    -calcule de la moyenne des dix première années : ∑ dix première années / 10
    -calcule de la moyenne des dix dernière années : ∑ dix dernière années / 10
    écart = moyenne des dix dernière années - moyenne des dix première années

---

## Fonctionnalité 2 : Production Solaire (`solar_calculs.dart`)

### Hypothèses retenues
* **Rendement moyen des panneaux monocristallins** : $\eta = 20\%$ (`0.20`).
* **Performance Ratio (pertes réelles du système)** : $PR = 78\%$ (`0.78`)
* **Conditions standard (STC)** : irradiance de référence de $1\ \text{kW/m}^2$.
* **Nombre de jours par mois** : $31, 28{,}25, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31$ ($28{,}25$ pour février afin de lisser les années bissextiles).

### Calculs
* **Conversion Surface ($\text{m}^2$) $\leftrightarrow$ Puissance crête ($\text{kWc}$)** :
  $$\text{Puissance (kWc)} = \text{Surface (m}^2\text{)} \times 0{,}20 \qquad \Longleftrightarrow \qquad \text{Surface (m}^2\text{)} = \frac{\text{Puissance (kWc)}}{0{,}20}$$
* **Production mensuelle** (pour chaque mois $m$ de 1 à 12) :
  $$E_m = \text{Irradiance}_m \times \text{Jours}_m \times \text{Puissance (kWc)} \times 0{,}78$$
* **Production annuelle totale** (en $\text{kWh/an}$) :
  $$E_{\text{annuelle}} = \sum_{m=1}^{12} E_m$$

---

## Fonctionnalité 3 : Rentabilité & ROI (`rentabilite_calculs.dart`)

### Hypothèses retenues
* **Horizon de projection** : $50\ \text{ans}$.
* **Coût d'installation estimé (devis auto)** : interpolation linéaire sur les tarifs moyens du marché 2026 (ex. $3\ \text{kWc} \rightarrow 7\,500\ \text{€ TTC}$, $6\ \text{kWc} \rightarrow 13\,200\ \text{€ TTC}$), modifiable manuellement par l'utilisateur.
* **Prix d'achat du kWh TTC** ($p_{\text{achat}}$) : récupéré dynamiquement via l'API CRE (Tarif Bleu Option Base 6 kVA).
* **Tarif de rachat du surplus** : $p_{\text{revente}} = 0{,}011\ \text{€/kWh}$ (tarif juin 2026).
* **Taux d'autoconsommation** ($\alpha$) : $60\%$ par défaut (réglable de $10\%$ à $100\%$).
* **Inflation annuelle du prix de l'électricité** ($i$) : $+2\%/\text{an}$ par défaut (réglable de $0\%$ à $8\%$).
* **Dégradation annuelle des panneaux** ($d$) : perte progressive de rendement appliquée chaque année.

### Calculs (pour chaque année $n$ de 1 à 50)
1. **Production de l'année $n$** :
   $$E_n = E_{\text{annuelle}} \times (1 - d)^{n - 1}$$
2. **Prix de l'électricité à l'année $n$** :
   $$p_n = p_{\text{achat}} \times (1 + i)^{n - 1}$$
3. **Gain annuel** (économie sur facture + vente du surplus) :
   $$G_n = (E_n \times \alpha \times p_n) + (E_n \times (1 - \alpha) \times p_{\text{revente}})$$
4. **Gains cumulés** :
   $$C_n = \sum_{k=1}^{n} G_k$$
5. **Temps d'amortissement (ROI)** : dès que $C_n \ge \text{Coût}$, le point exact d'amortissement est calculé par interpolation linéaire sur l'année de bascule :
   $$T_{\text{amort}} = (n - 1) + \frac{\text{Coût} - C_{n-1}}{G_n}$$
   *(Si $C_{25} < \text{Coût}$, l'application affiche `> 50 ans`.)*


---

# Fonctionnalité 4

L'API FIRMS accepte au maximum 5 jours par requête. Pour une période plus longue, on la
découpe en tranches de 5 jours  et on envoie une requête par tranche qu'on a découper. 
Les résultats sont ensuite rassemblés dans une seule liste.
premier jour de la tranche en cours = premier jour de la période
- Nombre de jours restants, jour courant et jour de fin compris :
   reste = (dernier jour de la période − premier jour de la tranche en cours) + 1
- Taille de la tranche :
   n = min(5 ; reste)
- La requête demande n jours à partir du premier jour de la tranche en cours.
- On passe à la tranche suivante :
   nouveau premier jour de la tranche en cours ← premier jour de la tranche en cours + n

On s'arrête dès que le premier jour de la tranche en cours > dernier jour de la période inclus.

---

## Tests unitaires

Les tests se trouvent dans `apipanneauxsolaire/test/` et s'exécutent entièrement hors-ligne :

```bash
cd apipanneauxsolaire
flutter test
```

* **Tests de logique métier (`solar_calculs_test.dart` & `rentabilite_calculs_test.dart`)** :
  * Vérification des conversions $\text{m}^2 \leftrightarrow \text{kWc}$ et des cas limites (valeurs nulles ou négatives).
  * Vérification des calculs de production mensuelle/annuelle, d'estimation de devis, de gains année 1 et de temps d'amortissement (y compris le cas non amorti sur 50 ans).
* **Tests des services API (`services_test.dart`)** :
  * Utilisation de l'injection de dépendance (`http.Client? client`) et de **`MockClient`** (`package:http/testing.dart`) pour simuler les réponses JSON/CSV et les erreurs HTTP (404, 500) sans appel réseau réel.
  * Vérification du fonctionnement du cache mémoire sur `SolarService`, `CreService`, `RechauffementService` et `FeuxForetService` (un seul appel réseau pour deux requêtes identiques), du découpage des requêtes NASA FIRMS sur 7 jours, et de la gestion de la clé API via `dotenv.loadFromString(...)`.
