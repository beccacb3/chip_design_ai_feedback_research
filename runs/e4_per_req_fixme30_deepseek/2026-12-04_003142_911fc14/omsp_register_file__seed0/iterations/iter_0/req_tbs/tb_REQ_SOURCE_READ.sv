`timescale 1ns/1ps

module tb_REQ_SOURCE_READ;
    // DUT signals
    logic        cpuoff, gie, oscoff, pc_sw_wr, scg1;
    logic [15:0] pc_sw, reg_dest, reg_src;
    logic  [3:0] status;
    logic  [3:0] alu_stat, alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest, inst_src;
    logic        mclk, puc;
    logic [15:0] reg_dest_val;
    logic        reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
    logic [15:0] reg_sp_val;
    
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
    
    // Testbench variables
    logic [15:0] expected_regs [0:15];
    logic [15:0] pc_value;
    integer i;
    
    // Task to write a register
    task write_register(input [3:0] reg_num, input [15:0] value);
        begin
            @(negedge mclk);
            inst_dest = 16'b1 << reg_num;
            reg_dest_val = value;
            reg_dest_wr = 1;
            inst_bw = 0;
            @(posedge mclk);
            #1;
            reg_dest_wr = 0;
            inst_dest = 16'b0;
            expected_regs[reg_num] = value;
        end
    endtask
    
    // Task to check reg_src output
    task check_reg_src(input [3:0] reg_num, input [15:0] expected, input string test_name);
        begin
            @(negedge mclk);
            inst_src = 16'b1 << reg_num;
            inst_bw = 0;
            reg_sr_clr = 0;
            @(posedge mclk);
            #1;
            if (reg_src !== expected) begin
                $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: expected %h, got %h", test_name, expected, reg_src);
            end
        end
    endtask
    
    // Task to check reg_src with sr_clr
    task check_reg_src_sr_clr(input [15:0] expected, input string test_name);
        begin
            @(negedge mclk);
            inst_src = 16'hFFFF; // All ones to ensure selection is forced
            inst_bw = 0;
            reg_sr_clr = 1;
            @(posedge mclk);
            #1;
            if (reg_src !== expected) begin
                $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: expected %h, got %h", test_name, expected, reg_src);
            end
            reg_sr_clr = 0;
        end
    endtask
    
    // Initial reset
    initial begin
        // Initialize all signals
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        puc = 1;
        reg_dest_val = 16'b0;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'b0;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        pc_value = 16'h0000;
        
        // Initialize expected registers
        for (i = 0; i < 16; i++) expected_regs[i] = 16'b0;
        
        // Reset sequence
        @(negedge mclk);
        puc = 1;
        @(posedge mclk);
        #1;
        puc = 0;
        
        // Test 1: read_r0 - should reflect pc value
        pc_value = 16'h1234;
        @(negedge mclk);
        pc = pc_value;
        @(posedge mclk);
        #1;
        check_reg_src(4'd0, pc_value, "read_r0");
        
        // Test 2: read_r2 - status register
        // Write to status register
        @(negedge mclk);
        inst_dest = 16'b1 << 2;
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 1;
        inst_bw = 0;
        @(posedge mclk);
        #1;
        reg_dest_wr = 0;
        inst_dest = 16'b0;
        expected_regs[2] = 16'hABCD;
        check_reg_src(4'd2, expected_regs[2], "read_r2");
        
        // Test 3: read_r15
        write_register(4'd15, 16'hDEAD);
        check_reg_src(4'd15, expected_regs[15], "read_r15");
        
        // Test 4: read_with_sr_clr - should force selection of r2
        // Write a known value to r2
        write_register(4'd2, 16'hBEEF);
        check_reg_src_sr_clr(expected_regs[2], "read_with_sr_clr");
        
        // Test 5-17: read_r1, read_r3 through read_r14
        // Write unique values to each register
        for (i = 0; i < 16; i++) begin
            if (i != 0 && i != 2) begin // Skip r0 and r2 (already tested)
                write_register(i[3:0], 16'h1000 + i);
            end
        end
        
        // Check each register
        check_reg_src(4'd1, expected_regs[1], "read_r1");
        check_reg_src(4'd3, expected_regs[3], "read_r3");
        check_reg_src(4'd4, expected_regs[4], "read_r4");
        check_reg_src(4'd5, expected_regs[5], "read_r5");
        check_reg_src(4'd6, expected_regs[6], "read_r6");
        check_reg_src(4'd7, expected_regs[7], "read_r7");
        check_reg_src(4'd8, expected_regs[8], "read_r8");
        check_reg_src(4'd9, expected_regs[9], "read_r9");
        check_reg_src(4'd10, expected_regs[10], "read_r10");
        check_reg_src(4'd11, expected_regs[11], "read_r11");
        check_reg_src(4'd12, expected_regs[12], "read_r12");
        check_reg_src(4'd13, expected_regs[13], "read_r13");
        check_reg_src(4'd14, expected_regs[14], "read_r14");
        
        // Final check: r0 still reflects pc
        pc_value = 16'h5678;
        @(negedge mclk);
        pc = pc_value;
        @(posedge mclk);
        #1;
        check_reg_src(4'd0, pc_value, "read_r0_final");
        
        $display("PASS: [REQ_SOURCE_READ]");
        $finish;
    end
    
endmodule
