function [sys,x0,str,ts]=moteanimation(t,x,u,flag,params,xInit,yInit)

%ANIMATION S-function for animating the motion of the AGVs.

switch flag
    case 0
  [sys,x0,str,ts] = mdlInitializeSizes(params,xInit,yInit);
 case 2
  sys = mdlUpdate(t,x,u);
 case 3
  sys = mdlOutputs(t,x,u);
 case 9
  sys = mdlTerminate(t,x,u);
 otherwise
  error(['Unhandled flag = ',num2str(flag)]);
end

%=============================================================================
% mdlInitializeSizes
%=============================================================================

function [sys,x0,str,ts]=mdlInitializeSizes(params,xInit,yInit)

% 保留 target1, target2, target3 用于显示期望工位中心
global agvhdl ID target1 target2 target3 xBall yBall xBall2 yBall2 xBall3 yBall3 part1 part2 part3
global target_centers part_initial_centers part_grabbed

% Read parameters
numAGVs = 12;
ts = params(2);
xmax = params(3);
ymax = params(4);

% Initialize the figure for use with this simulation
figure(1),clf;
title('AGV Assembly Coordination');
set(gcf,'Renderer','OpenGL');
set(gcf,'Position',[0 20 550 800]) 
grid on
set(gca,'Xlim',[-xmax xmax],'Ylim',[-ymax ymax],'nextplot','add');
set(gca,'XTickLabel',[]);
set(gca,'YTickLabel',[]);
set(gca, 'XTick', [-xmax+0.5 0 xmax-0.5]);
set(gca, 'YTick', [-ymax+3 0 ymax-3]);

% 导入背景图片 (可以替换为你们车间的背景图)
backgroundImagePath = 'bg.png';  
if exist(backgroundImagePath, 'file')
    img = imread(backgroundImagePath);
    img = flipud(img);  % 垂直翻转以匹配坐标系
    image([-xmax xmax], [-ymax ymax], img);  
    set(gca, 'Layer', 'top');  
else
    set(gca,'Color',[1 1 1]);
    % 屏蔽警告，保持终端清爽
    warning(['背景图片 ' backgroundImagePath ' 未找到，使用默认颜色背景']);
end

agvradius = 0.5;

% 定义三组 AGV 的颜色
C1 = [0.9 0 0];    % 前机身
C2 = [0 0 0.9];    % 中机身
C3 = [0.9 0.9 0];  % 后机身
C_gray = [0.2 0.2 0.2];

for k=1:3
  Cteam1(1,1,k)=C1(k);
  Cteam2(1,1,k)=C2(k);
  Cteam3(1,1,k)=C3(k);
  Cteam1(1,2,k)=C_gray(k);
  Cteam2(1,2,k)=C_gray(k);
  Cteam3(1,2,k)=C_gray(k);
end
  
grad = 0:10:360;
X = agvradius*cos(grad*pi/180); 
Y = agvradius*sin(grad*pi/180);

part_grabbed = [0, 0, 0];

% 绘制三个目标工位点 (利用原先的 xBall 等变量)
target1 = patch(1.8*X + target_centers(1,1), 1.8*Y + target_centers(1,2), [0.9 0.9 0.9], 'EdgeColor', 'k', 'LineStyle', '--');
target2 = patch(1.8*X + target_centers(2,1), 1.8*Y + target_centers(2,2), [0.9 0.9 0.9], 'EdgeColor', 'k', 'LineStyle', '--');
target3 = patch(1.8*X + target_centers(3,1), 1.8*Y + target_centers(3,2), [0.9 0.9 0.9], 'EdgeColor', 'k', 'LineStyle', '--');

text(target_centers(1,1), target_centers(1,2) + 2.5, '前机身', 'Color', C1, 'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
text(target_centers(2,1), target_centers(2,2) + 2.5, '中机身', 'Color', C2, 'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');
text(target_centers(3,1), target_centers(3,2) + 2.5, '后机身', 'Color', C3, 'FontSize', 11, 'FontWeight', 'bold', 'HorizontalAlignment', 'center');

part1 = patch(1.2*X + part_initial_centers(1,1), 1.2*Y + part_initial_centers(1,2), C1, 'FaceAlpha', 0.8);
part2 = patch(1.2*X + part_initial_centers(2,1), 1.2*Y + part_initial_centers(2,2), C2, 'FaceAlpha', 0.8);
part3 = patch(1.2*X + part_initial_centers(3,1), 1.2*Y + part_initial_centers(3,2), C3, 'FaceAlpha', 0.8);

% 兜底初始化，防止全局变量未就绪
if isempty(xBall),  xBall = 10; yBall = 20; end
if isempty(xBall2), xBall2 = 20; yBall2 = 20; end
if isempty(xBall3), xBall3 = 30; yBall3 = 20; end

% 初始化 12 台 AGV 的图形句柄
for k = 1:numAGVs
  agvX=[X'+xInit(k) 0.5*X'+xInit(k)];
  agvY=[Y'+yInit(k) 0.5*Y'+yInit(k)];
  
  if (k <= 4)
      C = Cteam1;
  elseif (k <= 8)
      C = Cteam2;
  else
      C = Cteam3;
  end
  
  agvhdl(k) = patch(agvX, agvY, C);
  ID(k) = text(xInit(k)-1.5*agvradius, yInit(k)+1.5*agvradius, num2str(k));
  
  if mod(k-1, 4) == 0
      set(ID(k), 'FontWeight', 'bold', 'FontSize', 12, 'Color', 'k');
  end
end

sizes = simsizes;
sizes.NumContStates  = 0;
sizes.NumDiscStates  = 0;          
sizes.NumOutputs     = 0;
sizes.NumInputs      = 2*numAGVs; % x and y 
sizes.DirFeedthrough = 0;
sizes.NumSampleTimes = 1;   

sys = simsizes(sizes);

x0  = [];
str = [];
ts  = [ts 0]; % Hybrid block

%=============================================================================
% mdlOutputs
%=============================================================================
function [sys]=mdlOutputs(t,x,u)
sys = [];

%=============================================================================
% mdlUpdate
%=============================================================================
function [sys]=mdlUpdate(t,x,u)

global agvhdl ID part1 part2 part3      
global  part_initial_centers part_grabbed

persistent last_draw_t;
if isempty(last_draw_t)
    last_draw_t = -1;
end
% 如果距离上次刷新还不到 0.05s（仿真时间），直接跳过渲染，极大节约算力
if (t - last_draw_t) < 0.05
    sys = [];
    return;
end
last_draw_t = t;

numAGVs = length(agvhdl);
agvradius = 0.5;
grad = 0:10:360;
X = agvradius*cos(grad*pi/180); 
Y = agvradius*sin(grad*pi/180); 

% 更新所有 AGV 的图形位置
for k=1:numAGVs
  agvX=[X'+u(k) 0.5*X'+u(k)];
  agvY=[Y'+u(k+numAGVs) 0.5*Y'+u(k+numAGVs)];
  
  set(agvhdl(k),'XData', agvX, 'YData', agvY);
  set(ID(k), 'Position', [u(k)-1.5*agvradius u(k+numAGVs)+1.5*agvradius]); 
end

cx1 = mean(u(1:4));           cy1 = mean(u(numAGVs+1:numAGVs+4));
cx2 = mean(u(5:8));           cy2 = mean(u(numAGVs+5:numAGVs+8));
cx3 = mean(u(9:12));          cy3 = mean(u(numAGVs+9:numAGVs+12));

centers_x = [cx1, cx2, cx3];
centers_y = [cy1, cy2, cy3];
parts_hdl = [part1, part2, part3];

for i = 1:3
    if part_grabbed(i) == 0
        dist = norm([centers_x(i), centers_y(i)] - part_initial_centers(i, :));
        if dist < 0.5
            part_grabbed(i) = 1; % 触发抓取
        end
    end

    if part_grabbed(i) == 1
        set(parts_hdl(i), 'XData', 1.2*X + centers_x(i), 'YData', 1.2*Y + centers_y(i));
    else
        set(parts_hdl(i), 'XData', 1.2*X + part_initial_centers(i,1), 'YData', 1.2*Y + part_initial_centers(i,2));
    end
end

drawnow;
sys=[];

%=============================================================================
% mdlTerminate
%=============================================================================
function sys=mdlTerminate(t,x,u)
sys = [];