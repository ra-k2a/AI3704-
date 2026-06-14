clear functions
disp('--- 加载全局多 AGV 配置 ---');
load('agv_pure_data.mat', 'K', 'Ts', 'm');

% rand('state',0);
% rand;
global K_global;
K_global = K;

global target_centers; % 前、中、后机身的期望工位中心点
target_centers = [10, 20; 
                  20, 20; 
                  30, 20];


% 将每组 4 台 AGV 围绕结构件中心形成一个边长为 2L 的矩形阵列
L = 2; 
base_bias = [ L,  L, 0, 0;  
             -L,  L, 0, 0;   
             -L, -L, 0, 0;  
              L, -L, 0, 0];  

global geometric_biases
geometric_biases = repmat(base_bias, 3, 1); 

global xInit yInit X0_all
xInit = zeros(1, 12);
yInit = zeros(1, 12);
X0_all = zeros(12, 4);

% 让 12 台车在起跑线上排成三列，避免重叠
for i = 1:12
    xInit(i) = mod(i-1, 4) * 3;     % X 方向错开
    yInit(i) = floor((i-1)/4) * 3; % Y 方向按组别错开
    X0_all(i, :) = [xInit(i), yInit(i), 0, 0];
end

disp('--- 全局配置加载完毕 ---');

