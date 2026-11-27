function [id_pred, score, info] = identifier_requete(y, Fs, index, P, s_thr)
% y : extrait deja pretraite. id_pred = -1 si le meilleur score est sous s_thr.
if nargin < 5, s_thr = 0; end
w  = P.largeur_delta;
nb = numel(index.noms);

[uq, mq] = empreinte_audio(y, Fs, P);
info = struct('scores', zeros(nb,1), 'id_best', 0, 'delta', NaN, 't0_est', NaN, ...
    'n_communes', 0, 'nq', numel(uq), 'delta_axe', [], 'compte', []);
id_pred = -1;  score = 0;
if isempty(uq), return; end

% toutes les entrees de l'index pour chaque cle de la requete
a   = double(index.debut(uq + 1));
n   = double(index.debut(uq + 2)) - a;
tot = sum(n);
info.n_communes = tot;
if tot == 0, return; end
dec = cumsum([0; n(1:end-1)]);
pos = (1:tot)' - repelem(dec, n) - 1 + repelem(a, n);

% delta = m_r - m_q
idm   = double(index.id(pos));   idm = idm(:);
delta = double(index.t(pos));    delta = delta(:) - repelem(mq(:), n);
dmin  = min(delta);
col   = delta - dmin + 1;
ncol  = max(col) + w - 1;
Hs = accumarray([idm col], 1, [nb ncol], [], 0, true);


Hw = Hs;
for s = 1:w-1
    Hw = Hw + [sparse(nb, s), Hs(:, 1:ncol-s)];
end
[sc, cmax] = max(Hw, [], 2);
sc = full(sc);

[score, id_best] = max(sc);
c = cmax(id_best);
info.scores    = sc;
info.id_best   = id_best;
info.delta     = dmin + (c - w + 1) - 1;
info.t0_est    = info.delta * P.H / Fs;
info.delta_axe = (dmin : dmin + ncol - 1)';
info.compte    = full(Hs(id_best, :))';
if score >= s_thr, id_pred = id_best; end
end
