function y = extrait_mp3(fichier, t0, Tq, debit_kbps)
% extrait de Tq s a partir de t0, passe en mp3 avec ffmpeg
tmp = [tempname '.mp3'];
cmd = sprintf('ffmpeg -loglevel error -y -ss %.3f -t %.3f -i "%s" -ac 1 -b:a %dk "%s"', ...
              t0, Tq, fichier, debit_kbps, tmp);
[st, msg] = system(cmd);
if st ~= 0, error('ffmpeg a echoue : %s', msg); end
y = pretraitement_audio(tmp);
delete(tmp);
end
