function [exectime, data] = agvCtrlcode(seg, data)

if (ttCurrentTime - data.last_rx_time) > 0.051  % ZOH
    data.x_ref = data.x_ref; 
end

switch seg
    case 1
        if ~data.isMaster
            msg = ttGetMsg(1);
            while ~isempty(msg)
                sender_groupID = msg(1);
                payload = msg(2:end);

                if sender_groupID == data.groupID
                    data.x_ref = payload + data.bias;
                    data.last_rx_time = ttCurrentTime;
                end
                msg = ttGetMsg(1);
            end
        end

        px = ttAnalogIn(1); py = ttAnalogIn(2);
        vx = ttAnalogIn(3); vy = ttAnalogIn(4);
        data.x_current = [px; py; vx; vy];
        e = data.x_current - data.x_ref;

        Z = [e; data.u_prev];
        u_computed = -data.K * Z;

        data.u_current = [max(min(u_computed(1), 3), -3); 
                          max(min(u_computed(2), 3), -3)];
        
        exectime = 0.001;
        ttSetNextSegment(2);
        
    case 2
        ttAnalogOut(1, data.u_current(1));
        ttAnalogOut(2, data.u_current(2));
        
        data.u_prev = data.u_current;

        if data.isMaster
            msg_data = [data.groupID; data.x_ref_absolute - data.bias]; 
            ttSendMsg([1, 0], msg_data, 4000); 
        end

        ttSetNextSegment(1);
        exectime = 0;
end