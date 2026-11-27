clc; clear; close all;

nom_fichier = 'morceau.mp3';
if exist(nom_fichier, 'file') ~= 2
    error('Le fichier audio "%s" n''a pas été trouvé dans le dossier courant.', nom_fichier);
end

[x, Fs] = pretraitement_audio(nom_fichier);

N = 1024;
[SdB, m_time, f_hz] = calculer_spectrogramme(x, Fs, N);

P = parametres_defaut();
[pics_k, pics_m] = extraire_constellation(SdB, Fs, N, P.dk, P.dm, P.rho);
keys = extraire_paires(pics_k, pics_m, P.F, P.gamma_f);

duree_sec = max(m_time);
fprintf('Fs = %d Hz, %d échantillons\n', Fs, length(x));
fprintf('%d pics, %.2f pics/s, %d clés\n', length(pics_k), length(pics_k) / duree_sec, length(keys));

% répartition des pics sur les 6 bandes
f_edges = 200 * (4000/200).^( (0:6)/6 );
k_edges = round(f_edges * N / Fs) + 1;
for b = 1:6
    nb_b = sum(pics_k >= k_edges(b) & pics_k < k_edges(b+1) + (b==6));
    fprintf('Bande %d [%4.0f - %4.0f Hz] : %3d pics (%.1f %%)\n', ...
        b, f_edges(b), f_edges(b+1), nb_b, 100 * nb_b / length(pics_k));
end

figure('Name', 'Chaîne d''extraction d''empreintes (Étapes 1 à 3)', ...
    'Position', [100, 100, 1200, 800]);
t = tiledlayout(3, 1, 'TileSpacing', 'compact', 'Padding', 'compact');

nexttile;
periodogram(x, [], [], Fs);
title('1. Prétraitement : Périodogramme du signal (Filtre anti-repliement passe-bas à 4 kHz)');
grid on;

nexttile;
imagesc(m_time, f_hz, SdB);
axis xy; colormap jet; colorbar;
title('2. Spectrogramme S_{dB}[m,k] (N = 1024, Fenêtre de Hann, F_s = 8 kHz)');
xlabel('Temps (s)'); ylabel('Fréquence (Hz)');

nexttile;
imagesc(m_time, f_hz, SdB); axis xy; colormap jet; colorbar; hold on;
plot(m_time(pics_m), f_hz(pics_k), 'bv', 'MarkerSize', 5, 'MarkerFaceColor', 'b');
title('3. Carte de Constellation : maxima locaux d''énergie (triangles bleus)');
xlabel('Temps (s)'); ylabel('Fréquence (Hz)');
