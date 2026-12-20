classdef MatchHistory < handle
    properties (SetAccess = private)
        Folder (1,1) string
    end

    properties (Dependent)
        MatchesFile
        ShotsFile
    end

    methods
        function obj = MatchHistory(folder)
            obj.Folder = folder;
        end

        function f = get.MatchesFile(obj)
            f = fullfile(obj.Folder, "matches.csv");
        end

        function f = get.ShotsFile(obj)
            f = fullfile(obj.Folder, "shots.csv");
        end

        function record(obj, game)
            if ~isfolder(obj.Folder)
                mkdir(obj.Folder);
            end
            now_ = datetime("now");
            id = string(now_, "yyyyMMdd-HHmmss");
            log = struct2table(game.Log, 'AsArray', true);

            names = [game.Players.Name];
            hits = arrayfun(@(n) sum(log.Player == n & log.Result == "hit"), names);
            dm = "-";
            if isa(game.Map, "DeathmatchMap")
                dm = game.Map.Name;
            end

            match = table(id, string(now_, "yyyy-MM-dd HH:mm"), names(1), names(2), ...
                game.Winner.Name, game.NormalMap.Name, dm, height(log), hits(1), hits(2), ...
                'VariableNames', ["Id", "Date", "Player1", "Player2", "Winner", ...
                "Map", "DeathmatchMap", "Turns", "Hits1", "Hits2"]);
            shots = [table(repmat(id, height(log), 1), (1:height(log))', ...
                'VariableNames', ["MatchId", "Turn"]), log];

            MatchHistory.append(match, obj.MatchesFile);
            MatchHistory.append(shots, obj.ShotsFile);
        end

        function T = loadMatches(obj)
            T = MatchHistory.read(obj.MatchesFile);
        end

        function T = loadShots(obj)
            T = MatchHistory.read(obj.ShotsFile);
        end

        function reset(obj)
            if isfile(obj.MatchesFile)
                delete(obj.MatchesFile);
            end
            if isfile(obj.ShotsFile)
                delete(obj.ShotsFile);
            end
        end
    end

    methods (Static, Access = private)
        function append(T, file)
            % hlavička sa zapíše len pri vytvorení súboru
            if isfile(file)
                writetable(T, file, "WriteMode", "append", ...
                    "WriteVariableNames", false, "Encoding", "UTF-8");
            else
                writetable(T, file, "Encoding", "UTF-8");
            end
        end

        function T = read(file)
            if ~isfile(file)
                T = table();
                return
            end
            opts = detectImportOptions(file, "Delimiter", ",", "Encoding", "UTF-8");
            textVars = opts.VariableNames(strcmp(opts.VariableTypes, 'char'));
            idVars = intersect({'Id', 'MatchId'}, opts.VariableNames);
            opts = setvartype(opts, unique([textVars, idVars]), 'string');
            T = readtable(file, opts);
        end
    end
end
