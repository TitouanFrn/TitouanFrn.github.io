function [x, Fs] = pretraitement_audio(fichier_path)
% lecture, mono, 8 kHz
Fs = 8000;

[x_raw, Fs0] = audioread(fichier_path);
if size(x_raw, 2) > 1
    x_raw = mean(x_raw, 2);
end

x = resample(x_raw, Fs, Fs0);   % resample filtre deja avant de decimer
end
