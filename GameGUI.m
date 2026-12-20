classdef GameGUI < handle
    properties (Constant)
        AnimPoints = 15     % bodov dráhy na jeden snímok animácie
        RandomObstacles = 8
    end

    properties (SetAccess = private)
        Game
        Root (1,1) string
        LastExpr (1,2) string = ["", ""]   % posledný výraz každého hráča
        Fig
        Ax
        PhaseLabel
        TurnLabel
        ExprField
        FireButton
        StatusLabel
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
            obj.Fig = uifigure('Name', 'BattleGraph', 'Position', [100 100 1200 700]);
            g = uigridlayout(obj.Fig, [1 2]);
            g.ColumnWidth = {'1x', 280};

            obj.Ax = uiaxes(g);
            obj.Ax.Toolbar.Visible = 'off';
            disableDefaultInteractivity(obj.Ax);

            side = uigridlayout(g, [8 1]);
            side.RowHeight = {30, 30, 22, 30, 40, '1x', 40, 40};
            obj.PhaseLabel = uilabel(side, 'FontWeight', 'bold');
            obj.TurnLabel = uilabel(side, 'FontSize', 16, 'FontWeight', 'bold');
            uilabel(side, 'Text', 'f(x) =');
            obj.ExprField = uieditfield(side, 'text', 'Placeholder', 'napr. 0.1*x + sin(x)');
            obj.FireButton = uibutton(side, 'Text', 'Vystreliť', 'FontWeight', 'bold', ...
                'ButtonPushedFcn', @(~, ~) obj.onFire());
            obj.StatusLabel = uilabel(side, 'Text', '', 'WordWrap', 'on', ...
                'VerticalAlignment', 'top');
            uibutton(side, 'Text', 'Nová hra', 'ButtonPushedFcn', @(~, ~) obj.newGame());
            uibutton(side, 'Text', 'Zavrieť', 'ButtonPushedFcn', @(~, ~) delete(obj.Fig));

            obj.DefaultColor = obj.PhaseLabel.FontColor;   % farba podľa témy (tmavá/svetlá)
        end

        function newGame(obj)
            if isa(obj.Game.NormalMap, "RandomMap")
                obj.Game.NormalMap.generate(GameGUI.RandomObstacles);
            end
            obj.Game.start();
            obj.LastExpr = ["", ""];
            obj.StatusLabel.Text = "Nová hra. Začína " + obj.Game.currentPlayer().Name + ".";
            obj.FireButton.Enable = 'on';
            obj.redraw();
        end

        function onFire(obj)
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

            obj.FireButton.Enable = 'off';
            obj.animate(shot, shooter.Color);
            if ~isvalid(obj.Fig)          % okno zavreté počas animácie
                return
            end
            obj.StatusLabel.Text = GameGUI.describe(shooter, g.Log(end).Result, event);
            pause(0.8);
            if ~isvalid(obj.Fig)
                return
            end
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
            else
                cur = g.currentPlayer();
                obj.TurnLabel.Text = "Na ťahu: " + cur.Name;
                obj.TurnLabel.FontColor = cur.Color;
                plot(obj.Ax, cur.X, cur.Y, 'o', 'MarkerSize', 22, ...
                    'LineWidth', 2, 'Color', cur.Color);          % zvýraznenie hráča na ťahu
                obj.ExprField.Value = obj.LastExpr(g.CurrentIndex);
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