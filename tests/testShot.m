fig = figure;
ax = axes(fig);
hold(ax, 'on'); axis(ax, 'equal'); grid(ax, 'on');
xLim = [-25 25]; yLim = [-15 15];
xlim(ax, xLim); ylim(ax, yLim);

p1 = Player("Hráč 1", -20, 0, [0 0.45 0.74]);
p2 = Player("Hráč 2",  20, 3, [0.85 0.33 0.1]);
players = [p1, p2];
obs = [Obstacle(0, 6, 3), Obstacle(-8, -5, 2)];

for p = players, p.draw(ax); end
for o = obs, o.draw(ax); end

testy = ["0.075*x", "4*sin(x/3)", "x^2/20", "1/x", "system('ls')"];
for e = testy
    try
        s = Shot(e);
        s.computePath(p1, +1, obs, players, xLim, yLim);
        s.draw(ax, p1.Color);
        if isempty(s.Target)
            co = "nič";
        else
            co = class(s.Target);
        end
        fprintf("%-14s -> zasiahol: %s\n", e, co);
    catch err
        fprintf("%-14s -> chyba: %s\n", e, err.message);
    end
end