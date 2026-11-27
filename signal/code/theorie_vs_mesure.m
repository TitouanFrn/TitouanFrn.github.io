% score prevu (nq*p^2 ou nq*survie des paires) contre score mesure selon le RSB, et RSB critique
% (A) p : survie des pics de l'extrait propre dans l'extrait bruite
% (B) survie des paires (cle + instant)
% (C) score mesure du vrai morceau, extrait pris a une position aleatoire
% a RSB infini, (C)/nq donne la perte due au decalage de grille, sans bruit
% il faut index_demo.mat (evaluation.m), a refaire si extraire_constellation change
clear; close all; rng(3);
load('index_demo.mat', 'index', 'P', 's_thr', 'base', 'Tq_ref');
Tq = Tq_ref;  nb_t = 40;  rsb_liste = [Inf 20 15 10 5 0 -5 -10 -15 -20];
nr = numel(rsb_liste);
p = zeros(nb_t, nr);  ps = p;  sc = p;  nq = zeros(nb_t, 1);

for i = 1:nb_t
    [x, Fs] = pretraitement_audio(base{i});
    L = round(Tq*Fs);  n0 = randi(numel(x) - L + 1);
    q = x(n0 : n0+L-1);  w = randn(L, 1);
    [uc, mc, ~, pkc, pmc] = empreinte_audio(q, Fs, P);
    nq(i) = numel(uc);
    for r = 1:nr
        if isinf(rsb_liste(r)), y = q;
        else, y = q + w * sqrt(mean(q.^2) / (10^(rsb_liste(r)/10) * mean(w.^2))); end
        [uy, my, ~, pky, pmy] = empreinte_audio(y, Fs, P);
        p(i,r)  = nnz(ismember([pmc pkc], [pmy pky], 'rows')) / numel(pkc);
        ps(i,r) = nnz(ismember([uc mc],   [uy my],   'rows')) / numel(uc);
        [~, ~, info] = identifier_requete(y, Fs, index, P, 0);
        sc(i,r) = info.scores(i);
    end
    fprintf('morceau %d/%d\n', i, nb_t);
end

nqm = mean(nq);
pred_p2 = nqm * mean(p).^2;
pred_ps = nqm * mean(ps);
mes     = median(sc);
fprintf('nq = %.0f paires par extrait de %d s, s_thr = %d\n', nqm, Tq, s_thr);
fprintf('RSB (dB) |   p   |  p^2  | surv. paires | nq*p^2 | nq*surv | score mesure (med.) | mesure/(nq*surv)\n');
for r = 1:nr
    fprintf('%8g | %5.3f | %5.3f | %12.3f | %6.0f | %7.0f | %19.0f | %.2f\n', rsb_liste(r), mean(p(:,r)), mean(p(:,r))^2, ...
        mean(ps(:,r)), pred_p2(r), pred_ps(r), mes(r), mes(r) / pred_ps(r));
end
fprintf('RSB infini : score mesure / nq = %.2f (%.0f %% des paires votent sur le bon delta)\n', ...
    mes(1)/nqm, 100*mes(1)/nqm);

% RSB critique : la ou la courbe passe sous s_thr
fin = isfinite(rsb_liste);
fprintf('RSB critique (s_thr = %d) :\n', s_thr);
fprintf('  nq*p^2   : %s dB\n', rsb_crit(rsb_liste(fin), pred_p2(fin), s_thr));
fprintf('  nq*surv  : %s dB\n', rsb_crit(rsb_liste(fin), pred_ps(fin), s_thr));
fprintf('  mesure   : %s dB\n', rsb_crit(rsb_liste(fin), mes(fin), s_thr));

figure('Name','Theorie vs mesure'); semilogy(rsb_liste(fin), pred_p2(fin), 's--', rsb_liste(fin), pred_ps(fin), '^--', ...
    rsb_liste(fin), mes(fin), 'o-', 'LineWidth', 1.3); grid on; hold on;
yline(s_thr, 'k:', 's_{thr}'); set(gca, 'XDir', 'reverse');
xlabel('RSB (dB)'); ylabel('score'); legend('n_q p^2 (theorie)', 'n_q \times survie des paires', 'score mesure (mediane)', 'Location', 'southwest');
title(sprintf('Score en fonction du RSB (T_q = %d s)', Tq));

%% fonctions locales
function s = rsb_crit(rsb, val, s_thr)
% rsb decroissant, val decroissant : interpolation lineaire sur le log du score
s = 'non atteint dans la plage';
for r = 1:numel(rsb) - 1
    if val(r) >= s_thr && val(r+1) < s_thr
        a = log(val(r));  b = log(max(val(r+1), 1e-3));
        s = sprintf('%.1f', rsb(r) + (log(s_thr) - a) / (b - a) * (rsb(r+1) - rsb(r)));
        return;
    end
end
if val(end) >= s_thr, s = sprintf('< %g (score encore >= s_thr au RSB minimal)', rsb(end)); end
end
