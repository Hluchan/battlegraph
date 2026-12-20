classdef (Abstract) GameMap < handle
    properties
        Name (1,1) string = "Mapa"
        XLim (1,2) double = [-25 25]
        YLim (1,2) double = [-15 15]
        Obstacles (1,:) Obstacle = Obstacle.empty(1, 0)
    end

    methods
        function ok = isFree(obj, x, y, r)
            % kruh (x, y, r) je celý v mape a nepretína žiadnu prekážku
            ok = x - r >= obj.XLim(1) && x + r <= obj.XLim(2) && ...
                y - r >= obj.YLim(1) && y + r <= obj.YLim(2);
            for o = obj.Obstacles
                if ~ok
                    return
                end
                ok = hypot(x - o.X, y - o.Y) > o.Radius + r;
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
    end
end