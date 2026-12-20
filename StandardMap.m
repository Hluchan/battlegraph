classdef StandardMap < GameMap
    properties (Constant)
        MinPlayerDistance = 15
        MaxTries = 1000
    end

    methods
        function obj = StandardMap(file)
            if nargin > 0
                obj.loadBase(jsondecode(fileread(file)));
            end
        end

        function placePlayers(obj, players, ~)
            % začiatok hry: rozmiestni všetkých hráčov
            for i = 1:numel(players)
                obj.placeOne(players(i), players(1:i-1));
            end
        end

        function relocate(obj, player, players)
            % po zásahu: presunie len zasiahnutého, ostatní ostávajú
            others = players(players ~= player);
            obj.placeOne(player, others);
        end
        
        function validate(obj)
            % na mape musí byť miesto pre dvoch hráčov
            dummy = [Player("A", 0, 0, [0 0 0]), Player("B", 0, 0, [0 0 0])];
            try
                obj.placePlayers(dummy, 0);
            catch
                error("StandardMap:full", "Na mape nie je dosť miesta pre dvoch hráčov.");
            end
        end

        function save(obj, file)
            obj.validate();
            obj.writeJson(obj.baseStruct(), file);
        end
    end

    methods (Static, Access = protected)
        function v = randIn(lim, margin)
            v = lim(1) + margin + rand * (diff(lim) - 2*margin);
        end

        function ok = farFrom(x, y, others)
            ok = true;
            for p = others
                if hypot(x - p.X, y - p.Y) < StandardMap.MinPlayerDistance
                    ok = false;
                    return
                end
            end
        end
    end

    methods (Access = private)
        function placeOne(obj, player, others)
            r = player.Radius + 0.5;
            for t = 1:StandardMap.MaxTries
                x = StandardMap.randIn(obj.XLim, r);
                y = StandardMap.randIn(obj.YLim, r);
                if obj.isFree(x, y, r) && StandardMap.farFrom(x, y, others)
                    player.X = x;
                    player.Y = y;
                    return
                end
            end
            error("StandardMap:place", "Nepodarilo sa umiestniť hráča %s.", player.Name);
        end
    end

end
