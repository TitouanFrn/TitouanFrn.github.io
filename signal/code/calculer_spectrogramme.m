function [SdB, m_time, f_hz] = calculer_spectrogramme(x, Fs, N)
if nargin < 3, N = 1024; end
H = N / 2;
w = hann(N, 'periodic');

[X, f_hz, m_time] = spectrogram(x, w, N - H, N, Fs);

S = abs(X).^2;
SdB = 10 * log10(S + eps);
end
