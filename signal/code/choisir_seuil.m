function s_thr = choisir_seuil(scores_neg, methode, param)
% seuil calibre sur les scores des requetes negatives
%   'max'   : max + marge (param, 3 par defaut)
%   'gauss' : moyenne + k * ecart-type (k = param, 6 par defaut)
if nargin < 2, methode = 'max'; end
switch methode
    case 'max'
        if nargin < 3, param = 3; end
        s_thr = max(scores_neg) + param;
    case 'gauss'
        if nargin < 3, param = 6; end
        s_thr = mean(scores_neg) + param * std(scores_neg);
    otherwise
        error('methode inconnue : %s', methode);
end
end
