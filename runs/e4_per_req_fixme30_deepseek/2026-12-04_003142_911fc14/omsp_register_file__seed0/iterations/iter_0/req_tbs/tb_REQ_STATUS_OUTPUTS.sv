module tb_REQ_STATUS_OUTPUTS;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic  [3:0] status;
    
    // Inputs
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
    
    // Clock generation
    initial mclk = 0;
    always #5 mclk = ~mclk;
    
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
    
    // Testbench local variables
    logic [15:0] expected_r2;
    logic [15:0] expected_pc;
    logic [15:0] expected_sp;
    logic [15:0] expected_r5;
    logic [15:0] expected_r6;
    logic [15:0] expected_r7;
    logic [15:0] expected_r8;
    logic [15:0] expected_r9;
    logic [15:0] expected_r10;
    logic [15:0] expected_r11;
    logic [15:0] expected_r12;
    logic [15:0] expected_r13;
    logic [15:0] expected_r14;
    logic [15:0] expected_r15;
    
    // Helper task to apply reset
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
        // Initialize expected values
        expected_r2 = 16'h0000;
        expected_pc = 16'h0000;
        expected_sp = 16'h0000;
        expected_r5 = 16'h0000;
        expected_r6 = 16'h0000;
        expected_r7 = 16'h0000;
        expected_r8 = 16'h0000;
        expected_r9 = 16'h0000;
        expected_r10 = 16'h0000;
        expected_r11 = 16'h0000;
        expected_r12 = 16'h0000;
        expected_r13 = 16'h0000;
        expected_r14 = 16'h0000;
        expected_r15 = 16'h0000;
    endtask
    
    // Task to write to status register (r2) via reg_dest_wr
    task write_r2(input [15:0] value);
        @(negedge mclk);
        inst_dest = 16'h0004; // r2
        reg_dest_val = value;
        reg_dest_wr = 1;
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        expected_r2 = value;
        @(negedge mclk);
    endtask
    
    // Task to write to status register via reg_sr_wr
    task write_sr(input [15:0] value);
        @(negedge mclk);
        reg_sr_wr = 1;
        reg_dest_val = value;
        @(negedge mclk);
        reg_sr_wr = 0;
        expected_r2 = value;
        @(negedge mclk);
    endtask
    
    // Task to check status outputs
    task check_status_outputs(input string test_name);
        logic [3:0] expected_status;
        logic exp_gie, exp_cpuoff, exp_oscoff, exp_scg1;
        
        expected_status[3] = expected_r2[8]; // V
        expected_status[2] = expected_r2[2]; // N
        expected_status[1] = expected_r2[1]; // Z
        expected_status[0] = expected_r2[0]; // C
        exp_gie = expected_r2[3];
        exp_cpuoff = expected_r2[4];
        exp_oscoff = expected_r2[5];
        exp_scg1 = expected_r2[7];
        
        @(negedge mclk);
        if (status !== expected_status) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: status mismatch. Expected %04b, got %04b", 
                   test_name, expected_status, status);
        end
        if (gie !== exp_gie) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: gie mismatch. Expected %b, got %b", 
                   test_name, exp_gie, gie);
        end
        if (cpuoff !== exp_cpuoff) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: cpuoff mismatch. Expected %b, got %b", 
                   test_name, exp_cpuoff, cpuoff);
        end
        if (oscoff !== exp_oscoff) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: oscoff mismatch. Expected %b, got %b", 
                   test_name, exp_oscoff, oscoff);
        end
        if (scg1 !== exp_scg1) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s: scg1 mismatch. Expected %b, got %b", 
                   test_name, exp_scg1, scg1);
        end
    endtask
    
    // Test 1: status_flags_output
    task test_status_flags_output();
        // Set all status flags via ALU status write
        @(negedge mclk);
        alu_stat = 4'b1111; // V=1, N=1, Z=1, C=1
        alu_stat_wr = 4'b1111;
        reg_sr_wr = 1;
        reg_dest_val = 16'h0000; // Clear other bits
        @(negedge mclk);
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0000;
        expected_r2[3:0] = 4'b1111;
        expected_r2[8] = 1;
        @(negedge mclk);
        check_status_outputs("status_flags_output");
        
        // Clear flags
        @(negedge mclk);
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b1111;
        reg_sr_wr = 1;
        reg_dest_val = 16'h0000;
        @(negedge mclk);
        reg_sr_wr = 0;
        alu_stat_wr = 4'b0000;
        expected_r2[3:0] = 4'b0000;
        expected_r2[8] = 0;
        @(negedge mclk);
        check_status_outputs("status_flags_output_clear");
    endtask
    
    // Test 2: gie_output_set
    task test_gie_output_set();
        write_r2(16'h0008); // Set GIE bit (bit 3)
        check_status_outputs("gie_output_set");
    endtask
    
    // Test 3: cpuoff_output_set
    task test_cpuoff_output_set();
        write_r2(16'h0010); // Set CPUOFF bit (bit 4)
        check_status_outputs("cpuoff_output_set");
    endtask
    
    // Test 4: oscoff_output_set
    task test_oscoff_output_set();
        write_r2(16'h0020); // Set OSCOFF bit (bit 5)
        check_status_outputs("oscoff_output_set");
    endtask
    
    // Test 5: scg1_output_set
    task test_scg1_output_set();
        write_r2(16'h0080); // Set SCG1 bit (bit 7)
        check_status_outputs("scg1_output_set");
    endtask
    
    // Test 6: gie_output_clear
    task test_gie_output_clear();
        write_r2(16'h0008); // Set GIE
        check_status_outputs("gie_output_set_preclear");
        write_r2(16'h0000); // Clear GIE
        check_status_outputs("gie_output_clear");
    endtask
    
    // Test 7: cpuoff_output_clear
    task test_cpuoff_output_clear();
        write_r2(16'h0010); // Set CPUOFF
        check_status_outputs("cpuoff_output_set_preclear");
        write_r2(16'h0000); // Clear CPUOFF
        check_status_outputs("cpuoff_output_clear");
    endtask
    
    // Test 8: oscoff_output_clear
    task test_oscoff_output_clear();
        write_r2(16'h0020); // Set OSCOFF
        check_status_outputs("oscoff_output_set_preclear");
        write_r2(16'h0000); // Clear OSCOFF
        check_status_outputs("oscoff_output_clear");
    endtask
    
    // Test 9: scg1_output_clear
    task test_scg1_output_clear();
        write_r2(16'h0080); // Set SCG1
        check_status_outputs("scg1_output_set_preclear");
        write_r2(16'h0000); // Clear SCG1
        check_status_outputs("scg1_output_clear");
    endtask
    
    // Test 10: cpuoff_immediate_write
    task test_cpuoff_immediate_write();
        // Test that cpuoff reflects combinational next value when r2_wr is active
        @(negedge mclk);
        reg_sr_wr = 1;
        reg_dest_val = 16'h0010; // Set CPUOFF
        @(negedge mclk);
        // Check cpuoff immediately (combinational)
        if (cpuoff !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff not set immediately");
        end
        reg_sr_wr = 0;
        expected_r2 = 16'h0010;
        @(negedge mclk);
        check_status_outputs("cpuoff_immediate_write");
        
        // Test clearing
        @(negedge mclk);
        reg_sr_wr = 1;
        reg_dest_val = 16'h0000; // Clear CPUOFF
        @(negedge mclk);
        if (cpuoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff not cleared immediately");
        end
        reg_sr_wr = 0;
        expected_r2 = 16'h0000;
        @(negedge mclk);
        check_status_outputs("cpuoff_immediate_write_clear");
    endtask
    
    // Main test sequence
    initial begin
        apply_reset();
        
        // Test 1: status_flags_output
        test_status_flags_output();
        
        // Test 2: gie_output_set
        test_gie_output_set();
        
        // Test 3: cpuoff_output_set
        test_cpuoff_output_set();
        
        // Test 4: oscoff_output_set
        test_oscoff_output_set();
        
        // Test 5: scg1_output_set
        test_scg1_output_set();
        
        // Test 6: gie_output_clear
        test_gie_output_clear();
        
        // Test 7: cpuoff_output_clear
        test_cpuoff_output_clear();
        
        // Test 8: oscoff_output_clear
        test_oscoff_output_clear();
        
        // Test 9: scg1_output_clear
        test_scg1_output_clear();
        
        // Test 10: cpuoff_immediate_write
        test_cpuoff_immediate_write();
        
        $display("PASS: [REQ_STATUS_OUTPUTS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] Simulation timeout");
    end
    
endmodule
