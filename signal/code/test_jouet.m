% chaine "jouet" sur 3 morceaux : est-ce qu'on a un pic net dans l'histogramme des delta
% besoin de index_demo.mat (evaluation.m) seulement pour prendre 2 autres morceaux et un morceau absent
clear; close all; rng(1);
P  = parametres_defaut();
Tq = 4;                                           % morceau.mp3 ne dure que 11,5 s

if ~isfile('index_demo.mat'), error('lancer evaluation.m une fois pour creer index_demo.mat'); end
S = load('index_demo.mat', 'base', 'absents');
fichiers = {'morceau.mp3', S.base{1}, S.base{2}};   % le morceau 1 est celui qu'on interroge
absent   = S.absents{1};

% indexation
U = cell(numel(fichiers),1); M1 = U;
for i = 1:numel(fichiers)
    [x, Fs] = pretraitement_audio(fichiers{i});
    [U{i}, M1{i}, M] = empreinte_audio(x, Fs, P);
end
index = construire_index(U, M1, M, fichiers);
fprintf('Index : %d morceaux, %d entrees, M = %d cles possibles\n', numel(fichiers), index.Nu, M);

% requete positive : extrait au hasard + bruit blanc 10 dB
[x, Fs] = pretraitement_audio('morceau.mp3');
L  = round(Tq*Fs);  n0 = randi(numel(x)-L+1);
q  = x(n0:n0+L-1);
b  = randn(size(q));  b = b*sqrt(mean(q.^2)/(10^(10/10)*mean(b.^2)));
[id, score, info] = identifier_requete(q + b, Fs, index, P, 0);
fprintf('Requete bruitee 10 dB : morceau %d (attendu 1), score = %d (cles communes : %d)\n', id, score, info.n_communes);
fprintf('  delta_pic = %d trames, attendu ~ %.1f, t0 estime = %.2f s (vrai : %.2f s)\n', ...
        info.delta, (n0-1)/P.H, info.t0_est, (n0-1)/Fs);

figure('Name','Histogramme des delta');
subplot(2,1,1); bar(info.delta_axe, info.compte, 1); grid on;
xlabel('\delta = m_r - m_q (trames)'); ylabel('votes');
title(sprintf('Bon morceau : pic net, score = %d', score));

% requete negative : extrait d'un morceau absent de l'index
[z, Fz] = pretraitement_audio(absent);
n1 = randi(numel(z)-L+1);
[idn, sneg, ineg] = identifier_requete(z(n1:n1+L-1), Fz, index, P, 0);
fprintf('Requete negative (morceau absent) : meilleur morceau %d, score = %d\n', idn, sneg);
subplot(2,1,2); bar(ineg.delta_axe, ineg.compte, 1); grid on;
xlabel('\delta (trames)'); ylabel('votes');
title(sprintf('Morceau absent : delta disperses, score = %d', sneg));

% requete mp3 64 kbit/s si le fichier est la
if exist('morceau_64k.mp3','file')
    y = pretraitement_audio('morceau_64k.mp3');
    [id, score] = identifier_requete(y(Fs+1:Fs+L), Fs, index, P, 0);
    fprintf('Requete MP3 64k : morceau %d, score = %d\n', id, score);
end
