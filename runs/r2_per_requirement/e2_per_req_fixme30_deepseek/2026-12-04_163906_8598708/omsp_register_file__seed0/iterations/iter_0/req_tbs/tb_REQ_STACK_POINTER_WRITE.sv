module tb_REQ_STACK_POINTER_WRITE;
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

    // Testbench control
    initial begin
        // Initialize all inputs
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        puc = 1;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;

        // Reset
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);

        // Test 1: sp_write_active - basic SP write
        @(negedge mclk);
        reg_sp_val = 16'h1234;
        reg_sp_wr = 1;
        @(negedge mclk);
        reg_sp_wr = 0;
        @(negedge mclk);
        if (reg_dest !== 16'h1234)
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] SP write active failed, expected 0x1234, got 0x%04h", reg_dest);

        // Test 2: sp_write_odd_value - odd value should have bit 0 masked
        @(negedge mclk);
        reg_sp_val = 16'h1235;
        reg_sp_wr = 1;
        @(negedge mclk);
        reg_sp_wr = 0;
        @(negedge mclk);
        if (reg_dest !== 16'h1234)
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] SP write odd value failed, expected 0x1234, got 0x%04h", reg_dest);

        // Test 3: sp_write_with_increment - SP write takes priority over increment
        @(negedge mclk);
        // Set up source register to be R1 (SP)
        inst_src = 16'h0002; // R1
        reg_incr = 1;
        reg_sp_val = 16'h2000;
        reg_sp_wr = 1;
        @(negedge mclk);
        reg_sp_wr = 0;
        reg_incr = 0;
        inst_src = 16'h0000;
        @(negedge mclk);
        if (reg_dest !== 16'h2000)
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] SP write with increment failed, expected 0x2000, got 0x%04h", reg_dest);

        // Test 4: destination_write_priority - destination write takes priority over SP write
        @(negedge mclk);
        inst_dest = 16'h0002; // R1
        reg_dest_val = 16'h3000;
        reg_dest_wr = 1;
        reg_sp_val = 16'h4000;
        reg_sp_wr = 1;
        @(negedge mclk);
        reg_dest_wr = 0;
        reg_sp_wr = 0;
        inst_dest = 16'h0000;
        @(negedge mclk);
        if (reg_dest !== 16'h3000)
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Destination write priority failed, expected 0x3000, got 0x%04h", reg_dest);

        // Test 5: Reset priority - reset takes priority over SP write
        @(negedge mclk);
        reg_sp_val = 16'h5000;
        reg_sp_wr = 1;
        puc = 1;
        @(negedge mclk);
        puc = 0;
        reg_sp_wr = 0;
        @(negedge mclk);
        if (reg_dest !== 16'h0000)
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Reset priority failed, expected 0x0000, got 0x%04h", reg_dest);

        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        $finish;
    end

endmodule
