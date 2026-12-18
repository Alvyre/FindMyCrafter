-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- Changelog: texts of the welcome window (first launch) and "What's new" (after an
-- update), as in UsedIn. Versions go from newest to oldest.
-- For a new version: add an entry at the top of CHANGES, change NS.VERSION in Core.lua
-- and ## Version in FindMyCrafter.toc, and put the same notes in CHANGELOG.md
-- (CurseForge uses it as the file changelog, see .pkgmeta).

local ADDON, NS = ...

local Changelog = {}
NS.Changelog = Changelog

local WELCOME = {
    enUS = {
        "FindMyCrafter is a crafter directory shared by every player who runs it, guild or not.",
        "|cffffd100Find a crafter|r: /fmc, then shift-click an item or a recipe, or type its name. Available crafters who know it answer within seconds, with their languages. The Whisper button prepares your message.",
        "|cffffd100Directory|r: the second tab lists known crafters, with filters for profession, level, language and zone.",
        "|cffffd100Be a crafter|r: open each profession window once, so the addon reads your recipes. In the Crafter tab of /fmc, pick the professions you show, your languages and who sees you.",
        "|cffffd100Right-click a crafter|r: favorite, block, or report a thief after a trade that went wrong.",
        "|cffffd100Try it|r: /fmc test fills the window with demo crafters. /fmc test again removes them.",
        "Right-click the minimap button for the settings. /fmc help lists the commands.",
    },
    frFR = {
        "FindMyCrafter est un annuaire d'artisans partagé entre tous les joueurs qui l'utilisent, guilde ou pas.",
        "|cffffd100Trouver un artisan|r : /fmc, puis Maj+clic sur un objet ou une recette, ou tapez son nom. Les artisans disponibles qui la connaissent répondent en quelques secondes, avec leurs langues. Le bouton Chuchoter prépare votre message.",
        "|cffffd100Annuaire|r : le deuxième onglet liste les artisans connus, avec des filtres par métier, niveau, langue et zone.",
        "|cffffd100Devenir artisan|r : ouvrez une fois la fenêtre de chaque métier pour que l'addon lise vos recettes. Dans l'onglet Artisan de /fmc, choisissez les métiers montrés, vos langues et qui vous voit.",
        "|cffffd100Clic droit sur un artisan|r : favori, bloquer, ou signaler un voleur après un échange qui a mal tourné.",
        "|cffffd100Essayer|r : /fmc test remplit la fenêtre d'artisans de démonstration. /fmc test à nouveau les retire.",
        "Clic droit sur le bouton de la minicarte pour les paramètres. /fmc help liste les commandes.",
    },
    deDE = {
        "FindMyCrafter ist ein Handwerkerverzeichnis, geteilt zwischen allen Spielern mit dem Addon, mit oder ohne Gilde.",
        "|cffffd100Handwerker finden|r: /fmc, dann Shift-Klick auf einen Gegenstand oder ein Rezept, oder den Namen eingeben. Verfügbare Handwerker, die es können, antworten in Sekunden, mit ihren Sprachen. Der Flüstern-Button bereitet deine Nachricht vor.",
        "|cffffd100Verzeichnis|r: Der zweite Reiter listet bekannte Handwerker, mit Filtern für Beruf, Stufe, Sprache und Zone.",
        "|cffffd100Handwerker werden|r: Öffne jedes Berufsfenster einmal, damit das Addon deine Rezepte liest. Im Reiter Handwerker von /fmc wählst du gezeigte Berufe, deine Sprachen und wer dich sieht.",
        "|cffffd100Rechtsklick auf einen Handwerker|r: Favorit, blockieren oder einen Dieb nach einem missglückten Handel melden.",
        "|cffffd100Ausprobieren|r: /fmc test füllt das Fenster mit Demo-Handwerkern. /fmc test entfernt sie wieder.",
        "Rechtsklick auf den Minikarten-Button öffnet die Einstellungen. /fmc help listet die Befehle.",
    },
    esES = {
        "FindMyCrafter es un directorio de artesanos compartido entre todos los jugadores que lo usan, con hermandad o sin ella.",
        "|cffffd100Buscar un artesano|r: /fmc, luego Mayús+clic en un objeto o una receta, o escribe su nombre. Los artesanos disponibles que la conocen responden en segundos, con sus idiomas. El botón Susurrar prepara tu mensaje.",
        "|cffffd100Directorio|r: la segunda pestaña lista los artesanos conocidos, con filtros por profesión, nivel, idioma y zona.",
        "|cffffd100Ser artesano|r: abre una vez la ventana de cada profesión para que el addon lea tus recetas. En la pestaña Artesano de /fmc eliges las profesiones visibles, tus idiomas y quién te ve.",
        "|cffffd100Clic derecho en un artesano|r: favorito, bloquear o denunciar a un ladrón tras un intercambio que salió mal.",
        "|cffffd100Probar|r: /fmc test llena la ventana de artesanos de demostración. /fmc test otra vez los quita.",
        "Clic derecho en el botón del minimapa para los ajustes. /fmc help lista los comandos.",
    },
}

local CHANGES = {
    {
        version = "0.3.13",
        enUS = { "Fixed: a click outside a right-click menu or a dropdown now closes it." },
        frFR = { "Corrigé : un clic en dehors d'un menu clic droit ou d'une liste déroulante la ferme maintenant." },
    },
    {
        version = "0.3.12",
        enUS = { "Trade alert: a buyer ad with a recipe link (not only an item link) now alerts you when you know the recipe." },
        frFR = { "Alerte Commerce : une demande avec un lien de recette (pas seulement un lien d'objet) t'alerte maintenant si tu connais la recette." },
    },
    {
        version = "0.3.11",
        enUS = { "A profession link that does not open (crafter on another layer) is tried again every 20 s for 5 min, and opens once you share the crafter's layer." },
        frFR = { "Un lien de métier qui ne s'ouvre pas (artisan sur un autre layer) est réessayé toutes les 20 s pendant 5 min, et s'ouvre dès que tu partages le layer de l'artisan." },
    },
    {
        version = "0.3.10",
        enUS = { "/fmc links also shows your server id and who the game says owns each link." },
        frFR = { "/fmc links affiche aussi ton identifiant de serveur et le propriétaire de chaque lien selon le jeu." },
    },
    {
        version = "0.3.9",
        enUS = { "New command /fmc links Name: shows a crafter's profession links, clickable in the chat." },
        frFR = { "Nouvelle commande /fmc links Nom : affiche les liens de métier d'un artisan, cliquables dans le chat." },
    },
    {
        version = "0.3.8",
        enUS = { "UsedIn crafters show when UsedIn last saw them, not when you logged in.",
            "Clicking a profession link of an offline crafter now tells you why nothing opens." },
        frFR = { "Les artisans UsedIn affichent quand UsedIn les a vus pour la dernière fois, et non l'heure de ta connexion.",
            "Un clic sur le lien de métier d'un artisan déconnecté explique maintenant pourquoi rien ne s'ouvre." },
    },
    {
        version = "0.3.7",
        enUS = { "A profession link pasted in chat now goes at once to the other FindMyCrafter users, who add the crafter with the clickable link.",
            "Search results keep the clickable profession links of UsedIn crafters." },
        frFR = { "Un lien de métier collé dans le chat part tout de suite vers les autres utilisateurs de FindMyCrafter, qui ajoutent l'artisan avec le lien cliquable.",
            "Les résultats de recherche gardent les liens de métier cliquables des artisans UsedIn." },
    },
    {
        version = "0.3.6",
        enUS = { "New command /fmc usedin: lists the UsedIn profiles and which professions have a clickable link." },
        frFR = { "Nouvelle commande /fmc usedin : liste les profils UsedIn et les métiers qui ont un lien cliquable." },
    },
    {
        version = "0.3.5",
        enUS = { "The profession window tab shows as soon as the window opens, and goes above SkillUp Forever's \"?\" tab." },
        frFR = { "L'onglet de la fenêtre de métier s'affiche dès l'ouverture de la fenêtre, et se place au-dessus de l'onglet « ? » de SkillUp Forever." },
    },
    {
        version = "0.3.4",
        enUS = { "The tab on the profession window now has the size, look and spacing of the other addons' tabs above it." },
        frFR = { "L'onglet sur la fenêtre de métier prend la taille, l'aspect et l'espacement des onglets des autres addons au-dessus." },
    },
    {
        version = "0.3.3",
        enUS = { "Fixed: the tab on the profession window did not show (error on protected frames)." },
        frFR = { "Corrigé : l'onglet sur la fenêtre de métier ne s'affichait pas (erreur sur des cadres protégés)." },
    },
    {
        version = "0.3.2",
        enUS = { "Fixed: the Welcome and What's new window no longer opens on top of UsedIn's at login. It waits until UsedIn's is closed, and its background is opaque." },
        frFR = { "Corrigé : la fenêtre Bienvenue et Quoi de neuf ne s'ouvre plus par-dessus celle d'UsedIn à la connexion. Elle attend que celle d'UsedIn soit fermée, et son fond est opaque." },
    },
    {
        version = "0.3.1",
        enUS = { "FindMyCrafter tab on the right edge of the profession window, below the tabs of other addons: it opens the window next to it. Option in Display." },
        frFR = { "Onglet FindMyCrafter sur le bord droit de la fenêtre de métier, sous les onglets des autres addons : il ouvre la fenêtre à côté. Option dans Affichage." },
    },
    {
        version = "0.3.0",
        enUS = {
            "Crafter tab in the main window: a big Available switch with a summary of what others see, your crafter settings, the professions you share (only the ones you learned) and your languages. An Options button opens the other settings.",
            "Options page in framed boxes, with a new choice of professions listed in the directory (Fishing and First Aid off by default).",
            "Click a crafter's profession to open their recipes, as in the chat: for pasted profession links and for every FindMyCrafter user.",
            "Recipe cooldowns of FindMyCrafter users in the directory: green CD badge when one is ready.",
            "Trade relay (option): in a city, you pass the crafter ads seen in Trade on to addon users far from a city.",
            "Language guessed for crafters seen without the addon. Right-click: Remove from the list.",
            "Multiple choice filters for professions and languages. Gathering professions are gone from the lists.",
            "Demo mode (/fmc test): demo crafters answer your searches.",
        },
        frFR = {
            "Onglet Artisan dans la fenêtre principale : un grand interrupteur Disponible avec un résumé de ce que voient les autres, tes réglages d'artisan, les métiers que tu partages (seulement ceux appris) et tes langues. Un bouton Options ouvre les autres réglages.",
            "Page d'options en cadres, avec un nouveau choix des métiers affichés dans l'annuaire (Pêche et Secourisme désactivés par défaut).",
            "Clic sur le métier d'un artisan pour ouvrir ses recettes, comme dans le chat : pour les liens de métier collés et pour tous les utilisateurs de FindMyCrafter.",
            "Temps de recharge des recettes des utilisateurs de FindMyCrafter dans l'annuaire : badge CD vert quand une recette est prête.",
            "Relais Commerce (option) : en capitale, tu transmets les annonces d'artisans vues dans Commerce aux joueurs de l'addon loin d'une capitale.",
            "Langue devinée pour les artisans repérés sans l'addon. Clic droit : Retirer de la liste.",
            "Filtres à choix multiple pour les métiers et les langues. Les métiers de récolte disparaissent des listes.",
            "Mode démo (/fmc test) : les artisans de démo répondent à tes recherches.",
        },
    },
    {
        version = "0.2.0",
        enUS = {
            "Thief reports shared between players: only after a trade, weighted authors, configurable threshold, 30-day expiry, and an answer for the reported player.",
            "Right-click a crafter: favorite, block, report.",
            "Item tooltips list who can craft the item.",
            "Whisper button with your request already typed, never sent for you.",
            "Answers show reagents (with what you own) and recipe cooldowns.",
            "Watch list and Trade alert for items you can craft.",
            "Search suggestions while you type, rare recipe flag.",
            "Options: share with everyone, your guild or nobody; answer for your other characters (off by default); busy when away, in combat or in an instance; crafter note (/fmc note).",
            "Artisan Network users join the directory.",
            "Only crafters of your faction show. Copies to your group and Battle.net friends when the hidden channel does not deliver.",
            "/fmc test adds demo crafters. Welcome and What's new windows.",
        },
        frFR = {
            "Signalement des voleurs partagé entre joueurs : seulement après un échange, auteurs pondérés, seuil réglable, expiration à 30 jours et réponse du joueur signalé.",
            "Clic droit sur un artisan : favori, bloquer, signaler.",
            "L'infobulle d'un objet indique qui sait le fabriquer.",
            "Bouton Chuchoter avec votre demande déjà tapée, jamais envoyée à votre place.",
            "Les réponses montrent les composants (avec ce que vous avez) et les temps de recharge.",
            "Liste de surveillance et alerte Commerce pour les objets que vous savez faire.",
            "Suggestions pendant la frappe, mention « recette rare ».",
            "Options : partager avec tout le monde, votre guilde ou personne ; répondre pour vos autres personnages (désactivé par défaut) ; occupé si absent, en combat ou en instance ; note d'artisan (/fmc note).",
            "Les utilisateurs d'Artisan Network rejoignent l'annuaire.",
            "Seuls les artisans de votre faction apparaissent. Copies au groupe et aux amis Battle.net quand le canal caché ne livre pas.",
            "/fmc test ajoute des artisans de démonstration. Fenêtres Bienvenue et Quoi de neuf.",
        },
        deDE = {
            "Diebesmeldungen zwischen Spielern: nur nach einem Handel, gewichtete Melder, einstellbare Schwelle, Ablauf nach 30 Tagen und Antwort des Gemeldeten.",
            "Rechtsklick auf einen Handwerker: Favorit, blockieren, melden.",
            "Gegenstands-Tooltips zeigen, wer ihn herstellen kann.",
            "Flüstern-Button mit fertig getippter Anfrage, nie automatisch gesendet.",
            "Antworten zeigen Reagenzien (mit deinem Bestand) und Abklingzeiten.",
            "Beobachtungsliste und Handelsalarm für Gegenstände, die du herstellen kannst.",
            "Vorschläge beim Tippen, Hinweis auf seltene Rezepte.",
            "Optionen: teilen mit allen, der Gilde oder niemandem; für deine anderen Charaktere antworten (standardmäßig aus); beschäftigt wenn abwesend, im Kampf oder in einer Instanz; Handwerkernotiz (/fmc note).",
            "Nutzer von Artisan Network erscheinen im Verzeichnis.",
            "Nur Handwerker deiner Fraktion. Kopien an Gruppe und Battle.net-Freunde, wenn der versteckte Kanal nicht zustellt.",
            "/fmc test fügt Demo-Handwerker hinzu. Fenster Willkommen und Neuigkeiten.",
        },
        esES = {
            "Denuncias de ladrones compartidas: solo tras un intercambio, autores ponderados, umbral ajustable, caducidad a 30 días y respuesta del denunciado.",
            "Clic derecho en un artesano: favorito, bloquear, denunciar.",
            "La descripción de un objeto indica quién sabe fabricarlo.",
            "Botón Susurrar con tu petición ya escrita, nunca enviada por ti.",
            "Las respuestas muestran los componentes (con lo que tienes) y los tiempos de reutilización.",
            "Lista de seguimiento y alerta de Comercio para los objetos que sabes fabricar.",
            "Sugerencias al escribir, aviso de receta rara.",
            "Opciones: compartir con todos, tu hermandad o nadie; responder por tus otros personajes (desactivado por defecto); ocupado si ausente, en combate o en una instancia; nota de artesano (/fmc note).",
            "Los usuarios de Artisan Network entran en el directorio.",
            "Solo artesanos de tu facción. Copias al grupo y a amigos de Battle.net cuando el canal oculto no entrega.",
            "/fmc test añade artesanos de demostración. Ventanas Bienvenida y Novedades.",
        },
    },
    {
        version = "0.1.0",
        enUS = { "First version: shared crafter directory, search by link or name, whispered answers with languages, sources without the addon (profession links, chat ads, guild, UsedIn)." },
        frFR = { "Première version : annuaire partagé, recherche par lien ou par nom, réponses en chuchotement avec les langues, sources sans l'addon (liens de métier, annonces, guilde, UsedIn)." },
        deDE = { "Erste Version: geteiltes Handwerkerverzeichnis, Suche per Link oder Name, geflüsterte Antworten mit Sprachen, Quellen ohne Addon (Berufslinks, Chatanzeigen, Gilde, UsedIn)." },
        esES = { "Primera versión: directorio compartido, búsqueda por enlace o nombre, respuestas susurradas con idiomas, fuentes sin el addon (enlaces de profesión, anuncios, hermandad, UsedIn)." },
    },
}
Changelog.CHANGES = CHANGES

local function Localized(t)
    local locale = GetLocale and GetLocale() or "enUS"
    if locale == "esMX" then locale = "esES" end
    return t[locale] or t.enUS
end

function Changelog.WelcomeLines()
    return Localized(WELCOME)
end

-- Entries newer than version `since` (all of them if since is nil or unknown):
-- list of { version, lines }.
function Changelog.ChangesSince(since)
    local list = {}
    for _, entry in ipairs(CHANGES) do
        if since and entry.version == since then break end
        list[#list + 1] = { version = entry.version, lines = Localized(entry) }
    end
    return list
end
