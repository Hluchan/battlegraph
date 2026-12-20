classdef GameGUI < handle
    properties (Constant)
        AnimPoints = 15       % bodov dráhy na jeden snímok animácie
        RandomObstacles = 8
        % {popis tlačidla, vkladaný text}, poradie po riadkoch (5 v riadku)
        Builder = { ...
            "sin", "sin(";  "cos", "cos(";  "tan", "tan(";  "exp", "exp(";  "log", "log(";
            "sqrt", "sqrt(";  "abs", "abs(";  "π", "pi";  "x", "x";  "^", "^";
            "7", "7";  "8", "8";  "9", "9";  "/", "/";  "(", "(";
            "4", "4";  "5", "5";  "6", "6";  "*", "*";  ")", ")";
            "1", "1";  "2", "2";  "3", "3";  "−", "-";  "⌫", "<BS>";
            "0", "0";  ".", ".";  "+", "+";  "C", "<CLR>"}
        HelpText = [ ...
            "PRAVIDLÁ"
            " Každý hráč má nastavený počet HP (v menu), hráči sa striedajú. Kto začína, určí minca."
            " Zásah uberie súperovi 1 HP a zasiahnutý sa presunie na nové miesto."
            " Pri stave 1 HP : 1 HP začína DEATHMATCH na špeciálnej mape."
            "  Po každom minutí sa hráči priblížia, prvý zásah vyhráva."
            ""
            "ZÁPIS FUNKCIE"
            " x je vzdialenosť od teba smerom k súperovi, strela začína v tebe."
            " Operátory + - * / ^ a zátvorky. Násobenie vždy cez *: 2*x, nie 2x."
            " Funkcie: sin cos tan exp log sqrt abs, konštanta pi."
            " Strela končí pri prekážke, okraji mapy, nedefinovanej hodnote"
            "  (napr. log zo záporného čísla) alebo prudkom skoku (napr. tan)."
            ""
            "AKO MIERIŤ"
            " V paneli vidíš polohu súpera (Δx, Δy) a pod mapou polohu kurzora."
            " Priamka do súpera:"
            "    (Δy/Δx)*x"
            " Oblúk, ktorý súpera stále trafí:"
            "    (Δy/Δx)*x + k*x*(Δx - x)"
            "    k > 0 ohne dráhu hore, k < 0 dole, výška v strede je k*Δx²/4."
            " Vlna, ktorá súpera stále trafí:"
            "    (Δy/Δx)*x + a*sin(pi*x/Δx)"
            "    a je výška vlny, s 2*pi namiesto pi vznikne tvar S."
            " Za Δx a Δy dosaď čísla z panela, napr. (4/30)*x + 0.03*x*(30 - x)."
            ]
    end

    properties (SetAccess = private)
        Game
        Root (1,1) string
        PreviewLength (1,1) double = 5     % Inf = celá dráha, 0 = bez náhľadu
        LastExpr (1,2) string = ["", ""]   % posledný výraz každého hráča
        Busy (1,1) logical = false         % prebieha animácia
        Fig
        Ax
        PhaseLabel
        TurnLabel
        OffsetLabel
        ExprField
        FireButton
        StatusLabel
        CursorLabel
        PreviewLine = []
        DefaultColor
        History
        OnMapSaved = []
        SaveMapButton
    end

    methods
        function obj = GameGUI(root, names, mapChoice, opts)
            arguments
                root (1,1) string
                names (1,2) string
                mapChoice (1,1) string
                opts.HP (1,1) double {mustBeInteger, mustBeInRange(opts.HP, 1, 5)} = 3
                opts.PreviewLength (1,1) double {mustBeNonnegative} = 5
                opts.OnMapSaved = []
            end
            obj.Root = root;
            obj.PreviewLength = opts.PreviewLength;
            obj.OnMapSaved = opts.OnMapSaved;
            obj.History = MatchHistory(fullfile(root, "data"));
            p1 = Player(names(1), 0, 0, [0 0.45 0.74]);
            p2 = Player(names(2), 0, 0, [0.85 0.33 0.1]);
            map = GameGUI.loadMap(root, mapChoice);
            obj.Game = Game([p1, p2], map, fullfile(root, "maps", "deathmatch"), opts.HP);
            obj.buildUI();
            obj.newGame();
        end
    end

    methods (Static)
        function showHelp()
            f = uifigure('Name', 'BattleGraph – Nápoveda', 'Position', [200 150 600 620]);
            g = uigridlayout(f, [1 1]);
            uitextarea(g, 'Editable', 'off', 'FontSize', 13, ...
                'Value', cellstr(GameGUI.HelpText));
        end
    end

    methods (Access = private)
        function saveHistory(obj)
            try
                obj.History.record(obj.Game);
            catch err
                obj.StatusLabel.Text = obj.StatusLabel.Text + ...
                    " (Históriu sa nepodarilo uložiť: " + err.message + ")";
            end
        end

        function saveRandomMap(obj)
            m = obj.Game.NormalMap;
            stamp = datetime("now");
            file = fullfile(obj.Root, "maps", "standard", ...
                "nahodna_" + string(stamp, "yyyyMMdd_HHmmss") + ".json");
            oldName = m.Name;
            m.Name = "Náhodná " + string(stamp, "d.M. HH:mm");
            try
                m.save(file);                       % zdedené zo StandardMap
                obj.StatusLabel.Text = "Mapa uložená ako '" + m.Name + ...
                    "'. Premenovať ju môžeš v editore.";
            catch err
                obj.StatusLabel.Text = "Mapu sa nepodarilo uložiť: " + err.message;
            end
            m.Name = oldName;
            if ~isempty(obj.OnMapSaved)
                obj.OnMapSaved();
            end
        end

        function buildUI(obj)
            obj.Fig = uifigure('Name', 'BattleGraph', 'Position', [100 100 1200 720], ...
                'WindowButtonMotionFcn', @(~, ~) obj.onMouseMove());
            g = uigridlayout(obj.Fig, [1 2]);
            g.ColumnWidth = {'1x', 300};

            obj.Ax = uiaxes(g);
            obj.Ax.Toolbar.Visible = 'off';
            disableDefaultInteractivity(obj.Ax);

            side = uigridlayout(g, [11 1]);
            side.RowHeight = {30, 30, 22, 26, 30, 210, 40, '1x', 22, 36, 36};
            obj.PhaseLabel = uilabel(side, 'FontWeight', 'bold');
            obj.TurnLabel = uilabel(side, 'FontSize', 16, 'FontWeight', 'bold');
            obj.OffsetLabel = uilabel(side, 'Text', '');

            fr = uigridlayout(side, [1 2], 'Padding', 0, 'ColumnWidth', {'1x', 90});
            uilabel(fr, 'Text', 'f(x) =');
            uibutton(fr, 'Text', 'Nápoveda', 'ButtonPushedFcn', @(~, ~) GameGUI.showHelp());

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
            obj.CursorLabel = uilabel(side, 'Text', '');
            nb = uigridlayout(side, [1 2], 'Padding', 0);
            uibutton(nb, 'Text', 'Nová hra', 'ButtonPushedFcn', @(~, ~) obj.newGame());
            obj.SaveMapButton = uibutton(nb, 'Text', 'Uložiť mapu', ...
                'ButtonPushedFcn', @(~, ~) obj.saveRandomMap());
            uibutton(side, 'Text', 'Zavrieť', 'ButtonPushedFcn', @(~, ~) delete(obj.Fig));

            obj.DefaultColor = obj.PhaseLabel.FontColor;   % farba podľa témy
        end

        function newGame(obj)
            if obj.Busy
                return
            end
            if isa(obj.Game.NormalMap, "RandomMap")
                obj.Game.NormalMap.generate(GameGUI.RandomObstacles);
            end
            obj.SaveMapButton.Enable = matlab.lang.OnOffSwitchState( ...
                isa(obj.Game.NormalMap, "RandomMap"));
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
                ". Ako mieriť, nájdeš v Nápovede.";
            obj.FireButton.Enable = 'on';
            obj.redraw();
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
                label.Visible = abs(c) > 0.3;
                pause(0.02);
            end
            pause(0.6);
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

        function onMouseMove(obj)
            g = obj.Game;
            if obj.Busy || g.Phase == "over"
                obj.CursorLabel.Text = "";
                return
            end
            pt = obj.Ax.CurrentPoint(1, 1:2);
            if pt(1) < g.Map.XLim(1) || pt(1) > g.Map.XLim(2) || ...
               pt(2) < g.Map.YLim(1) || pt(2) > g.Map.YLim(2)
                obj.CursorLabel.Text = "";
                return
            end
            [dx, dy] = g.offset(pt(1), pt(2));
            obj.CursorLabel.Text = sprintf("Kurzor: Δx = %.1f, Δy = %.1f", dx, dy);
        end

        function updatePreview(obj, expr)
            if ~isempty(obj.PreviewLine) && isvalid(obj.PreviewLine)
                delete(obj.PreviewLine);
            end
            obj.PreviewLine = [];
            if obj.PreviewLength <= 0 || obj.Busy || obj.Game.Phase == "over" || ...
               strlength(strtrim(expr)) == 0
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
            keep = s <= obj.PreviewLength;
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
            if event == "gameover"
                obj.saveHistory();
            end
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
                obj.OffsetLabel.Text = "";
            elseif obj.Busy
                obj.TurnLabel.Text = "Na ťahu: ?";      % počas hodu mincou
                obj.TurnLabel.FontColor = obj.DefaultColor;
                obj.OffsetLabel.Text = "";
                obj.ExprField.Value = "";
            else
                cur = g.currentPlayer();
                obj.TurnLabel.Text = "Na ťahu: " + cur.Name;
                obj.TurnLabel.FontColor = cur.Color;
                [dx, dy] = g.opponentOffset();
                obj.OffsetLabel.Text = sprintf("Súper: Δx = %.1f, Δy = %.1f", dx, dy);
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