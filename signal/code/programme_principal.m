% programme principal : lance les etapes du projet dans l'ordre

clear; close all;

demo_constellation;     % etapes 1 a 3 : spectrogramme et constellation de morceau.mp3
verif_filtrage;         % question 2
test_jouet;             % chaine complete sur 3 morceaux
evaluation;             % index, seuil, TBD/TFD, RSB, MP3, cout (cree index_demo.mat)
degradations;           % brouhaha, passe-bande, reverberation
analyse_echecs;         % question 6
theorie_vs_mesure;      % score prevu contre mesure
% balayage_q3; mesures_paires; demo_micro : longs ou interactifs, a lancer a part
