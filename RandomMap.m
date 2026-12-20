classdef RandomMap < StandardMap
    methods
        function obj = RandomMap(nObstacles)
            obj@StandardMap();               % bez súboru
            obj.Name = "Náhodná mapa";
            obj.generate(nObstacles);
        end

        function generate(obj, n)
            obj.Obstacles = Obstacle.empty(1, 0);
            tries = 0;
            while numel(obj.Obstacles) < n && tries < StandardMap.MaxTries
                tries = tries + 1;
                r = 1.5 + 2.5 * rand;
                x = StandardMap.randIn(obj.XLim, r);
                y = StandardMap.randIn(obj.YLim, r);
                if obj.isFree(x, y, r + 1)
                    obj.Obstacles(end+1) = Obstacle(x, y, r);
                end
            end
        end
    end
end