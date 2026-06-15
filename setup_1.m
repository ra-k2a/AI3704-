clear; clc;

%% 定义系统物理参数与网络参数
m = 1;
Ts = 0.05;
tau = 0.02;
p = 0.15;
sigma = sqrt(p * (1 - p)); 

x0 = [-10 -10 0 0];

A = [0 0 1 0;
     0 0 0 1;
     0 0 0 0;
     0 0 0 0];

B = [0   0;
     0   0;
     1/m 0;
     0   1/m];


disp("Parameters Initialized ");


Phi    = eye(4) + A * Ts;          
Gamma0 = ((Ts - tau) * eye(4) + 1/2 * (Ts - tau)^2 * A) * B; 
Gamma1 = (tau * eye(4) + 1/2 * (Ts^2 - (Ts - tau)^2) * A) * B;        

%% 构造增广系统矩阵
n_x = size(Phi, 1);
n_u = size(Gamma0, 2);
n = n_x + n_u; 

A_bar = [Phi, Gamma0 * p + Gamma1; 
         zeros(n_u, n_x), p * eye(n_u)];
B_bar = [Gamma0 * (1 - p); 
         (1 - p) * eye(n_u)];

A_e_tilde = [zeros(n_x, n_x), Gamma0; 
             zeros(n_u, n_x), eye(n_u)];
B_e_tilde = [Gamma0; 
             eye(n_u)];

%% LMI 
X = sdpvar(n, n, 'symmetric');
Y = sdpvar(n_u, n, 'full');

% [ -X                     X*A_bar' - Y'*B_bar'        sigma*(X*A_e_tilde' + Y'*B_e_tilde') ]
% [ A_bar*X - B_bar*Y      -X                          0                                    ]
% [ sigma*(A_e_tilde*X + B_e_tilde*Y)    0             -X                                   ]

Block11 = -X;
Block12 = X * A_bar' - Y' * B_bar';
Block13 = sigma * (X * A_e_tilde' + Y' * B_e_tilde');

Block21 = A_bar * X - B_bar * Y;
Block22 = -X;
Block23 = zeros(n, n);

Block31 = sigma * (A_e_tilde * X + B_e_tilde * Y);
Block32 = zeros(n, n);
Block33 = -X;

LMI_Matrix = [Block11, Block12, Block13;
              Block21, Block22, Block23;
              Block31, Block32, Block33];

% 定义约束条件 (引入容差避免数值奇异)
epsilon = 1e-8; 
upper_bound = 10000;

% X > 0 
Constraint1 = X >= epsilon * eye(n);
%  LMI_Matrix < 0
Constraint2 = LMI_Matrix <= -epsilon * eye(3*n);
Constraint3 = X <= upper_bound * eye(n);
Constraints = [Constraint1, Constraint2, Constraint3];

%% 求解优化问题
options = sdpsettings('solver', 'sedumi', 'verbose', 1); 
sol = optimize(Constraints, [], options);

%% 结果提取与验证
if sol.problem == 0 || sol.problem == 3 || sol.problem == 4
    if sol.problem == 4
        disp('==== 触发 YALMIP 强行提取机制 (忽略数值警告) ====');
    else
        disp('==== LMI 求解成功 ====');
    end
    
    % 获取变量的数值
    X_val = value(X);
    Y_val = value(Y);
    
    % 计算反馈增益 K = Y * X^(-1)
    global K;
    K = Y_val / X_val;  % MATLAB 推荐使用矩阵右除代替 inv(X)
    
    
    disp('状态反馈增益矩阵 K =');
    disp(K);
    
    % 可选：回代验证闭环特征值
    A_cl = A_bar - B_bar * K;
    eigenvalues = eig(A_cl);
    disp('确定性闭环矩阵 A_cl 的特征值:');
    disp(eigenvalues);
    if max(abs(eigenvalues)) < 1
        disp('特征值均在单位圆内，标称系统稳定。');
        disp('正在保存纯净物理数据...');
        save('agv_pure_data.mat', 'A', 'B', 'Phi', 'Gamma0', 'Gamma1', 'Ts', 'tau', 'p', 'm', 'x0', 'K');
        yalmip('clear'); 
        clear all;
        %clear Constraint1; clear Constraint2; clear Constraint3;
        load('agv_pure_data.mat');
        
        disp('==== 物理数据已纯净加载，YALMIP 已被隔离 ====');
    else
        disp('警告：有特征值在单位圆外！');
    end
else
    disp('==== LMI 求解失败 ====');
    disp(sol.info);
    disp('请检查系统参数矩阵是否具有可控性，或尝试减小丢包率/时延。');
end


