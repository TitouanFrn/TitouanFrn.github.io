# Reconnaissance musicale par empreintes audio (ESIEE OBL-4101)

Système de type Shazam (Wang 2003) : spectrogramme, constellation de pics, paires, index inversé,
histogramme des delta et décision par seuil. Matlab.

## Prérequis
- Signal Processing Toolbox (`resample`, `spectrogram`, `butter`, `freqz`, `finddelay`)
- Image Processing Toolbox (`ordfilt2`, dans `extraire_constellation.m`)
- `ffmpeg` dans le PATH, seulement pour les dégradations MP3
- le corpus FMA (`fma_small`) dans un dossier `fma_small/` pour l'évaluation complète (pas fourni)
- `tracks.csv` de FMA (`fma_metadata/tracks.csv`) pour l'analyse par genre dans `analyse_echecs.m`. Sans lui le script saute cette partie.

Les morceaux utilisés sont dans `liste_morceaux.txt`.

## Fichiers
| Fichier | Rôle |
|---|---|
| `pretraitement_audio.m` | lecture, mono, 8 kHz |
| `calculer_spectrogramme.m` | spectrogramme en dB (Hann, N = 1024, H = N/2) |
| `extraire_constellation.m` | maxima locaux, seuil par bande, quota de pics par bande et par seconde |
| `extraire_paires.m` | paires ancre/cible, clés entières |
| `empreinte_audio.m` | chaîne commune indexation / requête |
| `construire_index.m` | index inversé trié par clé |
| `identifier_requete.m` | votes sur delta, score, décision |
| `choisir_seuil.m`, `seuil_poisson.m` | seuil calibré / seuil théorique |
| `extrait_mp3.m` | extrait encodé en MP3 avec ffmpeg |
| `parametres_defaut.m` | paramètres communs à tout le projet |
| `ic_binomial.m`, `txt_taux.m` | intervalle de confiance et affichage des taux |

## Scripts (dans l'ordre)
1. `demo_constellation.m` : étapes 1 à 3 sur `morceau.mp3`
2. `verif_filtrage.m` : question 2
3. `balayage_q3.m` : question 3 (voisinage, densité, p)
4. `mesures_paires.m` : question 4 (p, tableau gamma_f)
5. `test_jouet.m` : chaîne sur 3 morceaux, requête positive, négative (morceau absent) et MP3 (utilise `index_demo.mat` pour choisir les morceaux)
6. `evaluation.m` : index, histogrammes, seuils, TBD/TFD, RSB, débit MP3, coût, tableau gamma_f. Crée `index_demo.mat` et `liste_morceaux.txt`.
7. `degradations.m` : brouhaha, passe-bande, réverbération, chaîne combinée
8. `analyse_echecs.m` : question 6
9. `theorie_vs_mesure.m` : score prévu contre score mesuré, RSB critique
10. `demo_micro.m` : démo au micro à 2 distances (il faut `index_demo.mat`)

`programme_principal.m` enchaine les scripts principaux. `lancer_tests.m` lance une liste de scripts et sauvegarde la console et les figures dans `sorties/`.

## Remarques
- Les scripts fixent `rng`. Les résultats viennent de `evaluation.m` avec `nb_base = 100`, `nb_abs = 100`,
  `Tq_ref = 5` s, RSB de référence 10 dB, config difficile Tq = 3 s / 0 dB.
- Si `parametres_defaut.m` ou `extraire_constellation.m` change, il faut relancer `evaluation.m`
  (l'index et `index_demo.mat` en dépendent).
- Sur 100 requêtes, un écart de 1 à 2 points de TBD n'est pas significatif.
