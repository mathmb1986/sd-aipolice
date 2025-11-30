Compatible ESX FrameWork

📦 esx_outlawalert – Enhanced Edition
Détection de délits + Alertes Police + UI Wanted (NUI) + Intégration sd-aipolice

![Ai Police](https://user-images.githubusercontent.com/99494967/228243585-182d1147-4ffd-4738-a123-7eda83e7b06b.png)

📝 Description

Ce script est une version améliorée et modernisée de esx_outlawalert.
Il apporte :

Détection automatique des délits :

🔧 Carjacking

🔫 Usage d’armes

👊 Combat / melee

Système de notifications + blips pour les policiers

Gestion du statut Outlaw (Decor)

Intégration complète avec sd-aipolice

UI moderne NUI Wanted Level (étoiles ⭐⭐⭐ sans HUD GTA)

Animations quand le niveau de recherche change

Ce script fonctionne parfaitement sur les serveurs avec HUD custom (car il ne dépend plus du HUD GTAV).

✨ Fonctionnalités
🔍 Détection de délits

Carjacking

Coup de feu

Combat physique

Temps d’attente configurable pour éviter les faux positifs

👮 Alertes Police

Notifications côté police

Blips temporaires configurables :

durée

rayon

couleur

⭐ NUI Wanted UI (UI personnalisée)

Affiche uniquement les étoiles de recherche

Aucun rectangle noir

Aucun texte inutile

Animations "blink" lors du changement de niveau

Compatible HUD custom

🤖 Compatible sd-aipolice

Ajoute des étoiles automatiquement via :

exports['sd-aipolice']:ApplyWantedLevel(niveau)


Gestion automatique du wanted :

IA police (si aucun policier connecté)

Police joueurs (si agents en service)

Wanted Level centralisé dans sd-aipolice

📁 Installation
1. Déposer la ressource

Placez le dossier :

resources/[esx]/esx_outlawalert/

2. Vérifier fxmanifest.lua

Doit inclure :

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

client_scripts {
    'config.lua',
    'client/main.lua',
}

server_scripts {
    'server/main.lua',
}


(Ajoutez mysql-async ou oxmysql selon vos besoins.)

⚙️ Configuration (config.lua)
Config.CarJackingAlert = true
Config.GunshotAlert	= true
Config.MeleeAlert	= true

Config.BlipGunTime = 5
Config.BlipGunRadius = 50.0

Config.BlipMeleeTime = 7
Config.BlipMeleeRadius = 50.0

Config.BlipJackingTime = 10
Config.BlipJackingRadius = 50.0

Config.WhitelistedCops = {
    'police', -- ajoutez vos jobs police
}

-- Liaison avec sd-aipolice
Config.UseSdAIPolice = true
Config.SdAIPoliceResourceName = 'sd-aipolice'

Config.WantedLevels = {
    CarJack = 2,
    Gunshot = 2,
    Melee   = 1,
}

⭐ NUI Wanted Level

Le script inclut une UI modernisée affichant uniquement les étoiles :

★ ★ ★ ☆ ☆


Ajuster la position dans html/style.css :

.wanted-root {
    top: 2vh;
    right: 6vh; /* déplacer vers la gauche ou droite */
}

🔧 Utilisation sd-aipolice
Ajouter des étoiles :
exports['sd-aipolice']:ApplyWantedLevel(3)

Event fallback :
TriggerEvent('phade-aipolice:client:ApplyWantedLevel', 3)

sd-aipolice modifie le wanted :

SetPlayerWantedLevel

SetPlayerWantedLevelNow

Et ton UI NUI se met automatiquement à jour.

📌 Ce que ce script ne fait plus

N'utilise plus les GamerTags GTA

N'affiche plus les étoiles via le HUD GTAV

Ne dépend plus d’un framework QBCore

Aucune modification de qb-smallresources ou du HUD GTA

Tout est indépendant, propre, modulaire et compatible ESX.

📚 Exemple d’intégration dans un script tiers
-- Lors d’un braquage
ApplyCrimeWanted(Config.WantedLevels.CarJack)

-- Lors d’un tir
ApplyCrimeWanted(Config.WantedLevels.Gunshot)

🧑‍💻 Crédits

Script original : phade#9756

Modifications & UI NUI : Math / ValStudios

Port ESX moderne + intégration sd-aipolice : ValStudios Edition

📜 Licence

MIT – libre utilisation

❓ Support / Issues

Créez un Issue sur GitHub pour :

Bugs

Suggestions

Améliorations UI

Adaptation QBCore/Standalone
