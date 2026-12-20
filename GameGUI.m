classdef GameGUI < handle
    properties (Constant)
        AnimPoints = 15       % bodov dráhy na jeden snímok animácie
        RandomObstacles = 8
        PreviewLength = 5     % dĺžka náhľadu dráhy
        % {popis tlačidla, vkladaný text}, poradie po riadkoch (5 v riadku)
        Builder = { ...
            "sin", "sin(";  "cos", "cos(";  "tan", "tan(";  "exp", "exp(";  "log", "log(";
            "sqrt", "sqrt(";  "abs", "abs(";  "π", "pi";  "x", "x";  "^", "^";
            "7", "7";  "8", "8";  "9", "9";  "/", "/";  "(", "(";
            "4", "4";  "5", "5";  "6", "6";  "*", "*";  ")", ")";
            "1", "1";  "2", "2";  "3", "3";  "−", "-";  "⌫", "<BS>";
            "0", "0";  ".", ".";  "+", "+";  "C", "<CLR>"}
    end

    properties (SetAccess = private)
        Game
        Root (1,1) string
        LastExpr (1,2) string = ["", ""]   % posledný výraz každého hráča
        Busy (1,1) logical = false         % prebieha animácia
        Fig
        Ax
        PhaseLabel
        TurnLabel
        ExprField
        FireButton
        StatusLabel
        PreviewLine = []
        DefaultColor
    end

    methods
        function obj = GameGUI(root, names, mapChoice)
            obj.Root = root;
            p1 = Player(names(1), 0, 0, [0 0.45 0.74]);
            p2 = Player(names(2), 0, 0, [0.85 0.33 0.1]);
            map = GameGUI.loadMap(root, mapChoice);
            obj.Game = Game([p1, p2], map, fullfile(root, "maps", "deathmatch"));
            obj.buildUI();
            obj.newGame();
        end
    end

    methods (Access = private)
        function buildUI(obj)
            obj.Fig = uifigure('Name', 'BattleGraph', 'Position', [100 100 1200 720]);
            g = uigridlayout(obj.Fig, [1 2]);
            g.ColumnWidth = {'1x', 300};

            obj.Ax = uiaxes(g);
            obj.Ax.Toolbar.Visible = 'off';
            disableDefaultInteractivity(obj.Ax);

            side = uigridlayout(g, [9 1]);
            side.RowHeight = {30, 30, 22, 30, 210, 40, '1x', 36, 36};
            obj.PhaseLabel = uilabel(side, 'FontWeight', 'bold');
            obj.TurnLabel = uilabel(side, 'FontSize', 16, 'FontWeight', 'bold');
            uilabel(side, 'Text', 'f(x) =');
            obj.ExprField = uieditfield(side, 'text', ...
                'Placeholder', 'napr. 0.1*x + sin(x)', ...
                'Tooltip', "Funkcie: sin cos tan exp log sqrt abs, konštanta pi. " + ...
                           "Násobenie vždy cez *, napr. 2*x.", ...
                'ValueChangingFcn', @(~, evt) obj.updatePreview(string(evt.Value)));

            b = uigridlayout(side, [6 5], 'Padding', 0, 'RowSpacing', 4, 'ColumnSpacing', 4);
            for i = 1:size(GameGUI.Builder, 1)
                txt = GameGUI.Builder{i, 2};
                uibutton(b, 'Text', GameGUI.Builder{i, 1}, ...
                    'ButtonPushedFcn', @(~, ~) obj.onBuilder(txt));
            end

            obj.FireButton = uibutton(side, 'Text', 'Vystreliť', 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~, ~) obj.onFire());
            obj.StatusLabel = uilabel(side, 'Text', '', 'WordWrap', 'on', ...
                'VerticalAlignment', 'top');
            uibutton(side, 'Text', 'Nová hra', 'ButtonPushedFcn', @(~, ~) obj.newGame());
            uibutton(side, 'Text', 'Zavrieť', 'ButtonPushedFcn', @(~, ~) delete(obj.Fig));

            obj.DefaultColor = obj.PhaseLabel.FontColor;   % farba podľa témy
        end

        function coinFlip(obj)
            g = obj.Game;
            first = g.CurrentIndex;                 % už vybrané v Game.start
            sideA = randi(2);                       % strana, ktorou minca začína
            % párny počet polotáčok skončí na strane A, nepárny na opačnej
            halfTurns = 2*randi([3 5]) + (sideA ~= first);

            cx = mean(g.Map.XLim);
            cy = mean(g.Map.YLim);
            R = 4;
            t = linspace(0, 2*pi, 60);
            coin = fill(obj.Ax, cx + R*cos(t), cy + R*sin(t), g.Players(sideA).Color, ...
                'EdgeColor', 'w', 'LineWidth', 2);
            label = text(obj.Ax, cx, cy, g.Players(sideA).Name, ...
                'HorizontalAlignment', 'center', 'FontWeight', 'bold', ...
                'FontSize', 14, 'Color', 'w');

            for s = linspace(0, 1, 50)
                if ~isvalid(obj.Fig)
                    return
                end
                th = pi * halfTurns * (1 - (1 - s)^2);   % spomaľovanie ku koncu
                c = cos(th);
                if c >= 0
                    side = sideA;
                else
                    side = 3 - sideA;
                end
                coin.XData = cx + R*abs(c)*cos(t);       % zúženie = otáčanie mince
                coin.FaceColor = g.Players(side).Color;
                label.String = g.Players(side).Name;
                label.Visible = abs(c) > 0.3;            % text skryť, keď je minca z boku
                pause(0.02);
            end
            pause(0.6);
        end

        function newGame(obj)
            if obj.Busy
                return
            end
            if isa(obj.Game.NormalMap, "RandomMap")
                obj.Game.NormalMap.generate(GameGUI.RandomObstacles);
            end
            obj.Game.start();
            obj.LastExpr = ["", ""];

            obj.Busy = true;
            obj.FireButton.Enable = 'off';
            obj.StatusLabel.Text = "Hádže sa mincou...";
            obj.redraw();
            obj.coinFlip();
            if ~isvalid(obj.Fig)
                return
            end

            obj.Busy = false;
            obj.StatusLabel.Text = "Začína " + obj.Game.currentPlayer().Name + ...
                ". Skús napr. 0.2*x, 3*sin(x/2) alebo x^2/20.";
            obj.FireButton.Enable = 'on';
            obj.redraw();
        end

        function onBuilder(obj, txt)
            if obj.Busy
                return
            end
            v = string(obj.ExprField.Value);
            switch txt
                case "<BS>"
                    v = extractBefore(v, max(strlength(v), 1));
                case "<CLR>"
                    v = "";
                otherwise
                    v = v + txt;
            end
            obj.ExprField.Value = v;
            obj.updatePreview(v);
            focus(obj.ExprField);
        end

        function updatePreview(obj, expr)
            if ~isempty(obj.PreviewLine) && isvalid(obj.PreviewLine)
                delete(obj.PreviewLine);
            end
            obj.PreviewLine = [];
            if obj.Busy || obj.Game.Phase == "over" || strlength(strtrim(expr)) == 0
                return
            end
            try
                shot = obj.Game.preview(expr);
            catch
                return      % rozpísaný alebo neplatný výraz -> bez náhľadu
            end
            x = shot.XPath;
            y = shot.YPath;
            if numel(x) < 2
                return
            end
            s = [0, cumsum(hypot(diff(x), diff(y)))];
            keep = s <= GameGUI.PreviewLength;
            obj.PreviewLine = plot(obj.Ax, x(keep), y(keep), '--', 'LineWidth', 1.5, ...
                'Color', obj.Game.currentPlayer().Color);
        end

        function onFire(obj)
            if obj.Busy
                return
            end
            g = obj.Game;
            shooter = g.currentPlayer();
            idx = g.CurrentIndex;
            expr = string(obj.ExprField.Value);
            try
                [shot, event] = g.fire(expr);
            catch err
                obj.StatusLabel.Text = "Chyba: " + err.message;
                return
            end
            obj.LastExpr(idx) = expr;

            obj.Busy = true;
            obj.FireButton.Enable = 'off';
            obj.updatePreview("");                 % zmaže náhľad
            obj.animate(shot, shooter.Color);
            if ~isvalid(obj.Fig)
                return
            end
            obj.StatusLabel.Text = GameGUI.describe(shooter, g.Log(end).Result, event);
            pause(0.8);
            if ~isvalid(obj.Fig)
                return
            end
            obj.Busy = false;
            obj.redraw();
            if g.Phase ~= "over"
                obj.FireButton.Enable = 'on';
            end
        end

        function animate(obj, shot, color)
            h = animatedline(obj.Ax, 'Color', color, 'LineWidth', 2);
            n = numel(shot.XPath);
            for k = 1:GameGUI.AnimPoints:n
                if ~isvalid(obj.Fig)
                    return
                end
                idx = k:min(k + GameGUI.AnimPoints - 1, n);
                addpoints(h, shot.XPath(idx), shot.YPath(idx));
                pause(0.015);
            end
            if ~isempty(shot.Target) && n > 0
                plot(obj.Ax, shot.XPath(end), shot.YPath(end), 'p', ...
                    'MarkerSize', 18, 'MarkerFaceColor', [1 0.8 0], 'MarkerEdgeColor', 'none');
            end
        end

        function redraw(obj)
            g = obj.Game;
            g.Map.draw(obj.Ax);
            for p = g.Players
                p.draw(obj.Ax);
            end

            if g.Phase == "deathmatch"
                obj.PhaseLabel.Text = "DEATHMATCH – " + g.Map.Name;
                obj.PhaseLabel.FontColor = [0.9 0.15 0.15];
            else
                obj.PhaseLabel.Text = g.Map.Name;
                obj.PhaseLabel.FontColor = obj.DefaultColor;
            end

            if g.Phase == "over"
                obj.TurnLabel.Text = "Víťaz: " + g.Winner.Name;
                obj.TurnLabel.FontColor = g.Winner.Color;
            elseif obj.Busy
                obj.TurnLabel.Text = "Na ťahu: ?";      % počas hodu mincou
                obj.TurnLabel.FontColor = obj.DefaultColor;
                obj.ExprField.Value = "";
            else
                cur = g.currentPlayer();
                obj.TurnLabel.Text = "Na ťahu: " + cur.Name;
                obj.TurnLabel.FontColor = cur.Color;
                plot(obj.Ax, cur.X, cur.Y, 'o', 'MarkerSize', 22, ...
                    'LineWidth', 2, 'Color', cur.Color);
                obj.ExprField.Value = obj.LastExpr(g.CurrentIndex);
                obj.updatePreview(obj.LastExpr(g.CurrentIndex));
            end
        end
    end

    methods (Static, Access = private)
        function map = loadMap(root, choice)
            if choice == "Náhodná mapa"
                map = RandomMap(GameGUI.RandomObstacles);
            else
                map = StandardMap(fullfile(root, "maps", "standard", choice + ".json"));
            end
        end

        function msg = describe(shooter, result, event)
            switch result
                case "hit"
                    msg = shooter.Name + " zasiahol!";
                case "obstacle"
                    msg = shooter.Name + " trafil prekážku.";
                otherwise
                    msg = shooter.Name + " minul.";
            end
            switch event
                case "relocate"
                    msg = msg + " Zasiahnutý hráč sa presúva.";
                case "deathmatch"
                    msg = msg + " Obaja majú 1 HP – DEATHMATCH!";
                case "closer"
                    msg = msg + " Hráči sa približujú.";
                case "gameover"
                    msg = msg + " Koniec hry.";
            end
        end
    end
end