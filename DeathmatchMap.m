classdef DeathmatchMap < GameMap
    properties (SetAccess = private)
        Steps (:,4) double = zeros(0, 4)   % riadok = [x1 y1 x2 y2] po k-tom misse
    end

    methods
        function obj = DeathmatchMap(file)
            data = jsondecode(fileread(file));
            obj.loadBase(data);
            obj.Steps = data.steps;
            obj.validateSteps(file);
        end

        function placePlayers(obj, players, missCount)
            % po poslednom kroku ostávajú hráči na mieste
            k = min(missCount + 1, size(obj.Steps, 1));
            players(1).X = obj.Steps(k, 1);
            players(1).Y = obj.Steps(k, 2);
            players(2).X = obj.Steps(k, 3);
            players(2).Y = obj.Steps(k, 4);
        end
    end

    methods (Access = private)
        function validateSteps(obj, file)
            if isempty(obj.Steps)
                error("DeathmatchMap:steps", "Mapa %s nemá žiadne kroky.", file);
            end
            for k = 1:size(obj.Steps, 1)
                if ~obj.isFree(obj.Steps(k,1), obj.Steps(k,2), 1) || ...
                        ~obj.isFree(obj.Steps(k,3), obj.Steps(k,4), 1)
                    error("DeathmatchMap:steps", ...
                        "Mapa %s: krok %d má hráča v prekážke alebo mimo mapy.", file, k);
                end
            end
        end
    end
end