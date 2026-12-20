fig = figure;
ax = axes(fig);
hold(ax, 'on'); axis(ax, 'equal'); grid(ax, 'on');
xlim(ax, [-25 25]); ylim(ax, [-15 15]);

p1 = Player("Hráč 1", -20, 0, [0 0.45 0.74]);
p2 = Player("Hráč 2",  20, 3, [0.85 0.33 0.1]);
obs = [Obstacle(0, 0, 3), Obstacle(-8, 5, 2)];

p1.draw(ax);
p2.draw(ax);
for o = obs
    o.draw(ax);
end

disp(obs(1).collides(1, 1))   % má vypísať 1
disp(obs(1).collides(5, 5))   % má vypísať 0
