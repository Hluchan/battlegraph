function main()
root = fileparts(mfilename('fullpath'));
addpath(root);

fig = uifigure('Name', 'BattleGraph', 'Position', [300 300 380 390]);
g = uigridlayout(fig, [8 2]);
g.RowHeight = {40, 30, 30, 30, 30, 40, 36, 36};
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
uilabel(g, 'Text', 'Náhľad dráhy:');
previewDrop = uidropdown(g, ...
    'Items', {'Ľahký (celá dráha)', 'Normálny (začiatok)', 'Ťažký (žiadny)'}, ...
    'ItemsData', [Inf 5 0], 'Value', 5);

playBtn = uibutton(g, 'Text', 'Hrať', 'FontWeight', 'bold', ...
    'ButtonPushedFcn', @(~, ~) startGame());
playBtn.Layout.Row = 6;
playBtn.Layout.Column = [1 2];

editorBtn = uibutton(g, 'Text', 'Editor máp', ...
    'ButtonPushedFcn', @(~, ~) MapEditor(root, @refreshMaps));
editorBtn.Layout.Row = 7;
editorBtn.Layout.Column = [1 2];

helpBtn = uibutton(g, 'Text', 'Nápoveda', ...
    'ButtonPushedFcn', @(~, ~) GameGUI.showHelp());
helpBtn.Layout.Row = 8;
helpBtn.Layout.Column = [1 2];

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
            GameGUI(root, names, string(mapDrop.Value), previewDrop.Value);
        catch err
            uialert(fig, err.message, 'Chyba');
        end
    end
end