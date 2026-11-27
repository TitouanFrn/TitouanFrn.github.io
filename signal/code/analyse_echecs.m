% question 6 : echecs en condition dure (Tq = 3 s, bruit blanc 0 dB), 10 requetes par morceau
% par morceau : dynamique, platitude spectrale, densite de maxima ; par genre si tracks.csv est la
% il faut index_demo.mat (evaluation.m)
clear; close all; rng(4);
load('index_demo.mat', 'index', 'P', 'base', 'sthr_Tq', 'Tq_liste');
Tq = 3;  snr = 0;  nrep = 10;  nb = numel(base);
s_thr = sthr_Tq(Tq_liste == Tq);
sigs = cell(nb,1);  dyn = zeros(nb,1);  plat = zeros(nb,1);  rho_brut = zeros(nb,1);

%% mesures par morceau
for i = 1:nb
    [sigs{i}, Fs] = pretraitement_audio(base{i});
    x = sigs{i};
    n = floor(numel(x)/Fs);
    B = reshape(x(1:n*Fs), Fs, n);
    dyn(i) = std(10*log10(mean(B.^2, 1) + eps));                 % ecart-type du niveau par seconde (dB)
    SdB = calculer_spectrogramme(x, Fs, P.N);
    bande = round(200*P.N/Fs)+1 : round(4000*P.N/Fs)+1;
    S = 10.^(SdB(bande,:)/10);
    plat(i) = mean(mean(SdB(bande,:), 1) - 10*log10(mean(S, 1)));   % platitude spectrale (0 = bruit blanc)
    [kb, ~] = extraire_constellation(SdB, Fs, P.N, P.dk, P.dm, Inf);  % sans quota
    rho_brut(i) = numel(kb) / (numel(x)/Fs);
end

%% requetes dures
L = round(Tq*Fs);
fail = zeros(nb,1);  inconnu = 0;  mauvais = 0;  sc = zeros(nb, nrep);
for i = 1:nb
    for r = 1:nrep
        n0 = randi(numel(sigs{i}) - L + 1);
        q = sigs{i}(n0 : n0+L-1);
        b = randn(L, 1) * sqrt(mean(q.^2) / (10^(snr/10)));
        [~, sc(i,r), info] = identifier_requete(q + b, Fs, index, P, 0);
        if sc(i,r) < s_thr, fail(i) = fail(i) + 1;  inconnu = inconnu + 1;
        elseif info.id_best ~= i, fail(i) = fail(i) + 1;  mauvais = mauvais + 1; end
    end
end
taux = fail / nrep;
fprintf('Tq = %d s, RSB = %d dB, s_thr = %d : %d echecs sur %d requetes (%d inconnu, %d mauvais morceau)\n', ...
        Tq, snr, s_thr, sum(fail), nb*nrep, inconnu, mauvais);
fprintf('%d morceaux sur %d avec au moins un echec\n', nnz(fail > 0), nb);

%% lien avec les mesures
mes = {'dynamique (dB)', dyn; 'platitude spectrale (dB)', plat; 'maxima bruts (/s)', rho_brut};
fprintf('%-26s | moyenne (echec>0) | moyenne (aucun echec) | correlation avec le taux d''echec\n', 'mesure');
for j = 1:size(mes,1)
    v = mes{j,2};  C = corrcoef(v, taux);
    fprintf('%-26s | %17.2f | %21.2f | r = %+.2f\n', mes{j,1}, mean(v(fail > 0)), mean(v(fail == 0)), C(1,2));
end

figure('Name','Echecs vs mesures'); tiledlayout(1, 3);
for j = 1:3
    nexttile; scatter(mes{j,2}, taux + 0.03*randn(nb,1), 18, 'filled'); grid on;
    xlabel(mes{j,1}); ylabel('taux d''echec (jitter)');
end

%% par genre
ids = zeros(nb,1);
for i = 1:nb, [~, nom] = fileparts(base{i});  ids(i) = str2double(nom); end
genre = lire_genres(ids);
if all(strcmp(genre, 'inconnu'))
    fprintf('tracks.csv introuvable ou illisible, pas de decoupage par genre\n');
else
    [G, nomG] = findgroups(genre);
    nG = splitapply(@numel, taux, G);  tG = splitapply(@mean, taux, G);
    kG = splitapply(@(v) sum(v), fail, G);
    [~, o] = sort(tG, 'descend');
    fprintf('Taux d''echec par genre :\n');
    for j = o'
        fprintf('  %-16s : %s  (%d morceaux)\n', nomG{j}, txt_taux(kG(j), nG(j)*nrep), nG(j));
    end
    figure('Name','Echecs par genre'); bar(tG(o)); xticks(1:numel(o)); xticklabels(nomG(o)); xtickangle(30);
    ylabel('taux d''echec'); grid on; title(sprintf('T_q = %d s, RSB = %d dB', Tq, snr));
end

%% fonctions locales
function genres = lire_genres(ids)
% genre_top de tracks.csv (FMA), 'inconnu' si le fichier n'est pas la
genres = repmat({'inconnu'}, numel(ids), 1);
if isfile('genres.csv')        % alternative : fichier track_id,genre_top fait avec le script python plus bas
    T = readtable('genres.csv');
    [tf, loc] = ismember(ids, T.track_id);
    g = cellstr(string(T.genre_top));
    genres(tf) = g(loc(tf));
    genres(cellfun(@isempty, genres)) = {'inconnu'};
    return;
end
% python : import pandas as pd
%   t = pd.read_csv('fma_metadata/tracks.csv', index_col=0, header=[0,1]); g = t['track','genre_top']
%   pd.DataFrame({'track_id': g.index, 'genre_top': g.values}).to_csv('genres.csv', index=False)
candidats = {fullfile('fma_metadata','tracks.csv'), 'tracks.csv', fullfile('..','fma_metadata','tracks.csv')};
fich = '';
for c = 1:numel(candidats), if isfile(candidats{c}), fich = candidats{c}; break; end, end
if isempty(fich), return; end
try
    fid = fopen(fich, 'r');  h1 = fgetl(fid);  h2 = fgetl(fid);  fclose(fid);
    g1 = strsplit(h1, ',', 'CollapseDelimiters', false);
    g2 = strsplit(h2, ',', 'CollapseDelimiters', false);
    ic = find(strcmp(g1, 'track') & strcmp(g2, 'genre_top'));
    fmt = repmat({'%*q'}, 1, numel(g1));  fmt{1} = '%q';  fmt{ic} = '%q';
    T = readtable(fich, 'NumHeaderLines', 3, 'ReadVariableNames', false, 'Format', strjoin(fmt, ''), 'Delimiter', ',');
    [tf, loc] = ismember(ids, str2double(T{:,1}));
    g = T{:,2};
    genres(tf) = g(loc(tf));
    genres(cellfun(@isempty, genres)) = {'inconnu'};
catch err
    warning('Lecture de tracks.csv impossible : %s', err.message);
end
end
