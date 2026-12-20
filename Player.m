classdef Player < GameObject
    properties
        Name (1,1) string
        Color (1,3) double
        HP (1,1) double = 3
    end

    properties (Dependent)
        IsAlive
    end

    methods
        function obj = Player(name, x, y, color)
            obj@GameObject(x, y, 0.6);
            obj.Name = name;
            obj.Color = color;
        end

        function v = get.IsAlive(obj)
            v = obj.HP > 0;
        end

        function takeHit(obj)
            obj.HP = max(obj.HP - 1, 0);
        end

        function draw(obj, ax)
            if obj.IsAlive
                c = obj.Color;
            else
                c = [0.6 0.6 0.6];
            end
            obj.drawCircle(ax, c);
            text(ax, obj.X, obj.Y + obj.Radius + 0.8, obj.Name + " (" + obj.HP + " HP)", ...
                'HorizontalAlignment', 'center', 'Color', c, 'FontWeight', 'bold');
        end
    end
end