function main()
root = fileparts(mfilename('fullpath'));
addpath(root);

fig = uifigure('Name', 'BattleGraph', 'Position', [300 300 360 300]);
g = uigridlayout(fig, [6 2]);
g.RowHeight = {40, 30, 30, 30, 40, 40};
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

playBtn = uibutton(g, 'Text', 'Hrať', 'FontWeight', 'bold', ...
    'ButtonPushedFcn', @(~, ~) startGame());
playBtn.Layout.Row = 5;
playBtn.Layout.Column = [1 2];

editorBtn = uibutton(g, 'Text', 'Editor máp', ...
    'ButtonPushedFcn', @(~, ~) MapEditor(root, @refreshMaps));
editorBtn.Layout.Row = 6;
editorBtn.Layout.Column = [1 2];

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
            GameGUI(root, names, string(mapDrop.Value));
        catch err
            uialert(fig, err.message, 'Chyba');
        end
    end
end