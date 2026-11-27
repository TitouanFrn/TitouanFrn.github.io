function [pics_k, pics_m] = extraire_constellation(SdB, Fs, N, dk, dm, pics_par_sec_cible, marge_dB)
% maxima locaux, seuil par bande (mediane + marge), nombre fixe de pics par bande et par seconde
if nargin < 4 || isempty(dk), dk = 3; end
if nargin < 5 || isempty(dm), dm = 2; end
if nargin < 6 || isempty(pics_par_sec_cible), pics_par_sec_cible = 30; end
if nargin < 7 || isempty(marge_dB), marge_dB = 0; end

H = N / 2;

V = ones(2*dk + 1, 2*dm + 1);
Smax = ordfilt2(SdB, numel(V), V, 'symmetric');
estMaxLocal = (SdB == Smax);

% 6 bandes geometriques entre 200 et 4000 Hz
nb_bandes = 6;
f_edges = 200 * (4000/200).^( (0:nb_bandes)/nb_bandes );
k_edges = round(f_edges * N / Fs) + 1;
k_edges(end) = min(k_edges(end), size(SdB, 1));

fps = Fs / H;
nb_trames = size(SdB, 2);
sec_de_trame = floor(((1:nb_trames) - 1) / fps);
q_par_sec = pics_par_sec_cible / nb_bandes;

pics_k = [];
pics_m = [];

for b = 1:nb_bandes
    k1 = k_edges(b);
    k2 = k_edges(b+1) - 1;
    if b == nb_bandes, k2 = k_edges(b+1); end

    sous_SdB = SdB(k1:k2, :);
    tau = median(sous_SdB(:)) + marge_dB;

    estPic = estMaxLocal(k1:k2, :) & (sous_SdB >= tau);
    [kb_loc, mb_loc] = find(estPic);
    if isempty(kb_loc), continue; end

    amplitudes = sous_SdB(sub2ind(size(sous_SdB), kb_loc, mb_loc));
    sec = sec_de_trame(mb_loc);
    sec = sec(:);

    % on garde les q plus forts de chaque seconde
    for s = unique(sec)'
        idx = find(sec == s);
        duree = nnz(sec_de_trame == s) / fps;   % la derniere seconde peut etre incomplete
        q = max(1, round(q_par_sec * duree));

        [~, ordre] = sort(amplitudes(idx), 'descend');
        garde = idx(ordre(1:min(q, numel(ordre))));

        pics_k = [pics_k; kb_loc(garde) + k1 - 1];
        pics_m = [pics_m; mb_loc(garde)];
    end
end
end
