function h = viz_fsLR_surf(surfhelp,data,hemi,viewangle,cmap,clipvals)

if ~iscolumn(data)
    if isrow(data)
        data = data(:) ; 
    else
        error('data must be vector plz')
    end
end

% harcode in some fsLR lengths
lens.lh = 29696 ; 
lens.rh = 29716 ; 
lens.fs_LR_hemi = 32492 ; 
lens.lhrh = lens.lh + lens.rh ;

datalen = length(data) ; 

% figure out the hemi
if nargin < 3
    % figure out hemi based on data length
    if datalen == lens.lh
        hemi = 'lh' ;
    elseif datalen == lens.rh
        hemi = 'rh' ;
    elseif datalen == lens.lhrh
        error('need to provide hemi please')
    elseif datalen == lens.fs_LR_hemi
        error('need to provide hemi please')
        % plotinds = 1:lens.fs_LR_hemi ; 
    else
        error('problematic data length provided')
    end
end

% move the inds up potentially, if plotting right side
plotinds = surfhelp.(hemi).inds-surfhelp.(hemi).inds(1)+1 ;

if datalen == lens.lhrh
    if strcmp(hemi,'lh')
        datainds = 1:lens.lh ; 
    else
        datainds = lens.lh+1:lens.lhrh ; 
    end
elseif datalen == lens.fs_LR_hemi
    datainds = plotinds ; 
elseif datalen == lens.fs_LR_hemi*2
    if strcmp(hemi,'lh')
        datainds = plotinds ; 
    else
        datainds = plotinds+lens.fs_LR_hemi ; 
    end
elseif datalen == lens.lh || datalen == lens.rh 
    datainds = 1:length(plotinds) ; 
else
    datainds = surfhelp.(hemi).inds ; 
end
   
% figure out the view
if ~exist('viewangle','var') || isempty(viewangle)
    % if not provide, just default to lateral views of hemi
    if strcmp(hemi,'lh')
        viewangle = [ -90 0 ] ;
    elseif strcmp(hemi,'rh')
        viewangle = [ 90 0 ] ;
    else
        viewangle = [ 0 0 ] ;
    end
end
% fixup any single views by setting second angle to 0
if isscalar(viewangle)
    viewangle = [viewangle 0] ; 
end

if ~exist('cmap','var') || isempty(cmap)
    cmap = parula(100) ; 
end
ncolorbin = size(cmap,1) ; 
ncmap = size(cmap,3) ; 
if  ncmap > 2
    error('can only do max 2 colormaps')
end
if ncmap==2
    warning('two colormaps detected, will do pos/neg clipping')
end

getfinite = @(x_) x_(isfinite(x_)) ; 
if ~exist('clipvals','var') || isempty(clipvals)
    if ncmap==2
        error('need clip vals if you doing two colormaps')
    end
    clipvals = [ min(getfinite(data(datainds)),[],'omitnan') ...
        max(getfinite(data(datainds)),[],'omitnan') ] ; 
end
if ~isempty(clipvals)
    if ~all(size(clipvals) == [ 1 2 ]) 
        error('clip is wrong size')
    end
end
if ~isfinite(clipvals)
    error('need finite clip vals')
end

%% setup color inds

% initialize 
plotdata = nan(size(surfhelp.(hemi).surf.vertices,1),ncmap) ; 

coloredges = zeros(ncolorbin+1,ncmap) ; 
colorinds = zeros(length(plotdata),ncmap) ; 
cmap_tmp = [] ; 

for idx = 1:ncmap

    if idx == 2
        cv = fliplr(-clipvals) ; 
    else
        cv = clipvals ; 
    end

    % potentially clip the data
    plotdata(plotinds,idx) = clipwinf(data(datainds),cv(1),cv(2)) ; 
    
    % grab the non nan data -- there might be nan even in the input data
    % and find edges and then bin 
    nedges = ncolorbin+1 ; 
    coloredges(:,idx) = linspace(cv(1),cv(2)+eps,nedges) ; 
    colorinds(:,idx) = discretize(plotdata(plotinds,idx),sort(coloredges(:,idx))) ; 

    % % make the inds 0
    % colorinds(isnan(plotdata)) = 0 ;
    % % and now shift the colormap 'up' 1, to account for 0's
    % colorinds = colorinds+1 ; 
    
    % now account for index of colormap
    colorinds(:,idx) = colorinds(:,idx) + ( (idx-1)*ncolorbin )  ; 

    % separate out the nan's and the inf's 
    colorinds(isnan(plotdata(plotinds,idx)),idx) = -1 ;
    colorinds(isinf(plotdata(plotinds,idx)),idx) = 0 ;

    % stack the colormap
    cmap_tmp = [ cmap_tmp ; cmap(:,:,idx) ] ; %#ok<AGROW>

end

% if we had multiple colormaps, select the column we getting the color from
if ncmap>1
    pick_clip = isfinite(data(datainds)) & (data(datainds)<0) ; % less than zero
    pick_clip = single(pick_clip)+1; % make inds
    % new colorinds
    colorinds = arrayfun(@(i_) colorinds(i_,pick_clip(i_)), 1:length(pick_clip)) ; 
end

% unroll the colorinds
colorinds = colorinds(:) ; 
% make stacked cmap_tmp the cmap
cmap = cmap_tmp ; 

% and now shift the colormap 'up' 2, to account for -1, and 0's
colorinds = colorinds+2 ; 

%% plot the surface

hold off
h = patch('faces',surfhelp.(hemi).surf.faces,...
                'vertices', surfhelp.(hemi).surf.vertices, ...
                'facevertexcdata',colorinds,...
                'facecolor','flat', ...
                'edgecolor','none');

% do direct color mapping
h.CDataMapping = "direct" ; 
cmap = [0.5 0.5 0.5 ; 0.8 0.8 0.8; cmap ] ; 
colormap(gca,cmap)

% make the surface look cool
view(gca,3)
axis equal
axis off
view(viewangle(1),viewangle(2))
material dull
camlight headlight
lighting gouraud

end 

% clip = @(x_,low,upp) max(min(x_,upp,'includenan'),low,'includenan') ; 
function out = clipwinf(x_,low,upp)

pos_inf = x_ == inf ; 
neg_inf = x_ == -inf ;

out = max(min(x_,upp,'includenan'),low,'includenan') ; 
out(pos_inf) = inf ; 
out(neg_inf) = -inf ; 

end
