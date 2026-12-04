`timescale 1ns/1ps

module tb_REQ_STATUS_REGISTER_UPDATE;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic  [3:0] status;
    
    logic  [3:0] alu_stat;
    logic  [3:0] alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic        mclk;
    logic [15:0] pc;
    logic        puc;
    logic [15:0] reg_dest_val;
    logic        reg_dest_wr;
    logic        reg_pc_call;
    logic [15:0] reg_sp_val;
    logic        reg_sp_wr;
    logic        reg_sr_wr;
    logic        reg_sr_clr;
    logic        reg_incr;
    
    // DUT instantiation
    omsp_register_file dut (
        .cpuoff(cpuoff),
        .gie(gie),
        .oscoff(oscoff),
        .pc_sw(pc_sw),
        .pc_sw_wr(pc_sw_wr),
        .reg_dest(reg_dest),
        .reg_src(reg_src),
        .scg1(scg1),
        .status(status),
        .alu_stat(alu_stat),
        .alu_stat_wr(alu_stat_wr),
        .inst_bw(inst_bw),
        .inst_dest(inst_dest),
        .inst_src(inst_src),
        .mclk(mclk),
        .pc(pc),
        .puc(puc),
        .reg_dest_val(reg_dest_val),
        .reg_dest_wr(reg_dest_wr),
        .reg_pc_call(reg_pc_call),
        .reg_sp_val(reg_sp_val),
        .reg_sp_wr(reg_sp_wr),
        .reg_sr_wr(reg_sr_wr),
        .reg_sr_clr(reg_sr_clr),
        .reg_incr(reg_incr)
    );
    
    // Clock generation
    initial mclk = 0;
    always #5 mclk = ~mclk;
    
    // Test control
    logic [15:0] expected_r2;
    logic [3:0] expected_status;
    logic [7:0] expected_upper;
    
    // Task to apply reset
    task apply_reset();
        puc = 1;
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
        expected_r2 = 16'h0000;
        expected_status = 4'b0000;
        expected_upper = 8'h00;
    endtask
    
    // Task to check status register
    task check_status(input string test_name);
        if (status !== expected_status) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s: status mismatch. Expected %04b, got %04b", 
                   test_name, expected_status, status);
        end
        // Check r2 value by selecting it as destination
        inst_dest = 16'h0004;
        #1;
        if (reg_dest !== expected_r2) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s: r2 mismatch. Expected %04h, got %04h", 
                   test_name, expected_r2, reg_dest);
        end
        // Check upper bits
        if (reg_dest[15:8] !== expected_upper) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s: upper bits mismatch. Expected %02h, got %02h", 
                   test_name, expected_upper, reg_dest[15:8]);
        end
        inst_dest = 16'h0000;
    endtask
    
    // Task to write to r2 via reg_sr_wr
    // Per spec: upper bits [7:3] updated from dest value, bits [15:8] retained
    task write_r2(input [15:0] value);
        inst_dest = 16'h0004;
        reg_dest_val = value;
        reg_dest_wr = 1;
        reg_sr_wr = 1;
        reg_sr_clr = 0;
        alu_stat_wr = 4'b0000;
        @(negedge mclk);
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
        // Only bits [7:0] are written; bits [15:8] are retained (zero after reset)
        expected_r2 = {8'h00, value[7:0]};
        expected_status = value[3:0];
        expected_upper = 8'h00;
        @(negedge mclk);
    endtask
    
    // Task to apply ALU status update
    task apply_alu_update(input [3:0] alu_val, input [3:0] alu_wr);
        alu_stat = alu_val;
        alu_stat_wr = alu_wr;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_dest_wr = 0;
        @(negedge mclk);
        // Update expected values
        if (alu_wr[0]) expected_status[0] = alu_val[0];
        if (alu_wr[1]) expected_status[1] = alu_val[1];
        if (alu_wr[2]) expected_status[2] = alu_val[2];
        if (alu_wr[3]) expected_status[3] = alu_val[3];
        expected_r2[3:0] = expected_status;
        @(negedge mclk);
    endtask
    
    // Task to clear SR
    task clear_sr();
        reg_sr_clr = 1;
        reg_sr_wr = 0;
        reg_dest_wr = 0;
        alu_stat_wr = 4'b0000;
        @(negedge mclk);
        reg_sr_clr = 0;
        expected_r2 = 16'h0000;
        expected_status = 4'b0000;
        expected_upper = 8'h00;
        @(negedge mclk);
    endtask
    
    // Test scenarios
    initial begin
        // Initialize all signals
        apply_reset();
        
        // Test 1: sr_clear_active
        begin
            // First set some values
            write_r2(16'hABCD);
            // Now clear
            clear_sr();
            check_status("sr_clear_active");
        end
        
        // Test 2: sr_write_update
        begin
            write_r2(16'h1234);
            check_status("sr_write_update");
        end
        
        // Test 3: sr_retain_flags
        begin
            // Set initial value
            write_r2(16'hF0F0);
            // No update - should retain
            alu_stat = 4'b0101;
            alu_stat_wr = 4'b0000;
            reg_sr_wr = 0;
            reg_sr_clr = 0;
            reg_dest_wr = 0;
            @(negedge mclk);
            @(negedge mclk);
            check_status("sr_retain_flags");
        end
        
        // Test 4: alu_flag_0_write_0
        begin
            write_r2(16'h0000);
            apply_alu_update(4'b0001, 4'b0000);
            check_status("alu_flag_0_write_0");
        end
        
        // Test 5: alu_flag_0_write_1
        begin
            write_r2(16'h0000);
            apply_alu_update(4'b0001, 4'b0001);
            check_status("alu_flag_0_write_1");
        end
        
        // Test 6: alu_flag_1_write_0
        begin
            write_r2(16'h0000);
            apply_alu_update(4'b0010, 4'b0000);
            check_status("alu_flag_1_write_0");
        end
        
        // Test 7: alu_flag_1_write_1
        begin
            write_r2(16'h0000);
            apply_alu_update(4'b0010, 4'b0010);
            check_status("alu_flag_1_write_1");
        end
        
        // Test 8: alu_flag_2_write_0
        begin
            write_r2(16'h0000);
            apply_alu_update(4'b0100, 4'b0000);
            check_status("alu_flag_2_write_0");
        end
        
        // Test 9: alu_flag_2_write_1
        begin
            write_r2(16'h0000);
            apply_alu_update(4'b0100, 4'b0100);
            check_status("alu_flag_2_write_1");
        end
        
        // Test 10: alu_flag_3_write_0
        begin
            write_r2(16'h0000);
            apply_alu_update(4'b1000, 4'b0000);
            check_status("alu_flag_3_write_0");
        end
        
        // Test 11: alu_flag_3_write_1
        begin
            write_r2(16'h0000);
            apply_alu_update(4'b1000, 4'b1000);
            check_status("alu_flag_3_write_1");
        end
        
        // Test 12: alu_priority_over_sr_write
        begin
            // Set initial value
            write_r2(16'h0000);
            // Simultaneously assert reg_sr_wr and alu_stat_wr
            inst_dest = 16'h0004;
            reg_dest_val = 16'hFFFF;
            reg_dest_wr = 1;
            reg_sr_wr = 1;
            reg_sr_clr = 0;
            alu_stat = 4'b0101;
            alu_stat_wr = 4'b1111;
            @(negedge mclk);
            // ALU should take priority
            expected_status = 4'b0101;
            expected_upper = 8'h00;
            expected_r2 = {8'h00, 4'b0000, expected_status};
            reg_dest_wr = 0;
            reg_sr_wr = 0;
            alu_stat_wr = 4'b0000;
            @(negedge mclk);
            check_status("alu_priority_over_sr_write");
        end
        
        // Final check
        $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
        $finish;
    end
    
endmodule
