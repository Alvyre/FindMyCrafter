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
        version = "0.2.9",
        enUS = { "Demo mode (/fmc test): a search by item or recipe gets answers from 7 demo crafters, with levels, reagents, cooldowns and the Whisper button." },
        frFR = { "Mode démo (/fmc test) : une recherche d'objet ou de recette reçoit les réponses de 7 artisans de démo, avec niveaux, composants, temps de recharge et bouton Chuchoter." },
    },
    {
        version = "0.2.8",
        enUS = {
            "Crafters who run the addon: their profession is clickable in the lists and opens their recipes. Each player's link is read when they open their profession window, then sent with their announces.",
        },
        frFR = {
            "Artisans qui ont l'addon : leur métier est cliquable dans les listes et ouvre leurs recettes. Le lien de chacun est lu quand il ouvre sa fenêtre de métier, puis envoyé avec ses annonces.",
        },
    },
    {
        version = "0.2.7",
        enUS = {
            "New Crafter tab in the main window: the availability switch, crafter settings, shared professions and spoken languages moved there from the options.",
            "Options button at the top right of the main window.",
        },
        frFR = {
            "Nouvel onglet Artisan dans la fenêtre principale : l'interrupteur de disponibilité, les réglages d'artisan, les métiers partagés et les langues parlées quittent les options pour cet onglet.",
            "Bouton Options en haut à droite de la fenêtre principale.",
        },
    },
    {
        version = "0.2.6",
        enUS = {
            "\"Professions I share\" lists only the professions this character has learned, all shared by default (Fishing and First Aid included).",
            "New box \"Professions listed in the directory\": the window's filter, apart from sharing. Fishing and First Aid start left out.",
            "Announces every 10 minutes, no longer a setting. Check box labels aligned left.",
        },
        frFR = {
            "« Métiers que je partage » ne liste que les métiers appris par ce personnage, tous partagés par défaut (Pêche et Secourisme compris).",
            "Nouveau cadre « Métiers affichés dans l'annuaire » : le filtre de la fenêtre, indépendant du partage. Pêche et Secourisme n'y sont pas au départ.",
            "Annonce toutes les 10 minutes, ce n'est plus un réglage. Libellés des cases alignés à gauche.",
        },
    },
    {
        version = "0.2.5",
        enUS = { "Options summary: names the professions this character has learned and shares, instead of counting checked boxes." },
        frFR = { "Résumé des options : nomme les métiers que ce personnage a appris et partage, au lieu de compter les cases cochées." },
    },
    {
        version = "0.2.4",
        enUS = {
            "New options page: a big \"Available as a crafter\" switch at the top with a summary of what others see, then one framed box per category. Crafter, Professions and Languages grey out while the switch is off.",
            "Professions and languages on three columns, with an icon per profession.",
        },
        frFR = {
            "Nouvelle page d'options : un grand interrupteur « Disponible en tant qu'artisan » en haut, avec un résumé de ce que voient les autres, puis un cadre par catégorie. Artisan, Métiers et Langues sont grisés quand l'interrupteur est coupé.",
            "Métiers et langues sur trois colonnes, avec une icône par métier.",
        },
    },
    {
        version = "0.2.3",
        enUS = {
            "Directory: cooldowns of crafters who run the addon (transmutes, Mooncloth...). A green CD badge when one is ready, a grey one with the wait otherwise; the tooltip lists each recipe.",
            "Crafters seen without the addon: cooldowns unknown.",
        },
        frFR = {
            "Annuaire : temps de recharge des artisans qui ont l'addon (transmutations, étoffe lunaire...). Badge CD vert quand une recette est prête, gris avec l'attente sinon ; l'infobulle détaille chaque recette.",
            "Artisans repérés sans l'addon : temps de recharge inconnus.",
        },
    },
    {
        version = "0.2.2",
        enUS = {
            "Directory: tick several professions and several languages in the filters.",
            "Right-click a crafter seen through a link or an ad: Remove from the list. They come back if they post again.",
            "Crafters seen without the addon get a language, guessed from their profession link or the words of their message.",
            "What's new: the Welcome button no longer overflows.",
        },
        frFR = {
            "Annuaire : coche plusieurs métiers et plusieurs langues dans les filtres.",
            "Clic droit sur un artisan repéré par un lien ou une annonce : Retirer de la liste. Il revient s'il reposte.",
            "Les artisans repérés sans l'addon reçoivent une langue, devinée d'après leur lien de métier ou les mots de leur message.",
            "Quoi de neuf : le bouton Bienvenue ne déborde plus.",
        },
    },
    {
        version = "0.2.1",
        enUS = {
            "Directory: drop-down lists for the profession and language filters. Herbalism, Mining and Skinning are gone from the lists.",
            "Fishing and First Aid stay, but start unshared.",
            "A crafter who pasted a profession link: click their profession in the list to open their recipes, as in the chat.",
            "Options on two columns.",
            "Trade relay (option): in a city, you pass the crafter ads seen in Trade on to other addon users far from a city. Relayed crafters stay unverified.",
        },
        frFR = {
            "Annuaire : listes déroulantes pour les filtres de métier et de langue. Herboristerie, Minage et Dépeçage disparaissent des listes.",
            "Pêche et Secourisme restent, mais ne sont pas partagés au départ.",
            "Un artisan qui a collé un lien de métier : clique sur son métier dans la liste pour ouvrir ses recettes, comme dans le chat.",
            "Options sur deux colonnes.",
            "Relais Commerce (option) : en capitale, tu transmets les annonces d'artisans vues dans Commerce aux joueurs de l'addon loin d'une capitale. Les artisans relayés restent non vérifiés.",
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
