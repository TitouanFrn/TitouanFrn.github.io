function P = parametres_defaut()
% parametres utilises a la fois pour l'indexation et l'identification
P.N        = 1024;      % fenetre de Hann
P.H        = P.N/2;     % avance entre trames (64 ms a 8 kHz)
P.dk       = 3;         % voisinage en frequence (+-3 canaux), choisi avec balayage_q3
P.dm       = 2;         % voisinage en temps (+-2 trames)
P.rho      = 30;        % pics/s
P.F        = 10;        % cibles par ancre
P.gamma_f  = 2;         % canaux par classe de frequence
P.largeur_delta = 2;    % largeur de la fenetre de vote sur delta
end
