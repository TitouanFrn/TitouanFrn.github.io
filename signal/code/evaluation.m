% index, scores, seuils (theorique et calibre), TBD/TFD avec IC, TBD selon le RSB et le debit MP3,
% cout, tableau gamma_f. Il faut un dossier de mp3 (fma_small) avec au moins nb_base + nb_abs morceaux.
% Les requetes sont tirees une seule fois et rejouees pour tous les RSB, gamma_f et seuils.
% Sauvegarde index_demo.mat et liste_morceaux.txt (utilises par les autres scripts).
clear; close all; rng(1);
dossier = 'fma_small';
nb_base = 100;  nb_abs = 100;  nq_neg = 2;
Tq_liste = [3 5 10];  Tq_ref = 5;  Tq_dur = 3;      % config de reference et config difficile
snr_liste = [20 15 10 5 0];  snr_ref = 10;  snr_dur = 0;
marge = 3;                                          % s_thr = max des scores negatifs + marge
alpha = 0.01;
[st_ff, ~] = system('ffmpeg -version');  faire_mp3 = (st_ff == 0);
faire_gamma = true;
P = parametres_defaut();

%% base, absents, index
f = dir(fullfile(dossier, '**', '*.mp3'));
chemins = fullfile({f.folder}, {f.name});
assert(numel(chemins) >= nb_base + nb_abs, 'Pas assez de morceaux dans %s', dossier);
chemins = chemins(randperm(numel(chemins)));
base = chemins(1:nb_base);  absents = chemins(nb_base+1 : nb_base+nb_abs);

sigB = cell(nb_base,1); sigA = cell(nb_abs,1); U = sigB; M1 = sigB;
for i = 1:nb_base
    [sigB{i}, Fs] = pretraitement_audio(base{i});
    [U{i}, M1{i}, M] = empreinte_audio(sigB{i}, Fs, P);
end
for i = 1:nb_abs, sigA{i} = pretraitement_audio(absents{i}); end
index = construire_index(U, M1, M, base);
s = whos('index');
fprintf('Index : %d morceaux, %d entrees, %.1f Mo\n', nb_base, index.Nu, s.bytes/2^20);
ncases = mean(cellfun(@numel, sigB)) / P.H;

%% requetes (tirees une fois par duree)
QP = cell(size(Tq_liste));  QN = QP;
for a = 1:numel(Tq_liste)
    QP{a} = tirer_requetes(sigB, 1,      Tq_liste(a), Fs);
    QN{a} = tirer_requetes(sigA, nq_neg, Tq_liste(a), Fs);
end
ar = find(Tq_liste == Tq_ref);  ad = find(Tq_liste == Tq_dur);

%% config de reference : seuils, TBD/TFD
[sp, ip, ~]          = lancer(QP{ar}, sigB, Fs, index, P, snr_ref);
[sn, ~, nq_n]        = lancer(QN{ar}, sigA, Fs, index, P, snr_ref);
vrai = QP{ar}.morceau;
cal  = mod(QN{ar}.morceau, 2) == 0;                 % calibration et test separes par morceau
s_cal  = choisir_seuil(sn(cal), 'max', marge);
s_theo = seuil_poisson(nq_n, index.Nu, M, nb_base, ncases, P.largeur_delta, alpha);
s_thr  = s_cal;

save('index_demo.mat', 'index', 'P', 's_thr', 'base', 'absents', 'Tq_ref', 'snr_ref', '-v7.3');
fid = fopen('liste_morceaux.txt', 'w');
fprintf(fid, 'BASE\n%s\nABSENTS\n%s\n', strjoin(base, newline), strjoin(absents, newline));  fclose(fid);

fprintf('Config de reference : Tq = %d s, bruit blanc %d dB\n', Tq_ref, snr_ref);
fprintf('Seuil theorique (Poisson, alpha=%.2g) = %d, seuil calibre (max neg + %d) = %d\n', alpha, s_theo, marge, s_cal);
for t = [s_theo s_cal]
    fprintf('  s_thr=%3d : TBD = %s | TFD(test) = %s\n', t, ...
            txt_taux(sum(ip == vrai & sp >= t), numel(sp)), txt_taux(sum(sn(~cal) >= t), sum(~cal)));
end
fprintf('  max neg = %d, mediane pos = %g, min pos = %d\n', max(sn), median(sp), min(sp));

%% config difficile
[spd, ipd]   = lancer(QP{ad}, sigB, Fs, index, P, snr_dur);
[snd, ~, nqd] = lancer(QN{ad}, sigA, Fs, index, P, snr_dur);
vrai_d = QP{ad}.morceau;  cal_d = mod(QN{ad}.morceau, 2) == 0;
[snd_ref, ~, ~] = lancer(QN{ad}, sigA, Fs, index, P, snr_ref);
s_cal_d  = choisir_seuil(snd_ref(cal_d), 'max', marge);          % un seul seuil par Tq
s_theo_d = seuil_poisson(nqd, index.Nu, M, nb_base, ncases, P.largeur_delta, alpha);
fprintf('Config difficile : Tq = %d s, bruit blanc %d dB\n', Tq_dur, snr_dur);
fprintf('Seuil theorique = %d, seuil calibre = %d\n', s_theo_d, s_cal_d);
for t = [s_theo_d s_cal_d]
    fprintf('  s_thr=%3d : TBD = %s | TFD(test) = %s\n', t, ...
            txt_taux(sum(ipd == vrai_d & spd >= t), numel(spd)), txt_taux(sum(snd(~cal_d) >= t), sum(~cal_d)));
end
ech = find(~(ipd == vrai_d & spd >= s_cal_d));
fprintf('Echecs au seuil calibre (%d) :\n', numel(ech));
for j = ech(:)'
    fprintf('  %s | score=%d | morceau predit=%d\n', base{j}, spd(j), ipd(j));
end

% histogrammes des scores
figure('Name','Histogrammes des scores'); tiledlayout(1,2);
nexttile; trace_hist(sp,  sn,  s_cal,   s_theo,   sprintf('T_q = %d s, RSB = %d dB', Tq_ref, snr_ref));
nexttile; trace_hist(spd, snd, s_cal_d, s_theo_d, sprintf('T_q = %d s, RSB = %d dB', Tq_dur, snr_dur));

% TBD en fonction du TFD (balayage du seuil)
figure('Name','TBD en fonction du TFD'); hold on; grid on;
for c = 1:2
    if c == 1, S_p = sp;  I_p = ip;  V = vrai;    S_n = sn;
    else,      S_p = spd; I_p = ipd; V = vrai_d;  S_n = snd; end
    seuils = 0:max([S_p; S_n]);
    tfd = arrayfun(@(t) mean(S_n >= t), seuils);
    tbd = arrayfun(@(t) mean(I_p == V & S_p >= t), seuils);
    plot(tfd, tbd, '.-');
end
xlabel('TFD'); ylabel('TBD'); title('Balayage du seuil s_{thr}');
legend(sprintf('T_q = %d s, %d dB (separation totale)', Tq_ref, snr_ref), ...
       sprintf('T_q = %d s, %d dB (config difficile)', Tq_dur, snr_dur), 'Location', 'southeast');

%% TBD selon le RSB, une courbe par Tq
TBDsnr = zeros(numel(Tq_liste), numel(snr_liste));  IClo = TBDsnr;  IChi = TBDsnr;
sthr_Tq = zeros(size(Tq_liste));
fprintf('TBD selon le RSB (bruit blanc), seuil recalibre pour chaque Tq\n');
for a = 1:numel(Tq_liste)
    [snc, ~, nqc] = lancer(QN{a}, sigA, Fs, index, P, snr_ref);
    calc = mod(QN{a}.morceau, 2) == 0;
    st = choisir_seuil(snc(calc), 'max', marge);  sthr_Tq(a) = st;
    fprintf('Tq=%2d s : s_thr=%d (theo=%d) | TFD(test) = %s | negatives a %d dB\n', Tq_liste(a), st, ...
            seuil_poisson(nqc, index.Nu, M, nb_base, ncases, P.largeur_delta, alpha), ...
            txt_taux(sum(snc(~calc) >= st), sum(~calc)), snr_ref);
    for c = 1:numel(snr_liste)
        [sc, ic] = lancer(QP{a}, sigB, Fs, index, P, snr_liste(c));
        k = sum(ic == QP{a}.morceau & sc >= st);  n = numel(sc);
        TBDsnr(a,c) = k/n;  [IClo(a,c), IChi(a,c)] = ic_binomial(k, n);
        fprintf('   RSB = %2d dB : TBD = %s\n', snr_liste(c), txt_taux(k, n));
    end
end
save('index_demo.mat', 'sthr_Tq', 'Tq_liste', '-append');
figure('Name','TBD vs RSB'); hold on; grid on;
for a = 1:numel(Tq_liste)
    errorbar(snr_liste, TBDsnr(a,:), TBDsnr(a,:) - IClo(a,:), IChi(a,:) - TBDsnr(a,:), 'o-');
end
set(gca,'XDir','reverse'); ylim([0 1.02]);
xlabel('RSB (dB)'); ylabel('TBD (IC 95 %)'); legend(arrayfun(@(t) sprintf('T_q = %d s',t), Tq_liste, 'UniformOutput', false), 'Location', 'southwest');

%% TBD selon le debit MP3
if faire_mp3
    debits = [128 64 32];  Tq_mp3 = [Tq_dur Tq_ref];
    TBDmp3 = zeros(numel(Tq_mp3), numel(debits));  MPlo = TBDmp3;  MPhi = TBDmp3;
    fprintf('TBD selon le debit MP3\n');
    for a = 1:numel(Tq_mp3)
        at = find(Tq_liste == Tq_mp3(a));
        t0 = zeros(nb_base,1);                       % memes positions pour tous les debits
        for i = 1:nb_base, t0(i) = rand * (numel(sigB{i})/Fs - Tq_mp3(a)); end
        for d = 1:numel(debits)
            ok = 0;  scm = zeros(nb_base,1);
            for i = 1:nb_base
                [id, scm(i)] = identifier_requete(extrait_mp3(base{i}, t0(i), Tq_mp3(a), debits(d)), Fs, index, P, sthr_Tq(at));
                ok = ok + (id == i);
            end
            TBDmp3(a,d) = ok/nb_base;  [MPlo(a,d), MPhi(a,d)] = ic_binomial(ok, nb_base);
            fprintf('Tq=%d s, %3d kbit/s (s_thr=%d) : TBD = %s | score median = %g\n', Tq_mp3(a), debits(d), sthr_Tq(at), txt_taux(ok, nb_base), median(scm));
        end
    end
    figure('Name','TBD vs debit MP3'); hold on; grid on;
    for a = 1:numel(Tq_mp3)
        errorbar(debits, TBDmp3(a,:), TBDmp3(a,:) - MPlo(a,:), MPhi(a,:) - TBDmp3(a,:), 'o-');
    end
    set(gca,'XScale','log'); xticks(sort(debits)); ylim([min(0.9, min(MPlo(:)) - 0.02) 1.01]);
    xlabel('debit (kbit/s)'); ylabel('TBD (IC 95 %)');
    legend(arrayfun(@(t) sprintf('T_q = %d s',t), Tq_mp3, 'UniformOutput', false), 'Location', 'southwest');
else
    fprintf('MP3 saute : ffmpeg introuvable\n');
end

%% cout : temps de requete et taille de l'index selon le nombre de morceaux
tailles = round(linspace(10, nb_base, 5));  tq = zeros(size(tailles)); mo = tq;
for j = 1:numel(tailles)
    id_ = construire_index(U(1:tailles(j)), M1(1:tailles(j)), M, base(1:tailles(j)));
    s = whos('id_'); mo(j) = s.bytes/2^20;
    q = sigB{1}(1:Tq_ref*Fs);  tic;
    for r = 1:10, identifier_requete(q, Fs, id_, P, s_thr); end
    tq(j) = toc/10;
end
figure('Name','Cout'); yyaxis left; plot(tailles, tq*1e3, 'o-'); ylabel('temps de requete (ms)');
yyaxis right; plot(tailles, mo, 's-'); ylabel('taille de l''index (Mo)'); xlabel('nb de morceaux'); grid on;

yyaxis left;  ylim([0 max(10, 1.2*max(tq*1e3))]);
yyaxis right; ylim([0 1.1*max(mo)]);

%% tableau gamma_f
if faire_gamma
    fprintf('Tableau gamma_f (Tq=%d s, %d dB)\n', Tq_ref, snr_ref);
    fprintf('gamma_f |      M |     Nu | parasites nq*Nu/M | s_thr | identif. sans seuil | TBD (avec seuil) | TFD(test)\n');
    for g = [1 2 4 8]
        Pg = P; Pg.gamma_f = g;  Ug = U; Mg = M1;
        for i = 1:nb_base, [Ug{i}, Mg{i}, Mgg] = empreinte_audio(sigB{i}, Fs, Pg); end
        ig = construire_index(Ug, Mg, Mgg, base);
        [sg, igd, nqm] = lancer(QP{ar}, sigB, Fs, ig, Pg, snr_ref);
        [sng, ~, ~]    = lancer(QN{ar}, sigA, Fs, ig, Pg, snr_ref);
        sg_thr = choisir_seuil(sng(cal), 'max', marge);                % un seuil par gamma_f
        fprintf('%7d | %6.3g | %6d | %17.1f | %5d | %s | %s | %s\n', g, Mgg, ig.Nu, nqm*ig.Nu/Mgg, sg_thr, ...
                txt_taux(sum(igd == vrai), numel(sg)), txt_taux(sum(igd == vrai & sg >= sg_thr), numel(sg)), ...
                txt_taux(sum(sng(~cal) >= sg_thr), sum(~cal)));
    end
end

%% fonctions locales
function Q = tirer_requetes(sigs, nrep, Tq, Fs)
% nrep positions au hasard par signal + un bruit blanc unitaire par requete
n = numel(sigs)*nrep;  Q.L = round(Tq*Fs);  Q.morceau = zeros(n,1);  Q.n0 = zeros(n,1);  Q.b = cell(n,1);  k = 0;
for i = 1:numel(sigs)
    for r = 1:nrep
        k = k + 1;  Q.morceau(k) = i;
        Q.n0(k) = randi(numel(sigs{i}) - Q.L + 1);
        Q.b{k}  = randn(Q.L, 1);
    end
end
end

function [score, id_best, nq_moy] = lancer(Q, sigs, Fs, index, P, snr)
% rejoue les requetes avec du bruit blanc au RSB voulu (Px calculee sur l'extrait), sans seuil
n = numel(Q.n0);  score = zeros(n,1);  id_best = zeros(n,1);  nqs = zeros(n,1);
for k = 1:n
    q = sigs{Q.morceau(k)}(Q.n0(k) : Q.n0(k) + Q.L - 1);
    b = Q.b{k} * sqrt(mean(q.^2) / (10^(snr/10) * mean(Q.b{k}.^2)));
    [~, score(k), info] = identifier_requete(q + b, Fs, index, P, 0);
    id_best(k) = info.id_best;  nqs(k) = info.nq;
end
nq_moy = mean(nqs);
end

function trace_hist(sp, sn, s_thr, s_theo, titre)
bins = unique(round(logspace(0, log10(max([sp; sn]) + 2), 30)));
histogram(sp+1, bins); hold on; histogram(sn+1, bins); set(gca,'XScale','log'); grid on;
xline(s_thr+1, 'k--', 's_{cal}'); xline(s_theo+1, 'r:', 's_{theo}');
xlabel('score + 1 (pic des \delta ; +1 pour afficher les scores nuls)'); ylabel('nb de requetes');
legend('positives','negatives'); title(titre);
end
