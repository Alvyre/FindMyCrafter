# FindMyCrafter

![WoW Forever](https://img.shields.io/badge/WoW%20Forever-1.60.1%20(16001)-f8b700?logo=battledotnet&logoColor=white)

[English](README.md) · **Français**

Addon pour **World of Warcraft: Forever**, inspiré du livre des artisans de Dofus. Chaque joueur qui l'installe rejoint un annuaire commun : ses métiers, ses niveaux et ses recettes deviennent visibles pour tous les autres, guilde ou pas.

## Fonctions

- **Rechercher un artisan** : `/fmc` ouvre la fenêtre. Dans l'onglet « Rechercher », faites Maj+clic sur un objet ou une recette, ou tapez une partie de son nom : des suggestions apparaissent pendant la frappe. Les artisans disponibles qui connaissent la recette répondent en quelques secondes. Chaque ligne montre leur nom, leurs langues, leur métier, le temps de recharge de la recette et un bouton « Chuchoter » qui prépare le message avec le lien, sans l'envoyer. L'infobulle d'une ligne liste les composants, avec ce que vous avez en sacs et en banque. « Recette rare » signale un objet que seuls un ou deux artisans savent faire.
- **Surveiller** : sur une recherche d'objet, le bouton « Surveiller » vous alerte quand un artisan de cet objet se montre.
- **Annuaire** : l'onglet « Annuaire » liste les artisans connus, avec des listes à choix multiple pour les métiers et les langues, et des filtres par niveau minimum, zone, artisans vérifiés, vus récemment et favoris. Seuls les artisans de votre faction apparaissent.
- **Clic droit sur un artisan** : favori (en tête de liste), bloquer (caché partout, ses demandes ignorées), signaler un voleur, retirer un artisan repéré par un lien ou une annonce (il revient s'il reposte).
- **Temps de recharge** : les artisans qui ont l'addon partagent l'état de leurs recettes à recharge (transmutations, étoffe lunaire...). Un badge « CD » vert dans l'annuaire signale une recette prête ; l'infobulle détaille chaque recette. Inconnus pour les artisans repérés sans l'addon.
- **Langue devinée** : un artisan repéré sans l'addon reçoit une langue d'après le texte de son lien de métier ou les mots de son message.
- **Infobulles** : l'infobulle d'un objet indique quels artisans connus et quels personnages de votre compte savent le fabriquer.
- **Onglet Artisan** : le troisième onglet de la fenêtre regroupe tout ce qui vous concerne en tant qu'artisan (interrupteur de disponibilité, métiers partagés, langues, note). Le bouton Options en haut à droite ouvre les autres réglages.
- **Disponibilité** : un interrupteur général et une case par métier appris, tous partagés par défaut (les métiers de récolte ne sont jamais listés). Une option à part choisit les métiers affichés dans la fenêtre de l'annuaire : Pêche et Secourisme n'y sont pas au départ. « Partager mes métiers avec » choisit tout le monde (par défaut), votre guilde ou personne. Absent, en combat ou en instance, l'addon suspend annonces et réponses.
- **Autres personnages** (désactivé par défaut) : l'addon répond aussi avec les recettes de vos autres personnages du même royaume et de la même faction, avec leur nom.
- **Note d'artisan** : `/fmc note vos compos, pourboire libre` joint 40 caractères à vos annonces.
- **Alerte Commerce** : quand quelqu'un demande dans Commerce ou Général un objet que vous savez faire, une alerte propose de lui chuchoter.
- **Langues** : cochez les langues que vous parlez. Par défaut, celle de votre client.
- **Recettes** : ouvrez une fois chaque fenêtre de métier pour que l'addon lise vos recettes, leurs composants et leurs temps de recharge.
- **Artisans sans FindMyCrafter** (une option chacun) : liens de métier collés dans le chat, annonces dans Commerce et Général, métiers de la guilde, profils de l'addon UsedIn, utilisateurs de l'addon Artisan Network. L'annuaire marque les trois premières sources « non vérifiées » et ne retransmet jamais ces artisans, sauf par le relais Commerce.
- **Relais Commerce** (option, activée par défaut) : en capitale, vous transmettez aux autres joueurs de l'addon les annonces d'artisans vues dans Commerce et Général ; loin d'une capitale, vous recevez les leurs. 8 artisans max par lot toutes les 1 à 2 minutes, chaque artisan une fois par 30 minutes quel que soit le relais, et un artisan relayé n'est jamais relayé à nouveau. Ils restent « non vérifiés ».
- **Liens de métier** : quand un artisan a collé un lien de métier dans le chat, ou utilise FindMyCrafter et a ouvert une fois sa fenêtre de métier, son métier s'affiche en or dans les listes. Cliquez dessus pour ouvrir ses recettes, comme dans le chat.
- **Bienvenue et Quoi de neuf** : au premier lancement, une page présente l'addon ; après une mise à jour, une fenêtre liste les changements.
- **Onglet de la fenêtre de métier** : un onglet FindMyCrafter sur le bord droit de la fenêtre de métier, sous les onglets des autres addons, ouvre la fenêtre à côté (option dans Affichage).
- **Bouton de minicarte** : clic gauche ouvre la fenêtre, clic droit les paramètres. Titan Panel, ElvUI et les autres barres LibDataBroker affichent le même bouton si une autre addon charge LibDataBroker.

## Signaler un voleur

Après un échange qui a mal tourné (composants gardés, objet non livré, paiement non versé), faites clic droit sur le joueur ou tapez `/fmc report Nom 1|2|3`. Les règles limitent les abus :

- vous ne pouvez signaler qu'un joueur avec qui vous avez ouvert une fenêtre d'échange ces 7 derniers jours, une seule fois, et 10 signalements actifs au plus ;
- un signalement compte seulement s'il vient de son auteur, jamais d'un relais ;
- un auteur vu depuis moins de 3 jours ou bloqué ne compte pas, un favori compte double ;
- à partir de 3 signalements pondérés (réglable), le joueur porte une marque rouge dans l'annuaire, disparaît des résultats et ses demandes restent sans réponse ; « Faire confiance malgré tout » lève ce blocage pour vous ;
- un signalement expire 30 jours après l'échange ;
- le joueur signalé voit le nombre et les motifs, jamais les auteurs, et peut répondre avec `/fmc dispute 1` (je conteste) ou `2` (litige réglé).

## Commandes

| Commande | Effet |
|---|---|
| `/fmc` (ou `/findmycrafter`, `/artisans`) | Ouvre ou ferme la fenêtre |
| `/fmc options` | Paramètres |
| `/fmc welcome`, `/fmc news` | Ouvre la page Bienvenue ou Quoi de neuf |
| `/fmc test` | Ajoute ou retire des artisans de démonstration |
| `/fmc note texte` | Note d'artisan jointe aux annonces |
| `/fmc watch [lien]`, `/fmc unwatch [lien]` | Surveille un objet ; sans lien, liste les objets surveillés |
| `/fmc fav Nom`, `/fmc block Nom`, `/fmc trust Nom` | Ajoute ou retire un favori, un blocage, une confiance ; sans nom, liste |
| `/fmc report Nom 1\|2\|3`, `/fmc unreport Nom` | Signale un voleur, retire un signalement |
| `/fmc reports`, `/fmc dispute 1\|2` | Vos signalements et ceux qui vous visent ; répondre à ces derniers |
| `/fmc probe` | Diagnostic : API présentes, canal, mode d'envoi, joueurs sur le canal, recettes lues |
| `/fmc links Nom` | Liens de métier d'un artisan, cliquables, avec leurs données brutes |
| `/fmc usedin` | Profils UsedIn, avec les métiers qui ont un lien cliquable |
| `/fmc echo` | Reteste si le canal caché livre les messages |
| `/fmc announce` | Envoie votre annonce tout de suite |
| `/fmc purge` | Vide l'annuaire local |
| `/fmc debug` | Messages de débogage |

## Fonctionnement

L'addon rejoint un canal caché, `FMCrafterHall`. S'il est plein ou refusé, il essaie `FMCrafterHall2` à `5`, puis `FMCrafterHallB` à `E`. Le canal ne s'affiche dans aucune fenêtre de chat.

Depuis novembre 2026, Forever accepte les messages d'addon envoyés sur un canal personnalisé mais ne les livre plus. FindMyCrafter s'adapte :

1. Au démarrage, il envoie un message test sur le canal et attend son propre écho 15 secondes.
2. Si l'écho revient, tout passe par le canal (un message pour tout le monde).
3. Sinon, le canal sert seulement à savoir qui a l'addon. Les annonces et les demandes partent en chuchotement vers ces joueurs et vers les utilisateurs entendus dans l'heure (40 au plus par envoi, les artisans utiles d'abord), avec une copie à la guilde, au groupe et aux amis Battle.net. Chaque utilisateur transmet aux nouveaux venus les noms des autres utilisateurs qu'il connaît.

Les réponses arrivent toujours en chuchotement. Rien ne part en instance ni pendant le verrouillage de la messagerie (boss, JcJ). Les messages de l'autre faction sont ignorés. Toutes les 10 minutes, chaque artisan disponible renvoie ses métiers. L'annuaire garde un artisan 10 jours après sa dernière annonce (réglable de 1 à 60).

## Limites connues

- `/fmc probe` puis `/fmc echo` affichent le mode d'envoi et le nombre de joueurs sur le canal caché.
- Les métiers de la guilde dépendent de `GetGuildTradeSkillInfo`, non confirmé sur Forever.
- Les artisans UsedIn ne sont cliquables que si l'artisan utilise UsedIn 0.3.9 ou plus récent et a ouvert chaque fenêtre de métier une fois depuis la mise à jour.
- Les liens de métier des personnages venus d'un autre serveur (un autre numéro dans leur identifiant de personnage, visible avec `/fmc links Nom`) ne s'ouvrent pas : le jeu les refuse, même en groupe avec l'artisan. FindMyCrafter affiche ces métiers sans le lien et explique pourquoi dans l'infobulle.

## Développement

```
pip install lupa
python3 tests/check_syntax.py
python3 tests/run.py tests/tests.lua
```

`tests/mock.lua` simule le client (cadres, événements, minuteurs, canaux, messages d'addon). `CHANNEL_DELIVERS = true` simule un canal qui livre les messages.

## Licence

GPL v3, voir [LICENSE](LICENSE).
