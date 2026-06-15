clear functions
disp('--- 加载全局多 AGV 配置 ---');
load('agv_pure_data0.mat', 'K', 'Ts', 'm');

% rand('state',0);
% rand;
global K_global;
K_global = K;

global target_centers; % 前、中、后机身的期望工位中心点
target_centers = [-15, 20; 
                  0, 20; 
                  15, 20];

global part_initial_centers; % 零件当前的初始散落位置
% 假设零件分别在 (5, 10), (15, 10), (25, 10)
part_initial_centers = [ -15, 10; 
                        0, -5; 
                        5, 15];


% 将每组 4 台 AGV 围绕结构件中心形成一个边长为 2L 的矩形阵列
L = 2; 
base_bias = [ -L,  L, 0, 0;  
             L,  L, 0, 0;   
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
    xInit(i) =  2 * i -13;     % X 方向错开
    yInit(i) = 0; % Y 方向按组别错开
    X0_all(i, :) = [xInit(i), yInit(i), 0, 0];
end

global global_positions;
global_positions = zeros(12, 2);

disp('--- 全局配置加载完毕 ---');

