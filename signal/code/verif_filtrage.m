% question 2 : Sy,dB - Sx,dB ne depend pas de la trame m
clear; close all;
N = 1024;
[x, Fs] = pretraitement_audio('morceau.mp3');

[b, a] = butter(4, [300 3400]/(Fs/2), 'bandpass');
y = filter(b, a, x);

[SX, ~, f_hz] = calculer_spectrogramme(x, Fs, N);
SY            = calculer_spectrogramme(y, Fs, N);
D    = SY - SX;
g_th = 20*log10(abs(freqz(b, a, f_hz, Fs)));

figure('Name','Q2 : Sy,dB - Sx,dB'); hold on; grid on;
trames = round(linspace(20, size(D,2)-20, 6));
for m = trames, plot(f_hz, D(:,m), 'Color', [0.6 0.6 0.95]); end
plot(f_hz, g_th, 'k', 'LineWidth', 2);
xlabel('Frequence (Hz)'); ylabel('S_{y,dB} - S_{x,dB} (dB)'); ylim([-60 10]);
legend([repmat({''}, 1, numel(trames)-1), {'6 trames'}, {'gabarit 20log_{10}|H(f)|'}]);
title('Le filtrage ajoute un biais g(k) independant de la trame');

% ca marche en bande passante mais pas dans la bande attenuee (fuite de la fenetre)
bp = f_hz >= 500 & f_hz <= 3000;
fprintf('500-3000 Hz : ecart-type entre trames = %.2f dB, ecart median a g_th = %.2f dB\n', ...
    mean(std(D(bp,:), 0, 2)), median(abs(D(bp,:) - g_th(bp)), 'all'));
ba = f_hz <= 100;
fprintf('< 100 Hz : ecart median a g_th = %.2f dB\n', median(abs(D(ba,:) - g_th(ba)), 'all'));
