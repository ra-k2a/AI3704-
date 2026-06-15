function agv_node_init(nodeID)
    global K_global  geometric_biases part_initial_centers
    
    ttInitKernel('prioFP'); 
    data.nodeID = nodeID;
    data.groupID = ceil(nodeID / 4); 
    data.isMaster = (mod(nodeID - 1, 4) == 0);  % 规定每组的第1台车（ID=1, 5, 9）为 Master
    data.bias = geometric_biases(nodeID, :)'; % 提取当前车的 4x1 偏置向量
    data.task_phase = 1;   % 阶段1：前往零件； 阶段2：搬运至终点

    if data.isMaster
        data.wait_counter = 0; % 模拟"装载零件"的停顿时间
        part_pos = part_initial_centers(data.groupID, :)'; 
        data.x_ref_absolute = [part_pos; 0; 0] + data.bias; 
        data.x_ref = data.x_ref_absolute;
    else
        data.x_ref = [0;0;0;0]; 
    end
    
    data.K = K_global;
    data.u_prev = [0; 0];
    data.last_rx_time = 0;
    
    %ttCreatePeriodicTask('agv_ctrl_task', 0, 0.05, 'agvCtrlcode', data);
    %ttCreateHandler('network_handler', 1, 'agvMsgRcv', data);
    %ttAttachNetworkHandler(1, 'network_handler');
    offset = (data.groupID - 1) * 0.01; 
    ttCreatePeriodicTask('agv_ctrl_task', offset, 0.05, 'agvCtrlcode', data);
end