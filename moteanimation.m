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
global agvhdl ID target1 target2 target3 xBall yBall xBall2 yBall2 xBall3 yBall3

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

agvradius = 0.8;

% 定义三组 AGV 的颜色
C1 = [0.9 0 0];    % 前机身)
C2 = [0 0 0.9];    % 中机身)
C3 = [0.9 0.9 0];  % 后机身)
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

% 绘制三个目标工位点 (利用原先的 xBall 等变量)
target1 = patch(0.8*X, 0.8*Y, [0.9 0.5 0]);  % 目标 1
target2 = patch(0.8*X, 0.8*Y, [0 0.8 0]);    % 目标 2
target3 = patch(0.8*X, 0.8*Y, [0.8 0 0.8]);  % 目标 3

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
  
  % 如果是 Master 节点，加粗显示 ID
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

global agvhdl ID target1 target2 target3 xBall yBall xBall2 yBall2 xBall3 yBall3

numAGVs = length(agvhdl);

agvradius = 0.8;
grad = 0:10:360;
X = agvradius*cos(grad*pi/180); 
Y = agvradius*sin(grad*pi/180); 

% 刷新三个目标点的位置
set(target1, 'XData', 0.8*X+xBall, 'YData', 0.8*Y+yBall);  
set(target2, 'XData', 0.8*X+xBall2, 'YData', 0.8*Y+yBall2);  
set(target3, 'XData', 0.8*X+xBall3, 'YData', 0.8*Y+yBall3);  

% 更新所有 AGV 的图形位置
for k=1:numAGVs
  agvX=[X'+u(k) 0.5*X'+u(k)];
  agvY=[Y'+u(k+numAGVs) 0.5*Y'+u(k+numAGVs)];
  
  set(agvhdl(k),'XData', agvX, 'YData', agvY);
  set(ID(k), 'Position', [u(k)-1.5*agvradius u(k+numAGVs)+1.5*agvradius]); 
end

drawnow;
sys=[];

%=============================================================================
% mdlTerminate
%=============================================================================
function sys=mdlTerminate(t,x,u)
sys = [];