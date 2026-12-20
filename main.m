function main()
root = fileparts(mfilename('fullpath'));
addpath(root);

fig = uifigure('Name', 'BattleGraph', 'Position', [300 300 380 470]);
g = uigridlayout(fig, [10 2]);
g.RowHeight = {40, 30, 30, 30, 30, 30, 40, 36, 36, 36};
g.ColumnWidth = {110, '1x'};

title = uilabel(g, 'Text', 'BattleGraph', 'FontSize', 24, ...
    'FontWeight', 'bold', 'HorizontalAlignment', 'center');
title.Layout.Column = [1 2];

uilabel(g, 'Text', 'Hráč 1:');
name1 = uieditfield(g, 'text', 'Value', 'Hráč 1');
uilabel(g, 'Text', 'Hráč 2:');
name2 = uieditfield(g, 'text', 'Value', 'Hráč 2');
uilabel(g, 'Text', 'Mapa:');
mapDrop = uidropdown(g, 'Items', {'Náhodná mapa'});
refreshMaps();
uilabel(g, 'Text', 'Životy (HP):');
hpDrop = uidropdown(g, 'Items', {'1 (rovno deathmatch)', '2', '3', '4', '5'}, ...
    'ItemsData', 1:5, 'Value', 3);
uilabel(g, 'Text', 'Náhľad dráhy:');
previewDrop = uidropdown(g, ...
    'Items', {'Ľahký (celá dráha)', 'Normálny (začiatok)', 'Ťažký (žiadny)'}, ...
    'ItemsData', [Inf 5 0], 'Value', 5);

addButton(7, 'Hrať', @(~, ~) startGame(), 'bold');
addButton(8, 'Editor máp', @(~, ~) MapEditor(root, @refreshMaps), 'normal');
addButton(9, 'História zápasov', ...
    @(~, ~) HistoryViewer(MatchHistory(fullfile(root, "data"))), 'normal');
addButton(10, 'Nápoveda', @(~, ~) GameGUI.showHelp(), 'normal');

    function addButton(row, text, callback, weight)
        b = uibutton(g, 'Text', text, 'FontWeight', weight, 'ButtonPushedFcn', callback);
        b.Layout.Row = row;
        b.Layout.Column = [1 2];
    end

    function refreshMaps()
        if ~isvalid(fig)
            return
        end
        files = dir(fullfile(root, "maps", "standard", "*.json"));
        names = erase(string({files.name}), ".json");
        mapDrop.Items = cellstr(["Náhodná mapa", names]);
    end

    function startGame()
        names = strtrim(string({name1.Value, name2.Value}));
        if any(names == "") || names(1) == names(2)
            uialert(fig, 'Zadaj dve rôzne mená.', 'Chyba');
            return
        end
        try
            GameGUI(root, names, string(mapDrop.Value), HP = hpDrop.Value, ...
                PreviewLength = previewDrop.Value, OnMapSaved = @refreshMaps);
        catch err
            uialert(fig, err.message, 'Chyba');
        end
    end
end