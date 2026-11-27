function [u, m1, M, pics_k, pics_m] = empreinte_audio(x, Fs, P)
% spectrogramme -> pics -> paires 
if nargin < 3, P = parametres_defaut(); end
SdB = calculer_spectrogramme(x, Fs, P.N);
[pics_k, pics_m] = extraire_constellation(SdB, Fs, P.N, P.dk, P.dm, P.rho);
[u, m1, M] = extraire_paires(pics_k, pics_m, P.F, P.gamma_f);
end
