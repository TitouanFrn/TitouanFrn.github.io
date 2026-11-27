function index = construire_index(U, M1, M, noms)
% index inverse : cle -> (id morceau, instant d'ancre)
% toutes les entrees sont triees par cle, debut(c+1) donne la position de la premiere entree de la cle c
nb  = numel(U);
cle = vertcat(U{:});
t   = vertcat(M1{:});
id  = repelem((1:nb)', cellfun(@numel, U(:)));
cle = cle(:);  t = t(:);  id = id(:);

[cle, o] = sort(cle);
id = id(o);  t = t(o);

cnt   = accumarray(cle + 1, 1, [M 1]);
debut = uint32([1; 1 + cumsum(cnt)]);

index.id    = uint32(id);
index.t     = int32(t);
index.debut = debut;
index.M     = M;
index.Nu    = numel(cle);
index.noms  = noms(:);
end
