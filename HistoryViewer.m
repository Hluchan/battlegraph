classdef HistoryViewer < handle
    properties (SetAccess = private)
        History
        Fig
        Table
        SummaryLabel
    end

    methods
        function obj = HistoryViewer(history)
            obj.History = history;
            obj.buildUI();
            obj.refresh();
        end
    end

    methods (Access = private)
        function buildUI(obj)
            obj.Fig = uifigure('Name', 'BattleGraph – História zápasov', 'Position', [200 200 900 500]);
            g = uigridlayout(obj.Fig, [3 1]);
            g.RowHeight = {'1x', 50, 36};
            obj.Table = uitable(g);
            obj.SummaryLabel = uilabel(g, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top');
            bg = uigridlayout(g, [1 3], 'Padding', 0, 'ColumnWidth', {'1x', 140, 140});
            uilabel(bg, 'Text', '');
            uibutton(bg, 'Text', 'Zmazať históriu', 'ButtonPushedFcn', @(~, ~) obj.onReset());
            uibutton(bg, 'Text', 'Zavrieť', 'ButtonPushedFcn', @(~, ~) delete(obj.Fig));
        end

        function refresh(obj)
            T = obj.History.loadMatches();
            if isempty(T)
                obj.Table.Data = table();
                obj.SummaryLabel.Text = "Zatiaľ žiadne odohrané zápasy.";
                return
            end
            T = sortrows(T, "Id", "descend");                 % najnovšie hore
            show = T(:, ["Date", "Player1", "Player2", "Winner", "Map", "DeathmatchMap", "Turns"]);
            show.Properties.VariableNames = ["Dátum", "Hráč 1", "Hráč 2", "Víťaz", ...
                "Mapa", "Deathmatch", "Ťahy"];
            obj.Table.Data = show;

            [names, ~, idx] = unique(T.Winner);
            wins = accumarray(idx, 1);
            [wins, order] = sort(wins, 'descend');
            names = names(order);
            obj.SummaryLabel.Text = "Zápasov: " + height(T) + ".   Výhry: " + ...
                strjoin(names + " " + wins, ", ");
        end

        function onReset(obj)
            sel = uiconfirm(obj.Fig, "Naozaj zmazať celú históriu zápasov?", "História", ...
                'Options', {'Zmazať', 'Zrušiť'}, 'DefaultOption', 2);
            if sel == "Zmazať"
                obj.History.reset();
                obj.refresh();
            end
        end
    end
end
