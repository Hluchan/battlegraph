p1 = Player("Hráč 1", 0, 0, [0 0.45 0.74]);
p2 = Player("Hráč 2", 0, 0, [0.85 0.33 0.1]);
g = Game([p1, p2], RandomMap(0), fullfile("tests", "maps"));   % mapa bez prekážok
g.start();

aim = @(s, t) sprintf("%.8f*x", (t.Y - s.Y) / abs(t.X - s.X));   % priamka do súpera
turn = 0;
while g.Phase ~= "over" && turn < 50
    turn = turn + 1;
    s = g.currentPlayer();
    t = g.opponent();
    if mod(turn, 3) == 0
        expr = "50*x";           % strela smerom hore z mapy
    else
        expr = aim(s, t);
    end
    [~, event] = g.fire(expr);
    fprintf("%2d  %-7s %-14s -> %-8s | HP %d:%d | %s\n", turn, s.Name, expr, ...
        g.Log(end).Result, p1.HP, p2.HP, event);
end
fprintf("Víťaz: %s (ťahov: %d)\n", g.Winner.Name, numel(g.Log));