function agv_node_init(nodeID)
    global K_global target_centers geometric_biases
    
    ttInitKernel('prioFP'); 
    data.nodeID = nodeID;
    data.groupID = ceil(nodeID / 4); 
    data.isMaster = (mod(nodeID - 1, 4) == 0);  % 规定每组的第1台车（ID=1, 5, 9）为 Master

    data.bias = geometric_biases(nodeID, :)'; % 提取当前车的 4x1 偏置向量
    center_pos = target_centers(data.groupID, :)'; 
    data.x_ref_absolute = [center_pos; 0; 0] + data.bias; 
    
    if data.isMaster
        data.x_ref = data.x_ref_absolute;
    else
        data.x_ref = [0;0;0;0]; % 初始为 0，依靠网络中断接收 Master 的数据来更新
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