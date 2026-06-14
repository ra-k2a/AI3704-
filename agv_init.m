function agv_init
    try
        disp('--- 开始执行 agv_init ---');
        
        % 原始的初始化逻辑
        ttInitKernel('prioFP'); 
        data.nodeID = 1;
        data.x_ref = [10; 20; 0; 0]; 
        data.u_prev = [0; 0];        
        data.last_rx_time = 0;       
        ttCreatePeriodicTask('agv_ctrl_task', 0, 0.05, 'agvCtrlcode', data);
        
        disp('--- agv_init 执行成功 ---');
    catch ME
        % 拦截器：在 C++ 吞掉错误前强行打印真凶
        disp('!!! 抓到真正的报错源头了 !!!');
        disp(['错误信息: ', ME.message]);
        disp('调用层级 (Stack Trace):');
        for i = 1:length(ME.stack)
            fprintf('文件: %s\n函数: %s\n行数: %d\n-----------------\n', ...
                ME.stack(i).file, ME.stack(i).name, ME.stack(i).line);
        end
    end
end