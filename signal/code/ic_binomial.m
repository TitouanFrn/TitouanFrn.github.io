function [lo, hi] = ic_binomial(k, n, niveau)
% intervalle de Clopper-Pearson pour k/n 
if nargin < 3, niveau = 0.95; end
a = (1 - niveau) / 2;
if k == 0, lo = 0; else, lo = betaincinv(a, k, n - k + 1); end
if k == n, hi = 1; else, hi = betaincinv(1 - a, k + 1, n - k); end
end
