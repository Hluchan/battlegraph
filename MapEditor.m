classdef MapEditor < handle
    properties (Constant)
        PlayerColors = [0 0.45 0.74; 0.85 0.33 0.1]
    end

    properties (SetAccess = private)
        Root (1,1) string
        OnSaved = []                 % callback po uložení (obnoví zoznam máp v menu)
        Map
        CurrentStep (1,1) double = 1
        Fig
        Ax
        TypeDrop
        NameField
        RadiusLabel
        RadiusSlider
        ModeDrop
        StepList
        AddStepBtn
        RemoveStepBtn
        StatusLabel
    end

    methods
        function obj = MapEditor(root, onSaved)
            obj.Root = root;
            if nargin > 1
                obj.OnSaved = onSaved;
            end
            obj.buildUI();
            obj.newMap();
        end
    end

    methods (Access = private)
        function buildUI(obj)
            obj.Fig = uifigure('Name', 'BattleGraph – Editor máp', 'Position', [150 150 1150 700]);
            g = uigridlayout(obj.Fig, [1 2]);
            g.ColumnWidth = {'1x', 280};

            obj.Ax = uiaxes(g);
            obj.Ax.Toolbar.Visible = 'off';
            disableDefaultInteractivity(obj.Ax);
            obj.Ax.ButtonDownFcn = @(~, ~) obj.onClick();

            side = uigridlayout(g, [14 1]);
            side.RowHeight = {22, 30, 22, 30, 22, 40, 22, 30, 22, '1x', 30, 60, 30, 30};

            uilabel(side, 'Text', 'Typ mapy');
            obj.TypeDrop = uidropdown(side, 'Items', {'Standard', 'Deathmatch'}, ...
                'ValueChangedFcn', @(~, ~) obj.onTypeChanged());
            uilabel(side, 'Text', 'Názov');
            obj.NameField = uieditfield(side, 'text', ...
                'ValueChangedFcn', @(src, ~) obj.onNameChanged(src.Value));
            obj.RadiusLabel = uilabel(side, 'Text', 'Polomer prekážky: 2.0');
            obj.RadiusSlider = uislider(side, 'Limits', [1 5], 'Value', 2, ...
                'ValueChangingFcn', @(~, evt) obj.setRadiusLabel(evt.Value));
            uilabel(side, 'Text', 'Ľavý klik umiestni');
            obj.ModeDrop = uidropdown(side, 'Items', {'Prekážka'});
            uilabel(side, 'Text', 'Kroky deathmatchu');
            obj.StepList = uilistbox(side, 'Items', {}, ...
                'ValueChangedFcn', @(src, ~) obj.onStepSelected(src.Value));

            sb = uigridlayout(side, [1 2], 'Padding', 0);
            obj.AddStepBtn = uibutton(sb, 'Text', '+ Krok', 'ButtonPushedFcn', @(~, ~) obj.onAddStep());
            obj.RemoveStepBtn = uibutton(sb, 'Text', '− Krok', 'ButtonPushedFcn', @(~, ~) obj.onRemoveStep());

            obj.StatusLabel = uilabel(side, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top');

            fb = uigridlayout(side, [1 2], 'Padding', 0);
            uibutton(fb, 'Text', 'Nová', 'ButtonPushedFcn', @(~, ~) obj.newMap());
            uibutton(fb, 'Text', 'Načítať', 'ButtonPushedFcn', @(~, ~) obj.loadMap());
            sb2 = uigridlayout(side, [1 2], 'Padding', 0);
            uibutton(sb2, 'Text', 'Uložiť', 'FontWeight', 'bold', 'ButtonPushedFcn', @(~, ~) obj.saveMap());
            uibutton(sb2, 'Text', 'Zavrieť', 'ButtonPushedFcn', @(~, ~) delete(obj.Fig));
        end

        % ---------- akcie ----------

        function newMap(obj)
            obj.Map = StandardMap();
            obj.Map.Name = "Nová mapa";
            obj.CurrentStep = 1;
            obj.updateControls();
            obj.redraw();
            obj.setStatus("Ľavý klik: pridať. Pravý klik: zmazať prekážku.");
        end

        function loadMap(obj)
            [f, p] = uigetfile(fullfile(obj.Root, "maps", "*.json"), "Načítať mapu");
            figure(obj.Fig);                        % vráti editor do popredia
            if isequal(f, 0)
                return
            end
            try
                obj.Map = GameMap.fromFile(fullfile(p, f));
            catch err
                obj.setStatus("Chyba: " + err.message);
                return
            end
            obj.CurrentStep = 1;
            obj.updateControls();
            obj.redraw();
            obj.setStatus("Načítané: " + f);
        end

        function saveMap(obj)
            m = obj.Map;
            m.Name = strtrim(string(obj.NameField.Value));
            name = MapEditor.slug(m.Name);
            if strlength(name) == 0
                obj.setStatus("Zadaj názov mapy.");
                return
            end
            if isa(m, "DeathmatchMap")
                sub = "deathmatch";
            else
                sub = "standard";
            end
            file = fullfile(obj.Root, "maps", sub, name + ".json");
            if isfile(file)
                sel = uiconfirm(obj.Fig, "Súbor " + name + ".json už existuje. Prepísať?", ...
                    "Uložiť", 'Options', {'Prepísať', 'Zrušiť'}, 'DefaultOption', 2);
                if sel ~= "Prepísať"
                    return
                end
            end
            try
                m.save(file);
            catch err
                obj.setStatus("Neuložené: " + err.message);
                return
            end
            obj.setStatus("Uložené: maps/" + sub + "/" + name + ".json");
            if ~isempty(obj.OnSaved)
                obj.OnSaved();
            end
        end

        function onClick(obj)
            pt = obj.Ax.CurrentPoint(1, 1:2);
            x = round(pt(1), 1);
            y = round(pt(2), 1);
            if strcmp(obj.Fig.SelectionType, 'alt')          % pravý klik
                if obj.Map.removeObstacleAt(x, y)
                    obj.setStatus("Prekážka zmazaná.");
                end
            else
                try
                    switch obj.ModeDrop.Value
                        case 'Prekážka'
                            obj.Map.addObstacle(x, y, round(obj.RadiusSlider.Value, 1));
                        case 'Hráč 1'
                            obj.Map.setStepPlayer(obj.CurrentStep, 1, x, y);
                        case 'Hráč 2'
                            obj.Map.setStepPlayer(obj.CurrentStep, 2, x, y);
                    end
                catch err
                    obj.setStatus(err.message);
                    return
                end
            end
            obj.redraw();
        end

        function onTypeChanged(obj)
            old = obj.Map;
            if strcmp(obj.TypeDrop.Value, 'Deathmatch')
                m = DeathmatchMap();
                m.addStep();
            else
                m = StandardMap();
            end
            m.Name = old.Name;
            m.Obstacles = old.Obstacles;     % prekážky ostanú
            obj.Map = m;
            obj.CurrentStep = 1;
            obj.updateControls();
            obj.redraw();
        end

        function onNameChanged(obj, value)
            obj.Map.Name = strtrim(string(value));
            obj.redraw();
        end

        function onStepSelected(obj, k)
            obj.CurrentStep = k;
            obj.redraw();
        end

        function onAddStep(obj)
            obj.Map.addStep();
            obj.CurrentStep = size(obj.Map.Steps, 1);
            obj.updateControls();
            obj.redraw();
        end

        function onRemoveStep(obj)
            n = size(obj.Map.Steps, 1);
            if n <= 1
                obj.setStatus("Deathmatch musí mať aspoň jeden krok.");
                return
            end
            obj.Map.removeStep(obj.CurrentStep);
            obj.CurrentStep = min(obj.CurrentStep, n - 1);
            obj.updateControls();
            obj.redraw();
        end

        % ---------- zobrazenie ----------

        function updateControls(obj)
            isDM = isa(obj.Map, "DeathmatchMap");
            obj.NameField.Value = obj.Map.Name;
            if isDM
                obj.TypeDrop.Value = 'Deathmatch';
                obj.ModeDrop.Items = {'Prekážka', 'Hráč 1', 'Hráč 2'};
                n = size(obj.Map.Steps, 1);
                obj.StepList.Items = cellstr("Krok " + (1:n));
                obj.StepList.ItemsData = 1:n;
                obj.StepList.Value = obj.CurrentStep;
            else
                obj.TypeDrop.Value = 'Standard';
                obj.ModeDrop.Items = {'Prekážka'};
                obj.StepList.Items = {};
                obj.StepList.ItemsData = [];
            end
            onoff = matlab.lang.OnOffSwitchState(isDM);
            obj.StepList.Enable = onoff;
            obj.AddStepBtn.Enable = onoff;
            obj.RemoveStepBtn.Enable = onoff;
        end

        function redraw(obj)
            m = obj.Map;
            m.draw(obj.Ax);
            if isa(m, "DeathmatchMap") && ~isempty(m.Steps)
                S = m.Steps;
                k = obj.CurrentStep;
                for i = 1:2
                    c = MapEditor.PlayerColors(i, :);
                    cx = S(:, 2*i - 1);
                    cy = S(:, 2*i);
                    plot(obj.Ax, cx, cy, ':.', 'Color', c, 'MarkerSize', 14);    % celá trasa
                    plot(obj.Ax, cx(k), cy(k), 'o', 'MarkerSize', 14, ...
                        'MarkerFaceColor', c, 'MarkerEdgeColor', 'w');            % aktuálny krok
                    text(obj.Ax, cx(k), cy(k) + 1.5, "H" + i, 'Color', c, ...
                        'FontWeight', 'bold', 'HorizontalAlignment', 'center');
                end
            end
            title(obj.Ax, m.Name);
            set(obj.Ax.Children, 'HitTest', 'off');   % kliky idú na osi, nie na objekty
        end

        function setRadiusLabel(obj, v)
            obj.RadiusLabel.Text = sprintf("Polomer prekážky: %.1f", v);
        end

        function setStatus(obj, msg)
            obj.StatusLabel.Text = msg;
        end
    end

    methods (Static, Access = private)
        function s = slug(name)
            s = lower(strtrim(string(name)));
            s = replace(s, ["á","ä","č","ď","é","ě","í","ĺ","ľ","ň","ó","ô","ŕ","ř","š","ť","ú","ů","ý","ž"], ...
                           ["a","a","c","d","e","e","i","l","l","n","o","o","r","r","s","t","u","u","y","z"]);
            s = regexprep(s, "[^a-z0-9]+", "_");
            s = regexprep(s, "^_+|_+$", "");
        end
    end
end