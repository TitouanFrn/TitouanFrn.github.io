function lancer_tests(liste)
% lance les scripts un par un et sauvegarde la console et les figures dans sorties/
%   lancer_tests({'demo_constellation','verif_filtrage','test_jouet'})
if ~exist('sorties', 'dir'), mkdir('sorties'); end
for i = 1:numel(liste)
    nom = liste{i};
    fprintf('%s\n', nom);
    fich = fullfile('sorties', [nom '.txt']);
    if exist(fich, 'file'), delete(fich); end
    try
        evalin('base', sprintf('diary(''%s''); %s; diary off', fich, nom));
    catch err
        diary off;
        fprintf('ERREUR dans %s : %s\n', nom, err.message);
        fid = fopen(fich, 'a');  fprintf(fid, 'ERREUR : %s\n', getReport(err, 'basic'));  fclose(fid);
    end
    figs = findall(0, 'type', 'figure');
    for k = 1:numel(figs)
        saveas(figs(k), fullfile('sorties', sprintf('%s_fig%d.png', nom, k)));
    end
    close all;
end
fprintf('termine\n');
end
