% ===== 智能数据提取阶段 =====

% 1. 自动剥离 x_agv1 数据
if isa(out.x_agv1, 'timeseries')
    x_data = out.x_agv1.Data;
    t = out.x_agv1.Time; % 如果是 timeseries，直接用其自带的时间轴
else
    x_data = out.x_agv1;
    t = out.tout;
end

% 2. 自动剥离 u_agv1 数据
if isa(out.u_agv1, 'timeseries')
    u_data = out.u_agv1.Data;
else
    u_data = out.u_agv1;
end

% 3. 维度核对（排查 C 矩阵错误）
% 如果数据是按行排列的（例如 4xN），则转置为 Nx4
if size(x_data, 1) == 4 && size(x_data, 2) > 4
    x_data = x_data'; 
end
if size(u_data, 1) == 2 && size(u_data, 2) > 2
    u_data = u_data';
end

if size(x_data, 2) < 4
    error('致命错误：采集到的状态信号仅有 %d 维！请返回 Simulink，双击 State-Space 模块，将 C 矩阵改为 eye(4) 并重新运行仿真。', size(x_data, 2));
end

% 4. 安全提取各维数据
px = x_data(:, 1);
py = x_data(:, 2);
vx = x_data(:, 3);
vy = x_data(:, 4);

ux = u_data(:, 1);
uy = u_data(:, 2);

% ===== 绘图阶段 =====
figure('Name', 'AGV 1 控制性能分析', 'Position', [100, 100, 1200, 800]);

% 1. 绘制二维平面轨迹图 (XY Trajectory)
subplot(2, 2, 1);
plot(px, py, 'b-', 'LineWidth', 2);
hold on;
plot(px(1), py(1), 'ro', 'MarkerSize', 8, 'MarkerFaceColor', 'r'); % 起点
plot(10, 20, 'k*', 'MarkerSize', 10); % 终点
grid on;
title('AGV 平面移动轨迹 (XY Plane)');
xlabel('X 位置 (m)');
ylabel('Y 位置 (m)');
legend('实际轨迹', '起始点', '期望工位', 'Location', 'best');

% 2. 绘制位置状态随时间的收敛曲线
subplot(2, 2, 2);
plot(t, px, 'b-', 'LineWidth', 1.5); hold on;
plot(t, py, 'r-', 'LineWidth', 1.5);
yline(10, 'b--', 'X期望位置');
yline(20, 'r--', 'Y期望位置');
grid on;
title('位置状态响应 (Position vs Time)');
xlabel('时间 (s)');
ylabel('位置 (m)');
legend('X轴位置 (p_x)', 'Y轴位置 (p_y)', 'Location', 'best');

% 3. 绘制速度状态随时间的收敛曲线
subplot(2, 2, 3);
plot(t, vx, 'b-', 'LineWidth', 1.5); hold on;
plot(t, vy, 'r-', 'LineWidth', 1.5);
grid on;
title('速度状态响应 (Velocity vs Time)');
xlabel('时间 (s)');
ylabel('速度 (m/s)');
legend('X轴速度 (v_x)', 'Y轴速度 (v_y)', 'Location', 'best');

% 4. 绘制控制输入（加速度指令）随时间的曲线
subplot(2, 2, 4);
plot(t, ux, 'b-', 'LineWidth', 1.5); hold on;
plot(t, uy, 'r-', 'LineWidth', 1.5);
yline(3, 'k--', '限幅上限');  
yline(-3, 'k--', '限幅下限');
grid on;
title('控制输入 / 加速度 (Control Input vs Time)');
xlabel('时间 (s)');
ylabel('加速度 (m/s^2)');
legend('X轴指令 (u_x)', 'Y轴指令 (u_y)', 'Location', 'best');