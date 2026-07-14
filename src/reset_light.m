function reset_light(ax)
    delete(findall(ax, 'Type', 'light'));
    lighting(ax, 'gouraud');
    camlight(ax, 'headlight');
end