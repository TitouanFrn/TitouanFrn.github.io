% question 3 : rho et p selon le voisinage (dk,dm) et la densite visee
% rho_vis = Inf : pas de quota, rho ne depend que du voisinage
clear; close all; rng(1);
N = 1024; snr_dB = 10; n_tirages = 3; nb_morc = 10;    
if exist('fma_small', 'dir')
    f = dir(fullfile('fma_small', '**', '*.mp3'));
    ch = fullfile({f.folder}, {f.name});  ch = ch(randperm(numel(ch)));
    liste = ch(1:min(nb_morc, numel(ch)));
else
    liste = {'morceau.mp3'};
end
voisinages = [3 2; 3 3; 5 3; 7 4; 10 6];      % [dk dm]
rho_vis    = [15 20 30 40 60 Inf];

nV = size(voisinages,1); nR = numel(rho_vis);
rho = zeros(nV,nR); p = zeros(nV,nR);
for f = 1:numel(liste)
    fprintf('morceau %d/%d\n', f, numel(liste));
    [x, Fs] = pretraitement_audio(liste{f});
    S0 = calculer_spectrogramme(x, Fs, N);
    Sb = cell(1, n_tirages);
    for t = 1:n_tirages
        b = randn(size(x));  b = b*sqrt(mean(x.^2)/(10^(snr_dB/10)*mean(b.^2)));
        Sb{t} = calculer_spectrogramme(x + b, Fs, N);
    end
    for i = 1:nV
        for j = 1:nR
            [k0, m0] = extraire_constellation(S0, Fs, N, voisinages(i,1), voisinages(i,2), rho_vis(j));
            rho(i,j) = rho(i,j) + numel(k0)/(numel(x)/Fs)/numel(liste);
            for t = 1:n_tirages
                [k, m] = extraire_constellation(Sb{t}, Fs, N, voisinages(i,1), voisinages(i,2), rho_vis(j));
                p(i,j) = p(i,j) + nnz(ismember([m0 k0], [m k], 'rows'))/numel(k0)/n_tirages/numel(liste);
            end
        end
    end
end

fprintf('dk dm | rho_vis |  rho |    p  | rho*p^2\n');
for i = 1:nV
    for j = 1:nR
        fprintf('%2d %2d | %7g | %4.1f | %5.3f | %6.2f\n', voisinages(i,:), rho_vis(j), rho(i,j), p(i,j), rho(i,j)*p(i,j)^2);
    end
end

noms = arrayfun(@(i) sprintf('\\pm%d canaux, \\pm%d trames', voisinages(i,:)), 1:nV, 'UniformOutput', false);
figure('Name','Q3'); tiledlayout(1,3);
nexttile; plot(1:nV, rho(:,end), 'o-'); grid on; xticks(1:nV); xticklabels(noms); xtickangle(30);
ylabel('\rho (pics/s), sans quota'); title('\rho en fonction du voisinage');
nexttile; hold on; grid on;
for i = 1:nV, plot(rho(i,:), p(i,:), 'o-'); end
xlabel('\rho (pics/s)'); ylabel('p (bruit 10 dB)'); legend(noms); title('p en fonction de \rho');
nexttile; hold on; grid on;
for i = 1:nV, plot(rho(i,:), rho(i,:).*p(i,:).^2, 'o-'); end
xlabel('\rho (pics/s)'); ylabel('\rho p^2'); title('Critere \rho p^2');
