**v0.2.9** (draft)
- Demo mode: item or recipe searches get simulated answers from 7 demo crafters (levels 225 to 300, one alt, reagents, two cooldowns), e.g. for screenshots. Elixir of Greater Agility uses its real recipe and reagents.

**FR**
- Mode démo : les recherches d'objet ou de recette reçoivent des réponses simulées de 7 artisans de démo (niveaux 225 à 300, un reroll, composants, deux temps de recharge), par exemple pour les captures. L'Élixir d'agilité supérieure utilise sa vraie recette et ses vrais composants.

**v0.2.8** (draft)
- Profession links of addon users: read from C_TradeSkillUI.GetTradeSkillListLink when their own window opens, sent after each announce ("L" message: skill, trade data, label), stored on their directory entry so the profession is clickable. UsedIn profiles carry no profession link, so UsedIn crafters stay non-clickable.

**FR**
- Liens de métier des utilisateurs de l'addon : lus via C_TradeSkillUI.GetTradeSkillListLink à l'ouverture de leur propre fenêtre, envoyés après chaque annonce (message « L » : métier, données du lien, libellé), gardés dans l'annuaire pour rendre le métier cliquable. Les profils UsedIn ne contiennent pas de lien de métier : les artisans UsedIn restent non cliquables.

**v0.2.7** (draft)
- Main window: new "Crafter" tab (availability switch with summary, crafter settings, shared professions, languages), built by SettingsPanel from the same boxes; the options page keeps sources, directory, alerts, display and reports.
- Options button in the main window.

**FR**
- Fenêtre principale : nouvel onglet « Artisan » (interrupteur de disponibilité avec résumé, réglages d'artisan, métiers partagés, langues), construit par SettingsPanel avec les mêmes cadres ; la page d'options garde sources, annuaire, alertes, affichage et signalements.
- Bouton Options dans la fenêtre principale.

**v0.2.6** (draft)
- Sharing and display split: "Professions I share" shows only learned professions, all shared by default (one-time migration clears the old Fishing/First Aid hiding); new setting "Professions listed in the directory" (directoryHidden) drives the window filter, Fishing and First Aid left out by default.
- Announce interval is an internal constant (10 min); the setting is removed.
- Options: check box labels left aligned; boxes follow each other so the shared professions box can grow.

**FR**
- Partage et affichage séparés : « Métiers que je partage » ne montre que les métiers appris, tous partagés par défaut (une migration unique annule l'ancien masquage de Pêche et Secourisme) ; nouveau réglage « Métiers affichés dans l'annuaire » (directoryHidden) pour le filtre de la fenêtre, Pêche et Secourisme exclus par défaut.
- L'intervalle d'annonce devient une constante interne (10 min) ; le réglage disparaît.
- Options : libellés des cases alignés à gauche ; les cadres se suivent, celui des métiers partagés peut grandir.

**v0.2.5** (draft)
- Options summary names the professions the current character has learned and shares (it counted checked boxes).

**FR**
- Le résumé des options nomme les métiers appris et partagés par le personnage (il comptait les cases cochées).

**v0.2.4** (draft)
- Options page, layout "C": big availability switch with a live summary (SETTINGS_CHANGED), one framed box per category, Crafter/Professions/Languages greyed out while unavailable, 3-column grids with profession icons, Alerts and Display side by side.

**FR**
- Page d'options, disposition « C » : grand interrupteur de disponibilité avec un résumé à jour (SETTINGS_CHANGED), un cadre par catégorie, Artisan/Métiers/Langues grisés quand on n'est pas disponible, grilles de 3 colonnes avec icônes des métiers, Alertes et Affichage côte à côte.

**v0.2.3** (draft)
- Cooldowns: each announce is followed by a "C" message (recipe:item:minutes, 8 at most) for recipes with a cooldown in shared professions. The directory shows a CD badge (green = one ready, grey = soonest wait) and the tooltip lists each recipe. Unknown for crafters seen without the addon.

**FR**
- Temps de recharge : chaque annonce est suivie d'un message « C » (recette:objet:minutes, 8 max) pour les recettes à recharge des métiers partagés. L'annuaire affiche un badge CD (vert = une prête, gris = attente la plus courte) et l'infobulle détaille chaque recette. Inconnus pour les artisans repérés sans l'addon.

**v0.2.2** (draft, after the second game test)
- Directory: multiple choice filters for professions and languages.
- Right-click menu: "Remove from the list" for crafters seen through a link or an ad (not for addon users). They come back if they post again.
- Language guess for crafters seen without the addon: profession link text first (written in the writer's client language), then common words of the message. The Trade relay carries it.
- What's new: shorter Welcome button, sized to its text.

**FR**
- Annuaire : filtres à choix multiple pour les métiers et les langues.
- Menu clic droit : « Retirer de la liste » pour les artisans repérés par un lien ou une annonce (pas pour les utilisateurs de l'addon). Ils reviennent s'ils repostent.
- Langue devinée pour les artisans repérés sans l'addon : texte du lien de métier d'abord (écrit dans la langue du client de l'auteur), puis mots courants du message. Le relais Commerce la transmet.
- Quoi de neuf : bouton Bienvenue plus court, à la taille de son texte.

**v0.2.1** (draft, after the first game test)
- Directory: drop-down lists for the profession and language filters; gathering professions (Herbalism, Mining, Skinning) removed from lists and never shared.
- Fishing and First Aid start unshared.
- Click the profession of a crafter who pasted a profession link to open their recipes.
- Options page on two columns (canvas page, own window on clients without the Settings API).
- Trade relay (option "tradeRelay", on by default): addon users in a city relay Trade and General crafter ads ("T" message), at most 8 crafters per batch every 60 to 120 s, each crafter once per 30 min across relayers, never relayed twice. Relayed entries stay unverified.

**FR**
- Annuaire : listes déroulantes pour les filtres de métier et de langue ; métiers de récolte (Herboristerie, Minage, Dépeçage) retirés des listes et jamais partagés.
- Pêche et Secourisme ne sont pas partagés au départ.
- Clic sur le métier d'un artisan qui a collé un lien de métier : ouvre ses recettes.
- Page d'options sur deux colonnes (page canvas, fenêtre à part sans l'API Settings).
- Relais Commerce (option « tradeRelay », activée par défaut) : les joueurs de l'addon en capitale relaient les annonces d'artisans de Commerce et Général (message « T »), 8 artisans max par lot toutes les 60 à 120 s, chaque artisan une fois par 30 min tous relais confondus, jamais relayé deux fois. Les entrées relayées restent non vérifiées.

**v0.2.0** (draft, not tested in game yet)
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

**v0.1.0** (draft, not tested in game yet)
- First version: shared crafter directory, search by item or recipe link or by name, replies by whisper with the crafter's languages.
- Availability switch plus one box per profession, spoken languages, zone sharing.
- Crafters seen without the addon: profession links, Trade and General ads, guild professions, UsedIn profiles. Each source has its own option.
- Hidden channel FMCrafterHall with fallbacks. Whisper and guild delivery when the channel does not deliver addon messages.

**FR**
- Première version : annuaire partagé des artisans, recherche par lien d'objet ou de recette ou par nom, réponses en chuchotement avec les langues de l'artisan.
- Interrupteur de disponibilité et une case par métier, langues parlées, partage de la zone.
- Artisans repérés sans l'addon : liens de métier, annonces Commerce et Général, métiers de la guilde, profils UsedIn. Chaque source a son option.
- Canal caché FMCrafterHall avec replis. Envoi par chuchotement et guilde quand le canal ne livre pas les messages d'addon.
