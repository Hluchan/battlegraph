p1 = Player("Hráč 1", 0, 0, [0 0.45 0.74]);
p2 = Player("Hráč 2", 0, 0, [0.85 0.33 0.1]);
players = [p1, p2];

% náhodná a predvytvorená mapa: hráči rozmiestnení náhodne
maps = {RandomMap(8), StandardMap(fullfile("maps", "standard", "kanon.json"))};
for i = 1:numel(maps)
    m = maps{i};
    ax = axes(figure);
    m.placePlayers(players, 0);
    m.draw(ax);
    for p = players, p.draw(ax); end
    title(ax, m.Name);
    fprintf("%s: vzdialenosť hráčov %.1f\n", m.Name, hypot(p1.X - p2.X, p1.Y - p2.Y));
end

% deathmatch: hráči sa po každom misse priblížia
ax = axes(figure);
dm = DeathmatchMap(fullfile("maps", "deathmatch", "arena.json"));
for miss = 0:5
    dm.placePlayers(players, miss);
    dm.draw(ax);
    for p = players, p.draw(ax); end
    title(ax, dm.Name + " – miss " + miss);
    pause(1);
end

% relocate: presunie sa len Hráč 2
m = maps{2};
m.placePlayers(players, 0);
pred = [p1.X p1.Y p2.X p2.Y];
m.relocate(p2, players);
po = [p1.X p1.Y p2.X p2.Y];
fprintf("Hráč 1 sa nepohol: %d, Hráč 2 sa presunul: %d\n", ...
    isequal(pred(1:2), po(1:2)), ~isequal(pred(3:4), po(3:4)));
