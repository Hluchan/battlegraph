classdef DeathmatchMap < GameMap
    properties (SetAccess = private)
        Steps (:,4) double = zeros(0, 4)   % riadok = [x1 y1 x2 y2] po k-tom misse
    end

    methods
        function obj = DeathmatchMap(file)
            if nargin == 0
                obj.Name = "Nová deathmatch mapa";
                return
            end
            data = jsondecode(fileread(file));
            obj.loadBase(data);
            obj.Steps = reshape(data.steps, [], 4);   % aj pri jedinom kroku
            obj.validate();
        end

        function placePlayers(obj, players, missCount)
            k = min(missCount + 1, size(obj.Steps, 1));
            players(1).X = obj.Steps(k, 1);
            players(1).Y = obj.Steps(k, 2);
            players(2).X = obj.Steps(k, 3);
            players(2).Y = obj.Steps(k, 4);
        end

        function addStep(obj)
            if isempty(obj.Steps)
                obj.Steps = [-20 0 20 0];
            else
                obj.Steps(end+1, :) = obj.Steps(end, :);   % kópia posledného kroku
            end
        end

        function removeStep(obj, k)
            obj.Steps(k, :) = [];
        end

        function setStepPlayer(obj, k, i, x, y)
            if ~obj.isFree(x, y, 1)
                error("DeathmatchMap:place", "Hráč nemôže stáť v prekážke ani mimo mapy.");
            end
            obj.Steps(k, 2*i-1:2*i) = [x y];
        end

        function validate(obj)
            if isempty(obj.Steps)
                error("DeathmatchMap:steps", "Mapa %s nemá žiadne kroky.", obj.Name);
            end
            for k = 1:size(obj.Steps, 1)
                if ~obj.isFree(obj.Steps(k,1), obj.Steps(k,2), 1) || ...
                        ~obj.isFree(obj.Steps(k,3), obj.Steps(k,4), 1)
                    error("DeathmatchMap:steps", ...
                        "Mapa %s: v kroku %d stojí hráč v prekážke alebo mimo mapy.", obj.Name, k);
                end
            end
        end

        function save(obj, file)
            obj.validate();
            s = obj.baseStruct();
            s.steps = obj.Steps;
            obj.writeJson(s, file);
        end
    end
end