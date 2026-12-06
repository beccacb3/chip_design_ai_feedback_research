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
    logic        mclk = 0;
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
    
    // Expected values
    logic [15:0] expected_r2;
    logic [3:0]  expected_status;
    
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
    always #5 mclk = ~mclk;
    
    // Task to apply reset
    task apply_reset();
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        expected_r2 = 16'h0000;
        expected_status = 4'b0;
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
    endtask
    
    // Task to check status register
    task check_status(string test_name);
        @(negedge mclk);
        if (status !== expected_status) begin
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s: status mismatch. Expected %b, got %b", 
                   test_name, expected_status, status);
        end
    endtask
    
    // Task to write to r2 via reg_dest_wr
    task write_r2(input [15:0] value);
        @(negedge mclk);
        inst_dest = 16'h0004;  // r2
        reg_dest_val = value;
        reg_dest_wr = 1;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        alu_stat_wr = 4'b0;
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'b0;
        expected_r2 = value;
        expected_status = value[3:0];
    endtask
    
    // Task to apply ALU status update
    task apply_alu_status(input [3:0] stat, input [3:0] stat_wr);
        @(negedge mclk);
        alu_stat = stat;
        alu_stat_wr = stat_wr;
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        @(negedge mclk);
        alu_stat_wr = 4'b0;
        // Update expected
        for (int i = 0; i < 4; i++) begin
            if (stat_wr[i])
                expected_status[i] = stat[i];
        end
        expected_r2[3:0] = expected_status;
    endtask
    
    // Task to clear SR
    task clear_sr();
        @(negedge mclk);
        reg_sr_clr = 1;
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0;
        @(negedge mclk);
        reg_sr_clr = 0;
        expected_r2 = 16'h0000;
        expected_status = 4'b0;
    endtask
    
    // Task to write SR via reg_sr_wr
    task write_sr(input [15:0] value);
        @(negedge mclk);
        reg_sr_wr = 1;
        reg_dest_val = value;
        reg_dest_wr = 0;
        reg_sr_clr = 0;
        alu_stat_wr = 4'b0;
        @(negedge mclk);
        reg_sr_wr = 0;
        expected_r2 = value;
        expected_status = value[3:0];
    endtask
    
    // Initial test sequence
    initial begin
        // Initialize all signals
        puc = 0;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        expected_r2 = 16'h0000;
        expected_status = 4'b0;
        
        // Apply reset
        apply_reset();
        check_status("reset");
        
        // Test sr_clear_active
        // First set some flags
        write_r2(16'h000F);
        check_status("write_r2_setup");
        clear_sr();
        check_status("sr_clear_active");
        
        // Test sr_write_update
        write_sr(16'h00FF);
        check_status("sr_write_update");
        
        // Test sr_retain_flags
        // Set flags then apply ALU with no write enables
        write_r2(16'h000A);
        check_status("sr_retain_setup");
        apply_alu_status(4'b0101, 4'b0000);
        check_status("sr_retain_flags");
        
        // Test alu_flag_0_write_0
        write_r2(16'h0000);
        check_status("alu_flag_0_write_0_setup");
        apply_alu_status(4'b0001, 4'b0000);
        check_status("alu_flag_0_write_0");
        
        // Test alu_flag_0_write_1
        apply_alu_status(4'b0001, 4'b0001);
        check_status("alu_flag_0_write_1");
        
        // Test alu_flag_1_write_0
        write_r2(16'h0000);
        check_status("alu_flag_1_write_0_setup");
        apply_alu_status(4'b0010, 4'b0000);
        check_status("alu_flag_1_write_0");
        
        // Test alu_flag_1_write_1
        apply_alu_status(4'b0010, 4'b0010);
        check_status("alu_flag_1_write_1");
        
        // Test alu_flag_2_write_0
        write_r2(16'h0000);
        check_status("alu_flag_2_write_0_setup");
        apply_alu_status(4'b0100, 4'b0000);
        check_status("alu_flag_2_write_0");
        
        // Test alu_flag_2_write_1
        apply_alu_status(4'b0100, 4'b0100);
        check_status("alu_flag_2_write_1");
        
        // Test alu_flag_3_write_0
        write_r2(16'h0000);
        check_status("alu_flag_3_write_0_setup");
        apply_alu_status(4'b1000, 4'b0000);
        check_status("alu_flag_3_write_0");
        
        // Test alu_flag_3_write_1
        apply_alu_status(4'b1000, 4'b1000);
        check_status("alu_flag_3_write_1");
        
        // Test alu_priority_over_sr_write
        // Set up SR write and ALU write simultaneously
        @(negedge mclk);
        reg_sr_wr = 1;
        reg_dest_val = 16'h00FF;
        alu_stat = 4'b0101;
        alu_stat_wr = 4'b1111;
        reg_dest_wr = 0;
        reg_sr_clr = 0;
        @(negedge mclk);
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0;
        // ALU should take priority
        expected_r2 = {8'h00, 4'b0000, alu_stat};
        expected_status = alu_stat;
        check_status("alu_priority_over_sr_write");
        
        // Final check
        $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
        $finish;
    end
    
    // Monitor for unexpected changes
    always @(posedge mclk) begin
        // Additional safety check: verify status matches expected after each clock
        if (!puc) begin
            // Allow one cycle for updates to settle
            #1;
            if (status !== expected_status) begin
                $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] Unexpected status mismatch. Expected %b, got %b", 
                       expected_status, status);
            end
        end
    end

endmodule
