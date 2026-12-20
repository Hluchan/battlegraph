classdef Game < handle
    properties (SetAccess = private)
        Players (1,:) Player = Player.empty(1, 0)
        NormalMap                       % StandardMap / RandomMap
        Map                             % aktuálna mapa (normálna alebo deathmatch)
        DeathmatchFolder (1,1) string
        Phase (1,1) string = "normal"   % "normal" | "deathmatch" | "over"
        CurrentIndex (1,1) double = 1
        MissCount (1,1) double = 0
        Winner = []
        Log = struct([])
        MaxHP (1,1) double = 3
    end

    methods
        function obj = Game(players, normalMap, deathmatchFolder, maxHP)
            if isempty(dir(fullfile(deathmatchFolder, "*.json")))
                error("Game:noDeathmatch", "V priečinku %s nie je žiadna deathmatch mapa.", deathmatchFolder);
            end
            obj.Players = players;
            obj.NormalMap = normalMap;
            obj.DeathmatchFolder = deathmatchFolder;
            if nargin > 3
                obj.MaxHP = maxHP;
            end
        end

        function start(obj)
            for p = obj.Players
                p.HP = obj.MaxHP;
            end
            obj.Map = obj.NormalMap;
            obj.Map.placePlayers(obj.Players, 0);
            obj.Phase = "normal";
            obj.MissCount = 0;
            obj.Winner = [];
            obj.Log = struct([]);
            obj.CurrentIndex = randi(2);
            if obj.MaxHP == 1
                obj.startDeathmatch();     % 1 : 1 hneď od začiatku
            end
        end

        function p = currentPlayer(obj)
            p = obj.Players(obj.CurrentIndex);
        end

        function p = opponent(obj)
            p = obj.Players(3 - obj.CurrentIndex);
        end

        function d = shotDirection(obj)
            % +1 = strela letí doprava, -1 = doľava (vždy k súperovi)
            d = sign(obj.opponent().X - obj.currentPlayer().X);
            if d == 0
                d = 1;
            end
        end

        function [dx, dy] = offset(obj, x, y)
            % bod (x, y) v súradniciach strely hráča na ťahu
            s = obj.currentPlayer();
            dx = obj.shotDirection() * (x - s.X);
            dy = y - s.Y;
        end

        function [dx, dy] = opponentOffset(obj)
            t = obj.opponent();
            [dx, dy] = obj.offset(t.X, t.Y);
        end

        function shot = preview(obj, expr)
            % dráha bez vyhodnotenia ťahu (náhľad v GUI)
            shot = obj.prepareShot(expr);
        end

        function [shot, event] = fire(obj, expr)
            % event: "relocate" | "deathmatch" | "closer" | "gameover" | "none"
            if obj.Phase == "over"
                error("Game:over", "Hra už skončila.");
            end
            shooter = obj.currentPlayer();
            phaseBefore = obj.Phase;
            shot = obj.prepareShot(expr);   % zlý výraz -> chyba, ťah sa nespotrebuje

            if isa(shot.Target, "Player")
                result = "hit";
                event = obj.resolveHit(shooter, shot.Target);
            else
                if isa(shot.Target, "Obstacle")
                    result = "obstacle";
                else
                    result = "miss";
                end
                event = obj.resolveMiss();
            end

            entry = struct("Player", shooter.Name, "Expression", shot.Expression, ...
                "Result", result, "Phase", phaseBefore, "Length", Game.pathLength(shot));
            if isempty(obj.Log)
                obj.Log = entry;
            else
                obj.Log(end+1) = entry;
            end

            if obj.Phase ~= "over"
                obj.CurrentIndex = 3 - obj.CurrentIndex;
            end
        end
    end

    methods (Access = private)
        function shot = prepareShot(obj, expr)
            shot = Shot(expr);
            shot.computePath(obj.currentPlayer(), obj.shotDirection(), ...
                obj.Map.Obstacles, obj.Players, obj.Map.XLim, obj.Map.YLim);
        end

        function event = resolveHit(obj, shooter, target)
            target.takeHit();
            if ~target.IsAlive
                obj.Phase = "over";
                obj.Winner = shooter;
                event = "gameover";
            elseif all([obj.Players.HP] == 1)
                obj.startDeathmatch();
                event = "deathmatch";
            else
                obj.Map.relocate(target, obj.Players);
                event = "relocate";
            end
        end

        function event = resolveMiss(obj)
            if obj.Phase == "deathmatch"
                obj.MissCount = obj.MissCount + 1;
                obj.Map.placePlayers(obj.Players, obj.MissCount);
                event = "closer";
            else
                event = "none";
            end
        end

        function startDeathmatch(obj)
            files = dir(fullfile(obj.DeathmatchFolder, "*.json"));
            f = files(randi(numel(files)));
            obj.Map = DeathmatchMap(fullfile(f.folder, f.name));
            obj.Phase = "deathmatch";
            obj.MissCount = 0;
            obj.Map.placePlayers(obj.Players, 0);
        end
    end

    methods (Static, Access = private)
        function L = pathLength(shot)
            L = sum(hypot(diff(shot.XPath), diff(shot.YPath)));
        end
    end
end
