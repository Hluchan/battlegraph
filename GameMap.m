classdef (Abstract) GameMap < handle
    properties
        Name (1,1) string = "Mapa"
        XLim (1,2) double = [-25 25]
        YLim (1,2) double = [-15 15]
        Obstacles (1,:) Obstacle = Obstacle.empty(1, 0)
    end

    methods
        function ok = inBounds(obj, x, y, r)
            ok = x - r >= obj.XLim(1) && x + r <= obj.XLim(2) && ...
                y - r >= obj.YLim(1) && y + r <= obj.YLim(2);
        end

        function ok = isFree(obj, x, y, r)
            % kruh (x, y, r) je celý v mape a nepretína žiadnu prekážku
            ok = obj.inBounds(x, y, r);
            for o = obj.Obstacles
                if ~ok
                    return
                end
                ok = hypot(x - o.X, y - o.Y) > o.Radius + r;
            end
        end

        function addObstacle(obj, x, y, r)
            if ~obj.inBounds(x, y, r)
                error("GameMap:bounds", "Prekážka musí byť celá v mape.");
            end
            obj.Obstacles(end+1) = Obstacle(x, y, r);
        end

        function removed = removeObstacleAt(obj, x, y)
            % zmaže naposledy pridanú prekážku pod bodom (x, y)
            removed = false;
            for k = numel(obj.Obstacles):-1:1
                if obj.Obstacles(k).collides(x, y)
                    obj.Obstacles(k) = [];
                    removed = true;
                    return
                end
            end
        end

        function draw(obj, ax)
            cla(ax);
            hold(ax, 'on'); axis(ax, 'equal'); grid(ax, 'on');
            xlim(ax, obj.XLim); ylim(ax, obj.YLim);
            for o = obj.Obstacles
                o.draw(ax);
            end
        end
    end

    methods (Abstract)
        placePlayers(obj, players, missCount)
        validate(obj)
        save(obj, file)
    end

    methods (Static)
        function map = fromFile(file)
            % továrenská metóda: typ mapy podľa obsahu súboru
            data = jsondecode(fileread(file));
            if isfield(data, "steps")
                map = DeathmatchMap(file);
            else
                map = StandardMap(file);
            end
        end
    end

    methods (Access = protected)
        function loadBase(obj, data)
            obj.Name = string(data.name);
            obj.XLim = data.xlim(:)';
            obj.YLim = data.ylim(:)';
            obj.Obstacles = Obstacle.empty(1, 0);
            for k = 1:numel(data.obstacles)
                o = data.obstacles(k);
                obj.Obstacles(end+1) = Obstacle(o.x, o.y, o.r);
            end
        end

        function s = baseStruct(obj)
            s = struct("name", obj.Name, "xlim", obj.XLim, "ylim", obj.YLim);
            % cell array -> v JSON vždy pole, aj pri jednej prekážke
            s.obstacles = arrayfun(@(o) struct("x", o.X, "y", o.Y, "r", o.Radius), ...
                obj.Obstacles, 'UniformOutput', false);
        end

        function writeJson(~, s, file)
            writelines(jsonencode(s, "PrettyPrint", true), file);
        end
    end
end