classdef Shot < handle
    properties (Constant)
        AllowedWords = ["x", "pi", "sin", "cos", "tan", "exp", "log", "sqrt", "abs", ...
                        "asin", "acos", "atan", "sinh", "cosh", "tanh", ...
                        "floor", "ceil", "round", "sign"]
        Step = 0.01        % krok parametra x
        MaxSegment = 0.05  % max. vzdialenosť dvoch bodov dráhy
        JumpLimit = 5      % väčší skok v y = nespojitosť
    end

    properties (SetAccess = private)
        Expression (1,1) string = ""
        Func
        XPath (1,:) double = []
        YPath (1,:) double = []
        Target = []        % zasiahnutý Player/Obstacle alebo []
    end

    methods
        function obj = Shot(expr)
            obj.Expression = strtrim(string(expr));
            Shot.validate(obj.Expression);
            % * / ^  ->  .* ./ .^  (aby funkcia fungovala na vektore)
            code = regexprep(char(obj.Expression), '(?<!\.)([\*/\^])', '.$1');
            try
                obj.Func = str2func(['@(x) ' code]);
                obj.Func(0:0.5:1);
            catch
                error("Shot:syntax", "Výraz sa nedá vyhodnotiť: %s. " + ...
                    "Skontroluj zátvorky a násobenie (2*x, nie 2x).", obj.Expression);
            end
        end

        function computePath(obj, shooter, direction, obstacles, players, xLim, yLim)
            u = 0:Shot.Step:diff(xLim);
            fu = obj.Func(u);
            if isscalar(fu)
                fu = repmat(fu, size(u));   % konštanta, napr. "2"
            end
            f0 = obj.Func(0);
            if ~isfinite(f0) || ~isreal(f0)
                error("Shot:origin", "Funkcia musí byť definovaná v x = 0.");
            end

            x = shooter.X + direction * u;
            y = shooter.Y + fu - f0;

            % 1) nedefinované hodnoty a nespojitosti
            bad = ~isfinite(y) | imag(y) ~= 0 | [false, abs(diff(real(y))) > Shot.JumpLimit];
            last = Shot.cutBefore(bad, numel(x));
            x = x(1:last);
            y = real(y(1:last));

            % 2) zahustenie strmých úsekov, aby strela nepreskočila prekážku
            if numel(x) > 1
                s = [0, cumsum(hypot(diff(x), diff(y)))];
                sq = 0:Shot.MaxSegment:s(end);
                x = interp1(s, x, sq);
                y = interp1(s, y, sq);
            end

            % 3) okraje mapy
            out = x < xLim(1) | x > xLim(2) | y < yLim(1) | y > yLim(2);
            last = Shot.cutBefore(out, numel(x));
            x = x(1:last);
            y = y(1:last);

            % 4) kolízie: najskorší zásah vyhráva
            hitIdx = inf;
            obj.Target = [];
            for o = obstacles
                k = find(o.collides(x, y), 1);
                if ~isempty(k) && k < hitIdx
                    hitIdx = k;
                    obj.Target = o;
                end
            end
            for p = players
                if p == shooter || ~p.IsAlive
                    continue
                end
                k = find(p.collides(x, y), 1);
                if ~isempty(k) && k < hitIdx
                    hitIdx = k;
                    obj.Target = p;
                end
            end
            if isfinite(hitIdx)
                x = x(1:hitIdx);
                y = y(1:hitIdx);
            end

            obj.XPath = x;
            obj.YPath = y;
        end

        function h = draw(obj, ax, color)
            h = plot(ax, obj.XPath, obj.YPath, 'LineWidth', 2, 'Color', color);
        end
    end

    methods (Static)
        function validate(expr)
            if strlength(expr) == 0
                error("Shot:empty", "Zadaj funkciu.");
            end
            if strlength(expr) > 80
                error("Shot:long", "Výraz je príliš dlhý (max. 80 znakov).");
            end
            if ~isempty(regexp(char(expr), '[^0-9a-z\.\+\-\*/\^\(\)\s]', 'once'))
                error("Shot:chars", "Výraz obsahuje nepovolený znak.");
            end
            words = string(regexp(char(expr), '[a-z]+', 'match'));
            bad = setdiff(words, Shot.AllowedWords);
            if ~isempty(bad)
                error("Shot:words", "Nepovolené: %s", strjoin(bad, ", "));
            end
        end
    end

    methods (Static, Access = private)
        function last = cutBefore(mask, n)
            % index posledného bodu pred prvým true v maske
            idx = find(mask, 1);
            if isempty(idx)
                last = n;
            else
                last = idx - 1;
            end
        end
    end
end