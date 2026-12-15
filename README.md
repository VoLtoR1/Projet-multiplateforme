# Projet-multiplateforme

La clé pour utilisé API FIRMS doit être mis dans un fichier .env au niveau des assets.
Le fichier doit être écrit de cette façon API_KEY_NASA_FIRMS = "la clé de l'APY"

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