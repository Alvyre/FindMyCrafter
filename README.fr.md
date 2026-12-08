# FindMyCrafter

![WoW Forever](https://img.shields.io/badge/WoW%20Forever-1.60.1%20(16001)-f8b700?logo=battledotnet&logoColor=white)

[English](README.md) · **Français**

Addon pour **World of Warcraft: Forever**, inspiré du livre des artisans de Dofus. Chaque joueur qui l'installe rejoint un annuaire commun : ses métiers, ses niveaux et ses recettes deviennent visibles pour tous les autres, guilde ou pas.

> **Version draft (0.1.0).** Le code passe les tests hors jeu mais n'a pas encore tourné en jeu. Voir [À vérifier en jeu](#à-vérifier-en-jeu).

## Fonctions

- **Rechercher un artisan** : `/fmc` ouvre la fenêtre. Dans l'onglet « Rechercher », faites Maj+clic sur un objet ou une recette, ou tapez une partie de son nom. Les artisans disponibles qui connaissent la recette répondent en quelques secondes. Chaque ligne montre leur nom, leurs langues, leur métier et un bouton « Chuchoter ».
- **Annuaire** : l'onglet « Annuaire » liste les artisans connus, avec des filtres par métier, niveau minimum, langue, zone, artisans vérifiés et vus récemment.
- **Disponibilité** : un interrupteur général « Disponible en tant qu'artisan » et une case par métier. L'interrupteur coupé, vous disparaissez de l'annuaire des autres et ne répondez plus à aucune demande. Vos choix par métier restent enregistrés.
- **Langues** : cochez les langues que vous parlez. Par défaut, celle de votre client.
- **Recettes** : ouvrez une fois chaque fenêtre de métier pour que l'addon lise vos recettes.
- **Artisans sans l'addon** (une option chacun) : liens de métier collés dans le chat, annonces dans Commerce et Général, métiers de la guilde, profils de l'addon UsedIn. L'annuaire marque ces artisans « non vérifiés » et ne les retransmet jamais.
- **Bouton de minicarte** : clic gauche ouvre la fenêtre, clic droit les paramètres.

## Commandes

| Commande | Effet |
|---|---|
| `/fmc` (ou `/findmycrafter`, `/artisans`) | Ouvre ou ferme la fenêtre |
| `/fmc options` | Paramètres |
| `/fmc probe` | Diagnostic : API présentes, canal, mode d'envoi, joueurs sur le canal, recettes lues |
| `/fmc echo` | Reteste si le canal caché livre les messages |
| `/fmc announce` | Envoie votre annonce tout de suite |
| `/fmc purge` | Vide l'annuaire local |
| `/fmc debug` | Messages de débogage |

## Fonctionnement

L'addon rejoint un canal caché, `FMCrafterHall`. S'il est plein ou refusé, il essaie `FMCrafterHall2` à `5`, puis `FMCrafterHallB` à `E`. Le canal ne s'affiche dans aucune fenêtre de chat.

Depuis novembre 2026, Forever accepte les messages d'addon envoyés sur un canal personnalisé mais ne les livre plus. FindMyCrafter s'adapte :

1. Au démarrage, il envoie un message test sur le canal et attend son propre écho 15 secondes.
2. Si l'écho revient, tout passe par le canal (un message pour tout le monde).
3. Sinon, le canal sert seulement à savoir qui a l'addon. Les annonces et les demandes partent en chuchotement vers ces joueurs (40 au plus par envoi, les artisans utiles d'abord), plus une copie à la guilde.

Les réponses arrivent toujours en chuchotement. Rien ne part en instance. Toutes les 10 minutes, chaque artisan disponible renvoie ses métiers. L'annuaire garde un artisan 10 jours après sa dernière annonce (réglable de 1 à 60).

## À vérifier en jeu

- `/fmc probe` puis `/fmc echo` : mode d'envoi et nombre de joueurs sur le canal.
- Un chiffre dans le nom du canal est-il accepté ?
- Les messages d'addon arrivent-ils en GUILD et en WHISPER ?
- Le format des liens de métier (`|Htrade:`) et `GetGuildTradeSkillInfo` sur Forever.

## Développement

```
pip install lupa
python3 tests/check_syntax.py
python3 tests/run.py tests/tests.lua
```

`tests/mock.lua` simule le client (cadres, événements, minuteurs, canaux, messages d'addon). `CHANNEL_DELIVERS = true` simule un canal qui livre les messages.

## Licence

GPL v3, voir [LICENSE](LICENSE).
