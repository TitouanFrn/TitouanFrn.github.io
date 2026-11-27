% question 4 : p, tableau 1 pic / 1 paire, tableau gamma_f (survie des paires)
% mesure sur plusieurs morceaux de fma_small avec les parametres finaux (sinon morceau.mp3 seul)
% le mp3 64k passe par ffmpeg
clear; close all; rng(1);
P = parametres_defaut();
Tq = 8;  gammas = [1 2 4 8];  nb_morc = 15;  nb_base_ref = 100;
[st_ff, ~] = system('ffmpeg -version');  ok_ffmpeg = (st_ff == 0);

if exist('fma_small', 'dir')
    f = dir(fullfile('fma_small', '**', '*.mp3'));
    ch = fullfile({f.folder}, {f.name});  ch = ch(randperm(numel(ch)));
    liste = ch(1:min(nb_morc, numel(ch)));
else
    liste = {'morceau.mp3'};
end
nb = numel(liste);  ng = numel(gammas);
p_b = nan(nb,1);  p_m = nan(nb,1);  rho_v = zeros(nb,1);  Freal = zeros(nb,1);  Nu1 = zeros(nb,1);
sb = nan(nb,ng);  sm = nan(nb,ng);  M_g = zeros(1,ng);

for i = 1:nb
    [x, Fs] = pretraitement_audio(liste{i});
    b = randn(size(x));  b = b * sqrt(mean(x.^2) / (10^(10/10) * mean(b.^2)));
    y10 = x + b;
    y64 = version_mp3(liste{i}, x, ok_ffmpeg);
    [pk0, pm0] = pics_de(x,   Fs, P);
    [pkb, pmb] = pics_de(y10, Fs, P);
    rho_v(i) = numel(pk0) / (numel(x)/Fs);
    surv = @(pk, pm) nnz(ismember([pm0 pk0], [pm pk], 'rows')) / numel(pk0);
    p_b(i) = surv(pkb, pmb);
    if ~isempty(y64), [pkm, pmm] = pics_de(y64, Fs, P);  p_m(i) = surv(pkm, pmm); end
    [u0, ~] = extraire_paires(pk0, pm0, P.F, P.gamma_f);
    Freal(i) = numel(u0) / numel(pk0);  Nu1(i) = numel(u0);
    for g = 1:ng
        [u0g, m0g, M_g(g)] = extraire_paires(pk0, pm0, P.F, gammas(g));
        [ub, mb] = extraire_paires(pkb, pmb, P.F, gammas(g));
        sb(i,g) = nnz(ismember([u0g m0g], [ub mb], 'rows')) / numel(u0g);
        if ~isempty(y64)
            [um, mm] = extraire_paires(pkm, pmm, P.F, gammas(g));
            sm(i,g) = nnz(ismember([u0g m0g], [um mm], 'rows')) / numel(u0g);
        end
    end
    fprintf('morceau %2d/%d : p(10 dB) = %.3f, p(MP3) = %.3f\n', i, nb, p_b(i), p_m(i));
end

rho = mean(rho_v);  Fr = mean(Freal);  pb = mean(p_b);  pm_ = mean(p_m, 'omitnan');
fprintf('%d morceaux, voisinage (%d,%d), rho = %.1f pics/s, p(bruit 10 dB) = %.3f +- %.3f, p(MP3 64k) = %.3f +- %.3f\n', ...
        nb, P.dk, P.dm, rho, pb, std(p_b), pm_, std(p_m, 'omitnan'));

% tableau 1 pic / 1 paire
for p = [pb pm_]
    if isnan(p), continue; end
    n1 = rho*Tq;  n2 = n1*Fr;
    fprintf('p=%.2f : 1 pic -> %3.0f cles, %3.0f retrouvees | 1 paire -> %4.0f cles, %4.0f retrouvees (p^2=%.2f, F*p=%.2f)\n', ...
        p, n1, n1*p, n2, n2*p^2, p^2, Fr*p);
end

% tableau gamma_f
Nu = nb_base_ref * mean(Nu1);
nq = round(rho*Tq*Fr);
fprintf('Nu = %d entrees (%d morceaux x %.0f paires), nq = %d\n', round(Nu), nb_base_ref, mean(Nu1), nq);
fprintf('gamma_f |        M | parasites nq*Nu/M | survie paires bruit | survie paires MP3\n');
for g = 1:ng
    fprintf('%7d | %8.3g | %17.1f | %10.3f +- %.3f | %9.3f +- %.3f\n', gammas(g), M_g(g), nq*Nu/M_g(g), ...
        mean(sb(:,g)), std(sb(:,g)), mean(sm(:,g), 'omitnan'), std(sm(:,g), 'omitnan'));
end

%% fonctions locales
function [pk, pm] = pics_de(x, Fs, P)
SdB = calculer_spectrogramme(x, Fs, P.N);
[pk, pm] = extraire_constellation(SdB, Fs, P.N, P.dk, P.dm, P.rho);
end

function y64 = version_mp3(fichier, x, ok_ffmpeg)
% version mp3 64 kbit/s, recalee sur x 
if ok_ffmpeg
    info = audioinfo(fichier);
    y = extrait_mp3(fichier, 0, info.Duration, 64);
elseif strcmp(fichier, 'morceau.mp3') && exist('morceau_64k.mp3', 'file')
    y = pretraitement_audio('morceau_64k.mp3');
else
    y64 = [];  return;
end
d = finddelay(x, y);
if d > 0, y = y(d+1:end); else, y = [zeros(-d,1); y]; end
y64 = y(1:min(end, numel(x)));
end
