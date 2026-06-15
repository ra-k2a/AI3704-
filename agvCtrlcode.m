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
                sender_task_phase = msg(2);
                payload = msg(3:end);

                if sender_groupID == data.groupID
                    if data.task_phase == 1 && sender_task_phase == 2
                        disp(['Slave ', num2str(data.nodeID), ' (组', num2str(data.groupID), ') 收到阶段 2 指令！']);
                    end
                    data.x_ref = payload + data.bias;
                    data.task_phase = sender_task_phase;
                    data.last_rx_time = ttCurrentTime;
                end
                msg = ttGetMsg(1);
            end
        end

        px = ttAnalogIn(1); py = ttAnalogIn(2);
        vx = ttAnalogIn(3); vy = ttAnalogIn(4);
        data.x_current = [px; py; vx; vy];
        global global_positions;
        global_positions(data.nodeID, :) = [px, py];

        if data.isMaster
            pos_error = norm(data.x_current(1:2) - data.x_ref_absolute(1:2));
            vel_error = norm(data.x_current(3:4));
            
            if data.task_phase == 1
                %disp(['组 ', num2str(data.groupID), ' PosErr: ', num2str(pos_error), ' VelErr: ', num2str(vel_error)]);
                if pos_error < 0.2 && vel_error < 0.05
                    data.wait_counter = data.wait_counter + 1;
                    if data.wait_counter > 20
                        data.task_phase = 2; % stage2
                        global target_centers;
                        final_pos = target_centers(data.groupID, :)';
                        data.x_ref_absolute = [final_pos; 0; 0] + data.bias;
                        data.x_ref = data.x_ref_absolute; 
                        disp(['组 ', num2str(data.groupID), ' 已取到零件，前往装配工位！']);
                    end
                end
            end
        end

        e = data.x_current - data.x_ref;
        Z = [e; data.u_prev];
        u_computed = -data.K * Z;

        u_rep_total = [0; 0];
        d0 = 1.5; 
        eta = 15; % 斥力增益
        
        for i = 1:12
            if i ~= data.nodeID
                p_other = global_positions(i, :);
                if norm(p_other) > 0.1 
                    d_vec = [px - p_other(1); py - p_other(2)]; 
                    d = norm(d_vec);
                    if d > 0.01 && d < d0
                        n_vec = d_vec / d; 
                        u_rep_single = eta * (1/d - 1/d0) * (1/d^2) * n_vec;
                        u_rep_total = u_rep_total + u_rep_single;
                    end
                end
            end
        end

        u_sync_total = [0; 0];
        if data.task_phase == 2
            kc = 0.5;
            start_id = (data.groupID - 1) * 4 + 1;
            end_id = start_id + 3;
            
            global geometric_biases; 
            
            for j = start_id : end_id
                if j ~= data.nodeID
                    p_member = global_positions(j, :);
                    if norm(p_member) > 0.1
                        my_center = [px; py] - data.bias(1:2);
                        member_bias = geometric_biases(j, 1:2)';
                        member_center = p_member' - member_bias;
                        u_sync_total = u_sync_total - kc * (my_center - member_center);
                    end
                end
            end
        end

        u_computed = u_computed + u_rep_total + u_sync_total;

        data.u_current = [max(min(u_computed(1), 3), -3); 
                          max(min(u_computed(2), 3), -3)];
        
        exectime = 0.001;
        ttSetNextSegment(2);
        
    case 2
        ttAnalogOut(1, data.u_current(1));
        ttAnalogOut(2, data.u_current(2));
        
        data.u_prev = data.u_current;

        if data.isMaster
            msg_data = [data.groupID; data.task_phase; data.x_ref_absolute - data.bias]; 
            ttSendMsg([1, 0], msg_data, 160); 
        end

        ttSetNextSegment(1);
        exectime = 0;
end