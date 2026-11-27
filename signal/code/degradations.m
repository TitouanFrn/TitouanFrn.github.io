% brouhaha, passe-bande 300-3400 Hz, reverberation (T60 = 0,3 et 1 s), chaine combinee
% TBD et TFD pour chaque degradation (negatives degradees pareil). Le micro est dans demo_micro.m
% il faut index_demo.mat (evaluation.m)
clear; close all; rng(2);
load('index_demo.mat', 'index', 'P', 's_thr', 'base', 'absents', 'Tq_ref');
Tq = Tq_ref;  nq_neg = 2;  nb = numel(base);  na = numel(absents);
sigB = cell(nb,1);  sigA = cell(na,1);
for i = 1:nb, [sigB{i}, Fs] = pretraitement_audio(base{i}); end
for i = 1:na, sigA{i} = pretraitement_audio(absents{i}); end
L = round(Tq*Fs);

%% requetes fixes
morN = repelem((1:na)', nq_neg);
n0P = arrayfun(@(i) randi(numel(sigB{i}) - L + 1), (1:nb)');
n0N = arrayfun(@(i) randi(numel(sigA{i}) - L + 1), morN);
nN  = numel(morN);
WP = randn(L, nb);  WN = randn(L, nN);                     % bruits blancs
BP = zeros(L, nb);  BN = zeros(L, nN);                     % brouhaha : somme de 6 autres morceaux absents
for k = 1:nb, BP(:,k) = brouhaha(sigA, L, [],       6); end
for k = 1:nN, BN(:,k) = brouhaha(sigA, L, morN(k),  6); end
[b_bp, a_bp] = butter(4, [300 3400]/(Fs/2), 'bandpass');
h03 = rir(0.3, Fs);  h10 = rir(1.0, Fs);

%% liste des degradations
deg = struct('nom', {}, 'bp', {}, 'T60', {}, 'bruit', {}, 'rsb', {});
deg(end+1) = struct('nom', 'Bruit blanc 10 dB (reference)', 'bp', false, 'T60', 0,   'bruit', 'blanc',    'rsb', 10);
deg(end+1) = struct('nom', 'Bruit blanc 0 dB',              'bp', false, 'T60', 0,   'bruit', 'blanc',    'rsb', 0);
deg(end+1) = struct('nom', 'Brouhaha 10 dB',                'bp', false, 'T60', 0,   'bruit', 'brouhaha', 'rsb', 10);
deg(end+1) = struct('nom', 'Brouhaha 5 dB',                 'bp', false, 'T60', 0,   'bruit', 'brouhaha', 'rsb', 5);
deg(end+1) = struct('nom', 'Brouhaha 0 dB',                 'bp', false, 'T60', 0,   'bruit', 'brouhaha', 'rsb', 0);
deg(end+1) = struct('nom', 'Passe-bande 300-3400 Hz',       'bp', true,  'T60', 0,   'bruit', '',         'rsb', 0);
deg(end+1) = struct('nom', 'Reverberation T60 = 0,3 s',     'bp', false, 'T60', 0.3, 'bruit', '',         'rsb', 0);
deg(end+1) = struct('nom', 'Reverberation T60 = 1 s',       'bp', false, 'T60', 1.0, 'bruit', '',         'rsb', 0);
deg(end+1) = struct('nom', 'Chaine : bp + T60 0,3 s + brouhaha 10 dB', 'bp', true, 'T60', 0.3, 'bruit', 'brouhaha', 'rsb', 10);
nd = numel(deg);
calN = mod(morN, 2) == 1;                                  % negatives de test

TBD = zeros(nd,1);  TBDlo = TBD;  TBDhi = TBD;  TFDtxt = cell(nd,1);  med_pos = TBD;  max_neg = TBD;
fprintf('Tq = %d s, s_thr = %d, %d positives, %d negatives de test\n', Tq, s_thr, nb, sum(calN));
for d = 1:nd
    sp = zeros(nb,1);  ip = zeros(nb,1);  sn = zeros(nN,1);
    for k = 1:nb
        q = sigB{k}(n0P(k) : n0P(k)+L-1);
        [~, sp(k), info] = identifier_requete(degrader(q, deg(d), b_bp, a_bp, h03, h10, WP(:,k), BP(:,k)), Fs, index, P, 0);
        ip(k) = info.id_best;
    end
    for k = find(calN)'
        q = sigA{morN(k)}(n0N(k) : n0N(k)+L-1);
        [~, sn(k)] = identifier_requete(degrader(q, deg(d), b_bp, a_bp, h03, h10, WN(:,k), BN(:,k)), Fs, index, P, 0);
    end
    ok = sum(ip == (1:nb)' & sp >= s_thr);
    TBD(d) = ok/nb;  [TBDlo(d), TBDhi(d)] = ic_binomial(ok, nb);
    TFDtxt{d} = txt_taux(sum(sn(calN) >= s_thr), sum(calN));
    med_pos(d) = median(sp);  max_neg(d) = max(sn(calN));
    fprintf('%-42s | TBD = %s | TFD = %s | med pos = %g, max neg = %d\n', deg(d).nom, txt_taux(ok, nb), TFDtxt{d}, med_pos(d), max_neg(d));
end

figure('Name','TBD par degradation'); hold on; grid on;
bar(TBD); errorbar(1:nd, TBD, TBD - TBDlo, TBDhi - TBD, 'k.', 'LineWidth', 1.2);
xticks(1:nd); xticklabels({deg.nom}); xtickangle(30); ylim([0 1.05]); ylabel('TBD (IC 95 %)');
title(sprintf('Degradations (T_q = %d s, s_{thr} = %d)', Tq, s_thr));

%% fonctions locales
function y = degrader(q, d, b_bp, a_bp, h03, h10, w, bab)
% passe-bande, puis reverberation, puis bruit (RSB calcule sur l'extrait filtre)
y = q;
if d.bp, y = filter(b_bp, a_bp, y); end
if d.T60 > 0
    if d.T60 < 0.5, h = h03; else, h = h10; end
    y = filter(h, 1, y);
end
switch d.bruit
    case 'blanc',    bruit = w;
    case 'brouhaha', bruit = bab;
    otherwise,       return;
end
y = y + bruit * sqrt(mean(y.^2) / (10^(d.rsb/10) * mean(bruit.^2)));
end

function b = brouhaha(sigA, L, exclu, K)
% somme de K segments d'autres morceaux absents (bruit colore, non stationnaire)
cand = setdiff(1:numel(sigA), exclu);
ch = cand(randperm(numel(cand), K));
b = zeros(L, 1);
for j = ch
    s = sigA{j};  n0 = randi(numel(s) - L + 1);  seg = s(n0 : n0+L-1);
    b = b + seg / sqrt(mean(seg.^2) + eps);
end
end

function h = rir(T60, Fs)
% reponse de salle synthetique : chemin direct + queue exponentielle (-60 dB en T60 s)
n = round(T60*Fs);  t = (0:n-1)' / Fs;
queue = randn(n, 1) .* 10.^(-3*t/T60);
h = queue / sqrt(sum(queue.^2));
h(1) = h(1) + 1;
end
