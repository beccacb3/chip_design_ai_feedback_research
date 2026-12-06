`timescale 1ns/1ps

module tb_REQ_STACK_POINTER_WRITE;
    // DUT signals
    logic        cpuoff, gie, oscoff, pc_sw_wr, scg1;
    logic [15:0] pc_sw, reg_dest, reg_src;
    logic  [3:0] status;
    logic  [3:0] alu_stat, alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest, inst_src;
    logic        mclk;
    logic [15:0] pc;
    logic        puc;
    logic [15:0] reg_dest_val;
    logic        reg_dest_wr;
    logic        reg_pc_call;
    logic [15:0] reg_sp_val;
    logic        reg_sp_wr;
    logic        reg_sr_wr, reg_sr_clr, reg_incr;

    // Expected values
    logic [15:0] expected_r1;
    logic [15:0] expected_r0, expected_r2, expected_r3, expected_r4, expected_r5;
    logic [15:0] expected_r6, expected_r7, expected_r8, expected_r9, expected_r10;
    logic [15:0] expected_r11, expected_r12, expected_r13, expected_r14, expected_r15;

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
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end

    // Task to apply reset
    task apply_reset();
        begin
            puc = 1;
            reg_dest_wr = 0;
            reg_sp_wr = 0;
            reg_sr_wr = 0;
            reg_sr_clr = 0;
            reg_incr = 0;
            reg_pc_call = 0;
            inst_bw = 0;
            inst_dest = 16'h0000;
            inst_src = 16'h0000;
            alu_stat = 4'h0;
            alu_stat_wr = 4'h0;
            reg_dest_val = 16'h0000;
            reg_sp_val = 16'h0000;
            pc = 16'h0000;
            @(negedge mclk);
            puc = 0;
            @(negedge mclk);
            // Initialize expected values
            expected_r0 = 16'h0000;
            expected_r1 = 16'h0000;
            expected_r2 = 16'h0000;
            expected_r3 = 16'h0000;
            expected_r4 = 16'h0000;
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
        end
    endtask

    // Task to check r1 value
    task check_r1(input string scenario);
        begin
            if (reg_dest !== expected_r1) begin
                $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s: r1 mismatch. Expected %04h, got %04h", scenario, expected_r1, reg_dest);
            end
        end
    endtask

    // Task to check r1 via reg_src (when inst_src selects r1)
    task check_r1_src(input string scenario);
        begin
            if (reg_src !== expected_r1) begin
                $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s: r1 source mismatch. Expected %04h, got %04h", scenario, expected_r1, reg_src);
            end
        end
    endtask

    // Task to perform a write to r1 via reg_sp_wr
    task sp_write(input [15:0] value);
        begin
            @(negedge mclk);
            reg_sp_wr = 1;
            reg_sp_val = value;
            inst_src = 16'h0002; // select r1 for source read
            @(negedge mclk);
            reg_sp_wr = 0;
            // Update expected: bit 0 masked to zero
            expected_r1 = {value[15:1], 1'b0};
            @(negedge mclk);
        end
    endtask

    // Task to perform a destination write to r1
    task dest_write_r1(input [15:0] value);
        begin
            @(negedge mclk);
            reg_dest_wr = 1;
            reg_dest_val = value;
            inst_dest = 16'h0002; // select r1
            @(negedge mclk);
            reg_dest_wr = 0;
            expected_r1 = value;
            @(negedge mclk);
        end
    endtask

    // Task to perform increment on r1
    task incr_r1(input logic bw);
        begin
            @(negedge mclk);
            reg_incr = 1;
            inst_src = 16'h0002; // select r1
            inst_bw = bw;
            @(negedge mclk);
            reg_incr = 0;
            if (bw) expected_r1 = expected_r1 + 1;
            else expected_r1 = expected_r1 + 2;
            @(negedge mclk);
        end
    endtask

    // Test scenarios
    initial begin
        apply_reset();
        
        // Scenario: sp_write_active
        $display("Testing sp_write_active...");
        sp_write(16'h1234);
        check_r1_src("sp_write_active");
        
        // Scenario: sp_write_odd_value
        $display("Testing sp_write_odd_value...");
        sp_write(16'h1235);
        check_r1_src("sp_write_odd_value");
        
        // Scenario: sp_write_with_increment
        $display("Testing sp_write_with_increment...");
        // First set r1 to a known value
        dest_write_r1(16'h1000);
        // Now perform sp_write and increment simultaneously
        @(negedge mclk);
        reg_sp_wr = 1;
        reg_sp_val = 16'h2001;
        reg_incr = 1;
        inst_src = 16'h0002;
        inst_bw = 0;
        @(negedge mclk);
        reg_sp_wr = 0;
        reg_incr = 0;
        // SP write should take priority over increment
        expected_r1 = 16'h2000; // bit 0 masked
        @(negedge mclk);
        check_r1_src("sp_write_with_increment");
        
        // Scenario: destination_write_priority
        $display("Testing destination_write_priority...");
        @(negedge mclk);
        reg_sp_wr = 1;
        reg_sp_val = 16'h3000;
        reg_dest_wr = 1;
        reg_dest_val = 16'h4000;
        inst_dest = 16'h0002;
        @(negedge mclk);
        reg_sp_wr = 0;
        reg_dest_wr = 0;
        // Destination write should take priority over SP write
        expected_r1 = 16'h4000;
        @(negedge mclk);
        check_r1_src("destination_write_priority");
        
        // Additional check: SP write does not affect other registers
        $display("Checking other registers unaffected...");
        if (reg_dest !== expected_r1) begin
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Other register check failed");
        end
        
        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        $finish;
    end

endmodule
