`timescale 1ns/1ps

module tb_REQ_RESET;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic  [3:0] status;
    logic  [3:0] alu_stat;
    logic  [3:0] alu_stat_wr;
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

    // Task to apply reset
    task apply_reset();
        puc = 1;
        @(negedge mclk);
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
    endtask

    // Task to check reset state
    task check_reset_state(input string scenario);
        // Check status register outputs
        if (status !== 4'b0000)
            $fatal(1, "FAIL: [REQ_RESET] %s: status not cleared, got %04b", scenario, status);
        if (cpuoff !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s: cpuoff not cleared", scenario);
        if (gie !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s: gie not cleared", scenario);
        if (oscoff !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s: oscoff not cleared", scenario);
        if (scg1 !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s: scg1 not cleared", scenario);
        
        // Check register outputs via source/dest selection
        // Check all registers r1-r15 through source port
        for (int i = 1; i <= 15; i++) begin
            inst_src = 16'b1 << i;
            @(negedge mclk);
            if (reg_src !== 16'h0000)
                $fatal(1, "FAIL: [REQ_RESET] %s: r%0d not cleared, got %04h", scenario, i, reg_src);
        end
        
        // Check through dest port
        for (int i = 1; i <= 15; i++) begin
            inst_dest = 16'b1 << i;
            @(negedge mclk);
            if (reg_dest !== 16'h0000)
                $fatal(1, "FAIL: [REQ_RESET] %s: r%0d not cleared via dest, got %04h", scenario, i, reg_dest);
        end
    endtask

    // Task to write a register
    task write_register(input int reg_num, input [15:0] value);
        inst_dest = 16'b1 << reg_num;
        reg_dest_val = value;
        reg_dest_wr = 1;
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
    endtask

    // Task to write status register
    task write_status(input [15:0] value);
        reg_sr_wr = 1;
        reg_dest_val = value;
        inst_dest = 16'b0100; // r2
        @(negedge mclk);
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
    endtask

    // Test scenarios
    initial begin
        // Initialize all inputs
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        puc = 0;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;

        // Wait for initial reset
        @(negedge mclk);
        apply_reset();
        check_reset_state("puc_asserted");

        // Scenario: puc_with_dest_write
        // Write some values to registers, then reset
        write_register(1, 16'h1234);
        write_register(5, 16'hABCD);
        write_register(15, 16'hFFFF);
        write_status(16'hF0F0);
        
        // Verify writes took effect
        inst_src = 16'b0000000000000010; // r1
        @(negedge mclk);
        if (reg_src !== 16'h1234)
            $fatal(1, "FAIL: [REQ_RESET] puc_with_dest_write: r1 write failed");
        
        inst_src = 16'b0000000000100000; // r5
        @(negedge mclk);
        if (reg_src !== 16'hABCD)
            $fatal(1, "FAIL: [REQ_RESET] puc_with_dest_write: r5 write failed");
        
        // Apply reset
        apply_reset();
        check_reset_state("puc_with_dest_write");

        // Scenario: puc_with_sr_write
        // Write status register with various values
        write_status(16'hFFFF);
        @(negedge mclk);
        if (status !== 4'b1111)
            $fatal(1, "FAIL: [REQ_RESET] puc_with_sr_write: status write failed");
        
        // Also write some general registers
        write_register(3, 16'hDEAD);
        write_register(7, 16'hBEEF);
        
        // Apply reset
        apply_reset();
        check_reset_state("puc_with_sr_write");

        // Additional check: verify PC switch is not asserted after reset
        if (pc_sw_wr !== 0)
            $fatal(1, "FAIL: [REQ_RESET] pc_sw_wr not cleared after reset");
        if (pc_sw !== 16'h0000)
            $fatal(1, "FAIL: [REQ_RESET] pc_sw not cleared after reset");

        $display("PASS: [REQ_RESET]");
        $finish;
    end

    // Monitor for unexpected events
    always @(posedge puc) begin
        // Reset is active high, ensure it stays high for at least 2 clock cycles
        // This is handled in apply_reset task
    end

endmodule
