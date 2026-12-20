classdef Obstacle < GameObject
    methods
        function obj = Obstacle(x, y, r)
            obj@GameObject(x, y, r);
        end

        function draw(obj, ax)
            obj.drawCircle(ax, [0.35 0.35 0.35]);
        end
    end
end