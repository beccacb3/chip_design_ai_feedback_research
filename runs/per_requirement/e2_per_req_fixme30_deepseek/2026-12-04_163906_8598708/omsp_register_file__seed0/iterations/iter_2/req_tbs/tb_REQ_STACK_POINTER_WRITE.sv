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

    // Task to apply stimulus and wait for rising edge
    task apply_stimulus();
        @(negedge mclk);
    endtask

    // Task to check SP value via reg_dest output
    task check_sp_value(input [15:0] expected, input string test_name);
        // Set inst_dest to select R1 (SP)
        @(negedge mclk);
        inst_dest = 16'h0002;
        @(negedge mclk); // Allow combinational settling
        if (reg_dest !== expected) begin
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s failed, expected 0x%04h, got 0x%04h", 
                   test_name, expected, reg_dest);
        end
        inst_dest = 16'h0000;
    endtask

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
        apply_stimulus();
        puc = 0;
        apply_stimulus();

        // Test 1: sp_write_active - basic SP write
        apply_stimulus();
        reg_sp_val = 16'h1234;
        reg_sp_wr = 1;
        apply_stimulus(); // Rising edge captures write
        reg_sp_wr = 0;
        check_sp_value(16'h1234, "SP write active");

        // Test 2: sp_write_odd_value - odd value should have bit 0 masked
        apply_stimulus();
        reg_sp_val = 16'h1235;
        reg_sp_wr = 1;
        apply_stimulus();
        reg_sp_wr = 0;
        check_sp_value(16'h1234, "SP write odd value");

        // Test 3: sp_write_with_increment - SP write takes priority over increment
        apply_stimulus();
        inst_src = 16'h0002; // R1
        reg_incr = 1;
        reg_sp_val = 16'h2000;
        reg_sp_wr = 1;
        apply_stimulus();
        reg_sp_wr = 0;
        reg_incr = 0;
        inst_src = 16'h0000;
        check_sp_value(16'h2000, "SP write with increment");

        // Test 4: destination_write_priority - destination write takes priority over SP write
        apply_stimulus();
        inst_dest = 16'h0002; // R1
        reg_dest_val = 16'h3000;
        reg_dest_wr = 1;
        reg_sp_val = 16'h4000;
        reg_sp_wr = 1;
        apply_stimulus();
        reg_dest_wr = 0;
        reg_sp_wr = 0;
        inst_dest = 16'h0000;
        check_sp_value(16'h3000, "Destination write priority");

        // Test 5: Reset priority - reset takes priority over SP write
        apply_stimulus();
        reg_sp_val = 16'h5000;
        reg_sp_wr = 1;
        puc = 1;
        apply_stimulus();
        puc = 0;
        reg_sp_wr = 0;
        check_sp_value(16'h0000, "Reset priority");

        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        $finish;
    end

endmodule
