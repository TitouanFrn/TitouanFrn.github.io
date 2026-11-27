function s = txt_taux(k, n)
% taux k/n avec son IC a 95 %, en texte
[lo, hi] = ic_binomial(k, n);
s = sprintf('%.3f [%.3f ; %.3f] (%d/%d)', k/n, lo, hi, k, n);
end
