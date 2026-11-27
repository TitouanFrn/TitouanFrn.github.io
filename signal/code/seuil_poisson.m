function s_thr = seuil_poisson(nq, Nu, M, nb, ncases, w, alpha)
% seuil theorique : proba <= alpha qu'un mauvais morceau atteigne s_thr
% on suppose les cles uniformes, donc c'est un minimum (les vraies cles ne le sont pas)
if nargin < 7, alpha = 0.01; end
lambda = w * (nq * (Nu/nb) / M) / ncases;
s_thr = 1;
while nb * ncases * gammainc(lambda, s_thr, 'lower') > alpha && s_thr < 1e5
    s_thr = s_thr + 1;
end
end
