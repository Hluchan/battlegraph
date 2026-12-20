classdef HistoryViewer < handle
    properties (SetAccess = private)
        History
        Fig
        Table
        SummaryLabel
        StatsTab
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
            obj.Fig = uifigure('Name', 'BattleGraph – História zápasov', 'Position', [200 150 1000 650]);
            g = uigridlayout(obj.Fig, [2 1]);
            g.RowHeight = {'1x', 36};

            tg = uitabgroup(g);
            t1 = uitab(tg, 'Title', 'Zápasy');
            g1 = uigridlayout(t1, [2 1]);
            g1.RowHeight = {'1x', 50};
            obj.Table = uitable(g1);
            obj.SummaryLabel = uilabel(g1, 'Text', '', 'WordWrap', 'on', 'VerticalAlignment', 'top');
            obj.StatsTab = uitab(tg, 'Title', 'Štatistiky');

            bg = uigridlayout(g, [1 3], 'Padding', 0, 'ColumnWidth', {'1x', 140, 140});
            uilabel(bg, 'Text', '');
            uibutton(bg, 'Text', 'Zmazať históriu', 'ButtonPushedFcn', @(~, ~) obj.onReset());
            uibutton(bg, 'Text', 'Zavrieť', 'ButtonPushedFcn', @(~, ~) delete(obj.Fig));
        end

        function refresh(obj)
            M = obj.History.loadMatches();
            S = obj.History.loadShots();
            obj.drawStats(M, S);

            if isempty(M)
                obj.Table.Data = table();
                obj.SummaryLabel.Text = "Zatiaľ žiadne odohrané zápasy.";
                return
            end
            T = sortrows(M, "Id", "descend");                 % najnovšie hore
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

        function drawStats(obj, M, S)
            delete(obj.StatsTab.Children);
            if isempty(M) || isempty(S)
                uilabel(obj.StatsTab, 'Text', 'Zatiaľ nie sú žiadne dáta.', 'Position', [20 20 300 30]);
                return
            end
            t = tiledlayout(obj.StatsTab, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

            % 1) výhry podľa hráča
            ax = nexttile(t);
            [names, ~, idx] = unique(M.Winner);
            bar(ax, categorical(names), accumarray(idx, 1));
            title(ax, 'Výhry');
            ylabel(ax, 'počet');

            % 2) výsledky striel podľa hráča
            ax = nexttile(t);
            players = unique(S.Player);
            results = ["hit", "obstacle", "miss"];
            counts = zeros(numel(players), numel(results));
            for i = 1:numel(players)
                for j = 1:numel(results)
                    counts(i, j) = sum(S.Player == players(i) & S.Result == results(j));
                end
            end
            bar(ax, categorical(players), counts, 'stacked');
            legend(ax, ["zásah", "prekážka", "mimo"], 'Location', 'northoutside', ...
                'Orientation', 'horizontal');
            title(ax, 'Výsledky striel');

            % 3) dĺžka dráhy striel
            ax = nexttile(t);
            histogram(ax, S.Length, 15);
            title(ax, 'Dĺžka dráhy striel');
            xlabel(ax, 'dĺžka');
            ylabel(ax, 'počet');

            % 4) presnosť v jednotlivých zápasoch
            ax = nexttile(t);
            M = sortrows(M, "Id");
            acc = arrayfun(@(id) 100 * mean(S.Result(S.MatchId == id) == "hit"), M.Id);
            plot(ax, 1:height(M), acc, '-o', 'LineWidth', 1.5);
            title(ax, 'Presnosť v zápasoch');
            xlabel(ax, 'zápas');
            ylabel(ax, 'zásahy [%]');
            ylim(ax, [0 100]);
            grid(ax, 'on');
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