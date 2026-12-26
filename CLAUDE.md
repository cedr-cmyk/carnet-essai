# Carnet d'entraînement — Dumoulin Archery

> 🚧 **AVANT TOUTE MODIFICATION : lis `CHANTIER.md`.** S'il dit « EN COURS », ou si la maintenance de l'appli est active (table `maintenance`, colonne `qui`), ne modifie rien et dis à Cédric que tout est en maintenance et qui travaille dessus.


Appli web (PWA) de suivi des entraînements de tir à l'arc, multi-clubs, pour tablette Android et ordinateur.
Propriétaire : Cédric Dumoulin (entraîneur, fondateur de Dumoulin Consulting / Dumoulin Archery). Tout se fait **en français**.

## Les deux dépôts

| Dépôt | Rôle | Adresse |
|---|---|---|
| `cedr-cmyk/carnet-essai` | **Version d'essai** : on y fait TOUJOURS les changements d'abord | https://cedr-cmyk.github.io/carnet-essai/ (pas d'ADMIN) |
| `cedr-cmyk/carnet-entraineur` | **Version de tous les jours** (main), reçoit les changements validés | https://cedr-cmyk.github.io/carnet-entraineur/ (`/admin/` renvoie vers la nouvelle adresse) |

Règle : jamais de modification directe sur main sans être passée par l'essai et validée par Cédric (« passe-la sur celle de tous les jours »).

### Essai
- On modifie directement `index.html` (fichier construit, tout en un), `backend.js`, `archer.js`.
- Ligne de version : `window.CARNET_VERSION = { v: "1.10.xx", date: "AAAA-MM-JJ", site: "<version de main>", test: true }`.

### Main
- Les sources sont `source/carnet.html` + `archer.js` + `backend.js` ; `python3 source/build.py` construit `index.html` et `build/*`.
- La version vient du fichier `VERSION`. À chaque bascule, monter le cache du service worker dans `sw.js` (`carnet-shell-vNN`).

## Bascule essai → main (méthode qui marche)
1. `git -C carnet-essai diff <dernier commit essai déjà basculé> HEAD -- index.html` → remplacer les chemins par `source/carnet.html` → `patch -p1 -F0` dans main. Les morceaux du code archer vont dans `archer.js`. Seul le morceau de la ligne de version doit échouer (normal).
2. Même chose pour `backend.js` (les différences voulues entre essai et main sont la clé de connexion `essai19-auth` et le préfixe de mémoire locale `essai19:` côté essai).
3. Supprimer `*.rej` / `*.orig`, mettre `VERSION`, monter `sw.js`, copier les nouveaux scripts SQL dans `supabase/`, lancer `python3 source/build.py`.
3 bis. Depuis la V.1.10.101, `sw.js` de l'essai a aussi changé (anciennes copies « opaques » des outils externes) : reporter cette ligne dans `sw.js` de main.
4. Vérifier : à partir de la ligne `claude:viewport-fit-sides`, le corps de l'essai et celui de main ne diffèrent QUE par la ligne `CARNET_VERSION`. Vérifier le JS avec `node --check` sur les scripts en ligne.
5. Commit au nom de `Cédric Dumoulin <dumoulin-consulting@caramail.fr>`, push avec `git -c push.negotiate=true push`.
6. Côté essai, mettre `site:` à la nouvelle version.
7. Rappeler à Cédric la liste des scripts SQL de la nouvelle version (au cas où), et mettre à jour les documents (fiches Canva) qui en parlent.

## Supabase
- Projet `vbahcnyorvyczdctdqyn`. Données dans `docs(owner, col, id, data jsonb)`.
- Les archers passent par des fonctions RPC `security definer` qui vérifient la table `acces`.
- Scripts numérotés dans `supabase/` de main (dernier : `45-acces-sans-connexion.sql`, d'abord posé dans `supabase/` de l'essai ; à copier dans main à la bascule). Cédric les lance lui-même dès qu'on les lui envoie.
- Depuis le script 45, une nouvelle fonction n'est plus appelable sans connexion : ajouter `grant execute on function … to authenticated;` (et `to anon` seulement pour une page publique comme `anim.html` ou `inscription.html`).
- Tester le SQL dans une transaction annulée (`begin; … rollback;` ou bloc `DO` qui finit par `raise exception`).
- `est_admin()` : seul le compte **dumoulin-archery@caramail.fr** (« Dumoulin Archery », depuis le script 50) ; `admin_uid()` donne ce compte. Le carnet d'entraîneur de Cédric (animation.tir.a.larc@gmail.com) est un carnet ordinaire ; les 6 fiches archer de dumoulin-consulting@caramail.fr y restent. Les saisons sont ouvertes par l'admin (table `saisons`), les profils fictifs (`data.demo`) ne changent que par l'admin (trigger `garde_profil_fictif`).

## Séparation admin / entraîneur
- Dans le carnet, le compte de Cédric se comporte comme celui de n'importe quel entraîneur.
- Tout ce qui est administration (espaces entraîneurs, saisons, profils fictifs, maintenance, comptes, partenaires et badges, noisettes, documents, thèmes et apparence, Canva, Prévenir, données, et depuis la V.1.10.128 les **animations**, rangées avec les **stages** dans l'onglet « 🎯 Prestations » depuis la V.1.10.135) est dans l'appli **Carnet Dumoulin Archery ADMIN**, sur ordinateur, à sa propre adresse : https://cedr-cmyk.github.io/carnet-admin-DUMOULIN-ARCHERY/ (dépôt `cedr-cmyk/carnet-admin-DUMOULIN-ARCHERY`, une simple page qui charge le code de main en mode admin, avec sa propre connexion `carnet-admin-auth`, gardée seulement dans l'onglet depuis la V.1.10.145 : Cédric veut se connecter à chaque ouverture). Une seule ADMIN : pas de version d'essai (depuis la V.1.10.108). Une modification de l'ADMIN n'est donc visible qu'une fois passée sur main.
- Mails (V.1.10.137) : onglet « ✉️ Mails » de l'ADMIN, lecture de la boîte GMX, réponse et envoi en texte simple (depuis la V.1.10.138, copie rangée dans Envoyés), ouverture des pièces jointes (V.1.10.139 : photos et PDF affichés, le reste téléchargé, 10 Mo maximum), par la fonction Supabase `mails` (source `supabase/functions/mails/index.ts` dans main, déployée sans « Verify JWT » : elle vérifie elle-même `est_admin`). Secrets `GMX_EMAIL` et `GMX_PASSWORD`, posés par Cédric dans Supabase : ne jamais les demander. Rien n'est enregistré dans `docs` ni sur l'appareil.
- Modèles et archives (V.1.10.144, renommé en V.1.10.159) : onglet « 📁 Modèles et archives » de l'ADMIN, code dans `documents-admin.js` (main seulement, chargé seulement par l'ADMIN). Cédric dépose ses modèles PDF (CP-1, CV-1, FS-1 à FS-4, le devis DV-1 depuis la V.1.10.147, la facture FA-1 et les documents de stage ST-1 à ST-5 depuis la V.1.10.148 ; montants calculés et numéro proposé sur le devis et la facture ; sur la facture, l'acompte versé est déduit du total à payer (choix de Cédric, V.1.10.149) ; « Faire la facture » sur un devis archivé reprend son contenu et son numéro, la facture garde sa propre suite (V.1.10.150) ; références « D2026-001 » et « F2026-001 », retour à 001 chaque année (V.1.10.151) ; sur la convention CP-1, sections 2 à 12 à barrer (« Sans objet », leur contenu ne sort pas dans le PDF) et bouton « Devis » (ouvrir, reprendre, en faire un) ; liste triée par type de prestation, tableau `PRESTATIONS` (V.1.10.156) ; un modèle peut garder ses anciennes versions (`anciennes`, choisies par `definition(code, version)` selon la version du PDF déposé) : ST-1 en V3 depuis la V.1.10.157, ses cases `resp` (Encadrant) et `debut` (Date(s)) gardent leur nom de la V2 pour reprendre les brouillons ; page d'un stage (V.1.10.159, `viewStage` + `page` et `suite` de `documents-admin.js`) : « À faire maintenant », documents avant / pendant / après avec leur état (rattachés par `prestation: { type, id }`), « Pas besoin » rangé dans `docsNon` du stage, FS-4 jamais réclamée ; les zones sont remplies par `drZone` ; les animations gardent pour l'instant leur page, avec leurs brouillons et archives en haut ; ST-5 : seule la partie « Le stage » se prépare, jamais la santé ni les autorisations du stagiaire) dans son espace privé : ne jamais les mettre dans le dépôt public. Les emplacements des champs sont en points dans `MODELES` ; si la mise en page d'un modèle change, il est refusé et il faut remesurer. Collection `docsRemplis` (`reglages`, `modele-<code>`, brouillons, archives), copie possible dans un dossier Google Drive de l'ordinateur. La déclaration d'accident FS-4 n'est jamais enregistrée en ligne. Les PDF partent par la fonction `mails` (`pieces`, PDF seulement, 3 et 8 Mo maximum).
- ADMIN séparée (scripts 49 et 50, V.1.10.141) : dans l'ADMIN, `S.archers` et `S.clubs` = ceux du compte + ceux qui ont l'appli dans tous les carnets (`admin_archers`, `admin_clubs`, objets avec `owner`) ; un archer d'un autre carnet ne change que pour `demo` et `espace.badges` (`admin_archer_maj`), le reste est refusé. Les animations gardent `ext = { id: { o, p, n, c } }` (carnet, prénom, nom, club) ; les fonctions archers et publiques des animations lisent aussi les animations de `admin_uid()`. Les thèmes (`fetes`) de l'ADMIN valent pour tous (`fetes_admin`, `archer_fetes`). Phase 2 (scripts 51 et 52, V.1.10.142-143) : retours, demandes de stage, fil des partenaires et badges perso des archers de tous les carnets arrivent chez `admin_uid()` (`archerOwner` / `auteurOwner` dans les données) ; une demande de stage devient un stage de Prestations ; Prévenir lit les numéros des archers qui ont l'appli (`admin_tels`) ; les images des thèmes sont lues dans le dossier de l'admin (service worker et lecture directe : `adminUid`) ; les 74 documents et 14 dossiers du carnet gmail ont été copiés chez Dumoulin Archery (sans leurs partages), le carnet gmail garde les siens.
- Noisette de Platine (script 53) : détenteurs, soldes, opérations et boutique sont rangés sous `admin_uid()` pour les archers de tous les carnets (`owner` = l'admin, plus le carnet de l'archer) ; les fonctions `nz_archer_*` vérifient l'accès dans le carnet de l'archer puis lisent chez l'admin. Seul `est_admin()` attribue et crédite.
- Suite de la séparation (script 54, V.1.10.152) : un document partagé depuis l'ADMIN (`partageClubs`, `partageArchers`, `partageBadges`) arrive chez les archers de tous les carnets (`espace_archer`, fichiers lus par `admin_doc_peut_lire`) ; une fiche Canva mise à jour dans l'ADMIN met à jour sa copie de même id dans les carnets (déclencheur `canva_copies`, la copie pointe vers le fichier de l'ADMIN) ; les points à vérifier avant de tirer s'écrivent depuis l'ADMIN ; `carnet_animations()` donne au carnet les animations de l'ADMIN pour le bilan d'AG. « Attribuer à un archer » n'existe que dans les carnets.
- Documents archivés par l'archer (script 55, V.1.10.154) : collection `docsLus` du carnet (id = archer, `docs: { id: version lue }`), fonctions `archer_docs_archives` et `archer_doc_archiver` ; un document mis à jour revient dans la liste. Les signalements (« Contacter le support ») partent vers dumoulin-archery@caramail.fr.
- Réglages (V.1.10.155) : la fiche `parametres/general` contient tous les réglages (thèmes, nom, profils…). `backend.js` n'envoie que ce qui a changé (`part`), ajouté à la fiche relue en ligne : ne jamais refaire un enregistrement complet de cette fiche (`save("parametres"…)`), sinon une copie ancienne ou vide de l'appareil efface les thèmes.
- Animations : plus d'onglet dans les carnets (ni dans l'essai). Pour tester une modif d'animation sur l'essai : dans le navigateur, recharger la page essai avec `document.write` en retirant le filtre `k !== "animations"` (test seulement, rien n'est enregistré). Les QR (`animUrl`, `inscUrl`) passent par `pageBase()` pour pointer vers le carnet et pas vers l'ADMIN.

## Habitudes de Cédric
- Les documents pour les archers ne détaillent pas les options de test : dire seulement qu'elles existent.
- Le zip Netlify (secours) seulement quand il le demande.
- Pour les vidéos : livrer seulement la vidéo, le pack Canva seulement sur demande.
- Réponses courtes, claires, en français, sans jargon technique inutile.
