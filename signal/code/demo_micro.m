% demo au micro, 2 distances. Enregistre Tq s, identifie le morceau et affiche
% spectrogramme, constellation et histogramme des delta.
clear; close all;
load('index_demo.mat', 'index', 'P', 's_thr');
Tq = 8;  Fs_mic = 44100;  Fs = 8000;
distances = {'proche (~20 cm du haut-parleur)', 'loin (~2 m)'};
nd = numel(distances);  res = cell(nd, 4);

for d = 1:nd
    input(sprintf('[%d/%d] source a la distance : %s  Entree pour demarrer ', d, nd, distances{d}), 's');
    rec = audiorecorder(Fs_mic, 16, 1);
    fprintf('Enregistrement de %d s, lance la musique\n', Tq);
    recordblocking(rec, Tq);
    y_mic = getaudiodata(rec);
    audiowrite(sprintf('micro_%d.wav', d), y_mic, Fs_mic);
    if max(abs(y_mic)) < 0.02, warning('Niveau tres faible : micro coupe ou musique trop basse ?'); end
    y = resample(y_mic, Fs, Fs_mic);

    [id, score, info] = identifier_requete(y, Fs, index, P, s_thr);
    if id > 0
        nom = index.noms{id};
        fprintf('Reconnu : %s | score = %d | position estimee = %.1f s\n', nom, score, info.t0_est);
    else
        nom = '(inconnu)';
        if info.id_best > 0, meilleur = index.noms{info.id_best}; else, meilleur = '(aucune cle commune)'; end
        fprintf('Inconnu : score %d < seuil %d (meilleur candidat : %s)\n', score, s_thr, meilleur);
    end
    res(d,:) = {distances{d}, nom, score, info.t0_est};

    [SdB, m_time, f_hz] = calculer_spectrogramme(y, Fs, P.N);
    [pk, pm] = extraire_constellation(SdB, Fs, P.N, P.dk, P.dm, P.rho);
    figure('Name', ['Demo - ' distances{d}], 'Position', [100 100 1100 800]); tiledlayout(3, 1);
    nexttile; imagesc(m_time, f_hz, SdB); axis xy; colormap jet; colorbar;
    title(['Spectrogramme de la requete - ' distances{d}]); ylabel('Frequence (Hz)');
    nexttile; imagesc(m_time, f_hz, SdB); axis xy; hold on;
    plot(m_time(pm), f_hz(pk), 'wo', 'MarkerFaceColor', 'k', 'MarkerSize', 4);
    title('Carte de constellation'); ylabel('Frequence (Hz)');
    nexttile; if ~isempty(info.compte), bar(info.delta_axe, info.compte, 1); end, grid on;
    title(sprintf('Histogramme des \\delta du morceau le plus vote (score = %d, seuil = %d)', score, s_thr));
    xlabel('\delta = m_r - m_q (trames)'); ylabel('votes');
end

fprintf('Bilan micro (Tq = %d s, s_thr = %d)\n', Tq, s_thr);
for d = 1:nd
    fprintf('%-34s -> %s (score %d, t0 = %.1f s)\n', res{d,1}, res{d,2}, res{d,3}, res{d,4});
end
