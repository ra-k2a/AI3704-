function [exectime, data] = agvMsgRcv(seg, data)
switch seg
    case 1
        msg = ttGetMsg(1);
        if ~isempty(msg)
            formation_center = msg;
            % Slave 根据接收到的中心坐标，叠加上自身的几何偏置
            data.x_ref = formation_center + data.bias;
            data.last_rx_time = ttCurrentTime; % 记录成功接收的时间戳
        end
        exectime = 0.0005; % 设置极小的网络中断处理时间
        
    case 2
        exectime = -1; 
end