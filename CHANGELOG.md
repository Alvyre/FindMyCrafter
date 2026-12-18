**v0.3.13**
- Fixed: a right-click menu (or a dropdown list) stayed open until you picked an entry. A click anywhere outside it now closes it, and so does Escape.

**FR**
- Corrigé : un menu clic droit (ou une liste déroulante) restait ouvert tant qu'on ne choisissait pas une entrée. Un clic n'importe où en dehors le ferme maintenant, tout comme Échap.

**v0.3.12**
- Fixed: the Trade alert only reacted to item links. A buyer ad with a recipe link (for example a transmute or an enchant) now alerts you too when one of your characters knows that recipe.

**FR**
- Corrigé : l'alerte Commerce ne réagissait qu'aux liens d'objet. Une demande avec un lien de recette (par exemple une transmutation ou un enchantement) t'alerte maintenant aussi quand un de tes personnages connaît la recette.

**v0.3.11**
- Changed: the game opens a profession link only when the crafter is online and on your layer. When a click opens nothing, FindMyCrafter says so and tries again every 20 s for 5 min; the recipes open as soon as you share the crafter's layer. Grouping with the crafter, then changing zone, puts you on their layer.

**FR**
- Modifié : le jeu n'ouvre un lien de métier que si l'artisan est connecté et sur ton layer. Quand un clic n'ouvre rien, FindMyCrafter le dit et réessaie toutes les 20 s pendant 5 min ; les recettes s'ouvrent dès que tu partages le layer de l'artisan. Te grouper avec lui, puis changer de zone, te met sur son layer.

**v0.3.10**
- /fmc links also prints your server id and, for each link, the player the game finds behind its GUID.

**FR**
- /fmc links affiche aussi ton identifiant de serveur et, pour chaque lien, le joueur que le jeu trouve derrière son GUID.

**v0.3.9**
- New: /fmc links Name (spaces allowed) prints the crafter's profession links in the chat, clickable, with their raw data. It helps find why a link does not open.

**FR**
- Nouveau : /fmc links Nom (espaces acceptés) affiche dans le chat les liens de métier de l'artisan, cliquables, avec leurs données brutes. Elle aide à trouver pourquoi un lien ne s'ouvre pas.

**v0.3.8**
- Fixed: UsedIn crafters showed "seen 2 min ago" right after login. The Seen column now gives the time UsedIn saved their profile.
- New: the game opens a profession link only while its crafter is online. When a click opens no recipe window, a chat line says so.

**FR**
- Corrigé : les artisans UsedIn affichaient « vu il y a 2 min » juste après la connexion. La colonne Vu donne maintenant l'heure où UsedIn a enregistré leur profil.
- Nouveau : le jeu n'ouvre un lien de métier que si l'artisan est connecté. Quand un clic n'ouvre aucune fenêtre de recettes, une ligne dans le chat le dit.

**v0.3.7**
- New: when FindMyCrafter reads a profession link in chat (any channel but whispers), it sends it within a few seconds to the other addon users. They add the crafter with the clickable link, or add the link to the crafter they already know. Each link goes out once per 30 minutes for all users together, and a shared link is never shared again. Same option as the Trade relay.
- Fixed: in the Search tab, UsedIn crafters lost their clickable profession links. When UsedIn gives a recipe without its profession, the row now lists all the crafter's professions.

**FR**
- Nouveau : quand FindMyCrafter lit un lien de métier dans le chat (tous les canaux sauf les chuchotements), il l'envoie en quelques secondes aux autres utilisateurs de l'addon. Ils ajoutent l'artisan avec le lien cliquable, ou ajoutent le lien à l'artisan qu'ils connaissent déjà. Chaque lien part une fois par 30 minutes pour tous les utilisateurs, et un lien reçu n'est jamais renvoyé. Même option que le relais du Commerce.
- Corrigé : dans l'onglet Recherche, les artisans UsedIn perdaient leurs liens de métier cliquables. Quand UsedIn donne une recette sans son métier, la ligne affiche tous les métiers de l'artisan.

**v0.3.6**
- New: /fmc usedin lists the UsedIn profiles (saved or received this session), with the professions that have a clickable link and the profile's age. It also shows your own UsedIn version.

**FR**
- Nouveau : /fmc usedin liste les profils UsedIn (enregistrés ou reçus pendant la session), avec les métiers qui ont un lien cliquable et l'âge du profil. La commande affiche aussi ta version d'UsedIn.

**v0.3.5**
- Changed: the tab on the profession window shows as soon as the window opens, instead of one or two seconds later.
- Changed: the tab goes in the space above SkillUp Forever's "?" tab, right after the profession tabs.

**FR**
- Modifié : l'onglet sur la fenêtre de métier s'affiche dès l'ouverture de la fenêtre, et non une ou deux secondes après.
- Modifié : l'onglet se place dans l'espace au-dessus de l'onglet « ? » de SkillUp Forever, juste après les onglets de métier.

**v0.3.4**
- Changed: the tab on the profession window copies the size, frame and spacing of the other addons' tabs above it (SkillUp Forever...), instead of a smaller tab with a wide gap.

**FR**
- Modifié : l'onglet sur la fenêtre de métier reprend la taille, le cadre et l'espacement des onglets des autres addons au-dessus (SkillUp Forever...), au lieu d'un onglet plus petit avec un grand écart.

**v0.3.3**
- Fixed: the tab on the profession window did not show. Looking for other addons' tabs touched protected Blizzard frames ("forbidden object" error); those frames are now skipped, and the tab shows even if that search fails.

**FR**
- Corrigé : l'onglet sur la fenêtre de métier ne s'affichait pas. La recherche des onglets des autres addons touchait des cadres protégés de Blizzard (erreur « forbidden object ») ; ces cadres sont ignorés, et l'onglet s'affiche même si cette recherche échoue.

**v0.3.2**
- Fixed: at login, the What's new window opened on top of UsedIn's, at the same place, and their texts showed through each other. It now waits until UsedIn's window is closed, and its background is opaque.

**FR**
- Corrigé : à la connexion, la fenêtre Quoi de neuf s'ouvrait par-dessus celle d'UsedIn, au même endroit, et leurs textes se mélangeaient. Elle attend maintenant que la fenêtre d'UsedIn soit fermée, et son fond est opaque.

**v0.3.1**
- New: FindMyCrafter tab on the right edge of the profession window, placed below the tabs of other addons such as SkillUp Forever. A click opens FindMyCrafter next to the profession window, a second click closes it. Option "Tab on the profession window" in Display, on by default.

**FR**
- Nouveau : onglet FindMyCrafter sur le bord droit de la fenêtre de métier, placé sous les onglets des autres addons comme SkillUp Forever. Un clic ouvre FindMyCrafter à côté de la fenêtre de métier, un second clic le ferme. Option « Onglet sur la fenêtre de métier » dans Affichage, activée par défaut.

**v0.3.0**
First public version, tested in game on WoW Forever.
- New: Crafter tab in the main window. A big "Available" switch with a summary of what others see, your crafter settings, the professions you share (only the ones you learned, all shared by default) and your languages. An Options button opens the other settings.
- New: options page in framed boxes. Sources, professions listed in the directory (Fishing and First Aid off by default), alerts, display, reports.
- New: click a crafter's profession to open their recipes, as in the chat. Works for profession links pasted in chat, for every FindMyCrafter user who opened their profession window once, and for UsedIn profiles that carry the link (UsedIn "L" message).
- New: recipe cooldowns of FindMyCrafter users in the directory. Green CD badge when one is ready, the wait otherwise, and each recipe in the tooltip. Unknown for crafters seen without the addon.
- New: Trade relay (option). In a city, you pass the crafter ads seen in Trade and General on to other addon users far from a city. Rate limited, never relayed twice, kept unverified.
- New: language guessed for crafters seen without the addon, from their profession link, then from the words of their message.
- New: right-click "Remove from the list" for crafters seen through a link or an ad. They come back if they post again.
- New: demo crafters answer searches in demo mode (/fmc test).
- Changed: multiple choice filters for professions and languages in the directory. Herbalism, Mining and Skinning are gone from every list.
- Changed: announces every 10 minutes, no longer a setting.
- Fixed: What's new button text overflow.

**FR**
Première version publique, testée en jeu sur WoW Forever.
- Nouveau : onglet Artisan dans la fenêtre principale. Un grand interrupteur « Disponible » avec un résumé de ce que voient les autres, tes réglages d'artisan, les métiers que tu partages (seulement ceux appris, tous partagés par défaut) et tes langues. Un bouton Options ouvre les autres réglages.
- Nouveau : page d'options en cadres. Sources, métiers affichés dans l'annuaire (Pêche et Secourisme désactivés par défaut), alertes, affichage, signalements.
- Nouveau : clic sur le métier d'un artisan pour ouvrir ses recettes, comme dans le chat. Marche pour les liens de métier collés dans le chat, pour tous les utilisateurs de FindMyCrafter qui ont ouvert une fois leur fenêtre de métier, et pour les profils UsedIn qui transmettent le lien (message « L » d'UsedIn).
- Nouveau : temps de recharge des recettes des utilisateurs de FindMyCrafter dans l'annuaire. Badge CD vert quand une recette est prête, l'attente sinon, et chaque recette dans l'infobulle. Inconnus pour les artisans repérés sans l'addon.
- Nouveau : relais Commerce (option). En capitale, tu transmets aux joueurs de l'addon loin d'une capitale les annonces d'artisans vues dans Commerce et Général. Débit limité, jamais relayé deux fois, reste non vérifié.
- Nouveau : langue devinée pour les artisans repérés sans l'addon, d'après leur lien de métier puis les mots de leur message.
- Nouveau : clic droit « Retirer de la liste » pour les artisans repérés par un lien ou une annonce. Ils reviennent s'ils repostent.
- Nouveau : en mode démo (/fmc test), les artisans de démo répondent aux recherches.
- Changé : filtres à choix multiple pour les métiers et les langues dans l'annuaire. Herboristerie, Minage et Dépeçage disparaissent de toutes les listes.
- Changé : annonce toutes les 10 minutes, ce n'est plus un réglage.
- Corrigé : texte qui débordait du bouton dans Quoi de neuf.

**v0.2.0** (not published)
- New: thief reports shared between players, with a trade required first, weighted authors, a configurable threshold, expiry after 30 days and an answer for the reported player.
- New: favorites and blocked players (right-click a crafter), watch list, Trade alert, crafter tooltip lines, prefilled whisper, rare recipe flag, search suggestions, reagents and cooldowns in answers, crafter note, demo mode (/fmc test), LibDataBroker launcher.
- New: options "Share my professions with" (everyone by default), "Answer for my other characters" (off by default), automatic busy state.
- New: Artisan Network users join the directory (read only).
- New: Welcome page on first launch, What's new after an update (/fmc welcome, /fmc news).
- Network: faction in every message, other faction ignored; pause during messaging lockdown; copies to group and Battle.net friends; users pass known peers to newcomers.

**FR**
- Nouveau : signalement des voleurs partagé entre joueurs, avec échange préalable obligatoire, auteurs pondérés, seuil réglable, expiration à 30 jours et réponse du joueur signalé.
- Nouveau : favoris et joueurs bloqués (clic droit sur un artisan), liste de surveillance, alerte Commerce, artisans dans les infobulles, chuchotement pré-rempli, recette rare, suggestions de recherche, composants et temps de recharge dans les réponses, note d'artisan, mode démo (/fmc test), bouton LibDataBroker.
- Nouveau : options « Partager mes métiers avec » (tout le monde par défaut), « Répondre pour mes autres personnages » (désactivée par défaut), état occupé automatique.
- Nouveau : les utilisateurs d'Artisan Network rejoignent l'annuaire (lecture seule).
- Nouveau : page Bienvenue au premier lancement, Quoi de neuf après une mise à jour (/fmc welcome, /fmc news).
- Réseau : faction dans chaque message, l'autre faction est ignorée ; pause pendant le verrouillage de la messagerie ; copies au groupe et aux amis Battle.net ; chaque utilisateur transmet les pairs qu'il connaît aux nouveaux venus.

**v0.1.0** (not published)
- First version: shared crafter directory, search by item or recipe link or by name, replies by whisper with the crafter's languages.
- Availability switch plus one box per profession, spoken languages, zone sharing.
- Crafters seen without the addon: profession links, Trade and General ads, guild professions, UsedIn profiles. Each source has its own option.
- Hidden channel FMCrafterHall with fallbacks. Whisper and guild delivery when the channel does not deliver addon messages.

**FR**
- Première version : annuaire partagé des artisans, recherche par lien d'objet ou de recette ou par nom, réponses en chuchotement avec les langues de l'artisan.
- Interrupteur de disponibilité et une case par métier, langues parlées, partage de la zone.
- Artisans repérés sans l'addon : liens de métier, annonces Commerce et Général, métiers de la guilde, profils UsedIn. Chaque source a son option.
- Canal caché FMCrafterHall avec replis. Envoi par chuchotement et guilde quand le canal ne livre pas les messages d'addon.
