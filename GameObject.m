classdef (Abstract) GameObject < handle
    properties
        X (1,1) double = 0
        Y (1,1) double = 0
        Radius (1,1) double {mustBePositive} = 1
    end

    methods
        function obj = GameObject(x, y, r)
            if nargin > 0
                obj.X = x;
                obj.Y = y;
                obj.Radius = r;
            end
        end

        function hit = collides(obj, px, py)
            % true pre body (px,py), ktoré ležia vnútri kruhu
            hit = (px - obj.X).^2 + (py - obj.Y).^2 <= obj.Radius^2;
        end
    end

    methods (Access = protected)
        function h = drawCircle(obj, ax, faceColor)
            pos = [obj.X - obj.Radius, obj.Y - obj.Radius, 2*obj.Radius, 2*obj.Radius];
            h = rectangle(ax, 'Position', pos, 'Curvature', [1 1], ...
                'FaceColor', faceColor, 'EdgeColor', 'k');
        end
    end

    methods (Abstract)
        draw(obj, ax)
    end
end