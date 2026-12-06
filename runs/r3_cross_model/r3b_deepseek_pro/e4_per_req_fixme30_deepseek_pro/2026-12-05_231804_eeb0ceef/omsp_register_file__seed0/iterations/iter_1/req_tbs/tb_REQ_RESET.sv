module tb_REQ_RESET;

    // DUT interface signals
    logic               cpuoff;
    logic               gie;
    logic               oscoff;
    logic [15:0]        pc_sw;
    logic               pc_sw_wr;
    logic [15:0]        reg_dest;
    logic [15:0]        reg_src;
    logic               scg1;
    logic [3:0]         status;

    logic [3:0]         alu_stat;
    logic [3:0]         alu_stat_wr;
    logic               inst_bw;
    logic [15:0]        inst_dest;
    logic [15:0]        inst_src;
    logic               mclk;
    logic [15:0]        pc;
    logic               puc;
    logic [15:0]        reg_dest_val;
    logic               reg_dest_wr;
    logic               reg_pc_call;
    logic [15:0]        reg_sp_val;
    logic               reg_sp_wr;
    logic               reg_sr_wr;
    logic               reg_sr_clr;
    logic               reg_incr;

    // DUT instantiation
    omsp_register_file dut (
        .cpuoff         (cpuoff),
        .gie            (gie),
        .oscoff         (oscoff),
        .pc_sw          (pc_sw),
        .pc_sw_wr       (pc_sw_wr),
        .reg_dest       (reg_dest),
        .reg_src        (reg_src),
        .scg1           (scg1),
        .status         (status),
        .alu_stat       (alu_stat),
        .alu_stat_wr    (alu_stat_wr),
        .inst_bw        (inst_bw),
        .inst_dest      (inst_dest),
        .inst_src       (inst_src),
        .mclk           (mclk),
        .pc             (pc),
        .puc            (puc),
        .reg_dest_val   (reg_dest_val),
        .reg_dest_wr    (reg_dest_wr),
        .reg_pc_call    (reg_pc_call),
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Task to initialize all inputs to inactive/default state
    task automatic init_inputs();
        alu_stat        = 4'b0;
        alu_stat_wr     = 4'b0;
        inst_bw         = 1'b0;
        inst_dest       = 16'h0000;
        inst_src        = 16'h0000;
        pc              = 16'h0000;
        puc             = 1'b0;
        reg_dest_val    = 16'h0000;
        reg_dest_wr     = 1'b0;
        reg_pc_call     = 1'b0;
        reg_sp_val      = 16'h0000;
        reg_sp_wr       = 1'b0;
        reg_sr_wr       = 1'b0;
        reg_sr_clr      = 1'b0;
        reg_incr        = 1'b0;
    endtask

    // Task to apply reset (puc) pulse
    task automatic apply_puc();
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
    endtask

    // Task to write a value to a specific register via inst_dest
    task automatic write_register(input [15:0] dest_onehot, input [15:0] value);
        inst_dest    = dest_onehot;
        reg_dest_val = value;
        reg_dest_wr  = 1'b1;
        @(posedge mclk);
        reg_dest_wr  = 1'b0;
        inst_dest    = 16'h0000;
    endtask

    // Task to write to status register (r2) via reg_sr_wr
    task automatic write_sr(input [15:0] value);
        inst_dest    = onehot(2);
        reg_dest_val = value;
        reg_sr_wr    = 1'b1;
        @(posedge mclk);
        reg_sr_wr    = 1'b0;
        inst_dest    = 16'h0000;
    endtask

    // Task to read a register value via inst_src
    task automatic read_register(input [15:0] src_onehot, output [15:0] value);
        inst_src = src_onehot;
        @(negedge mclk); // sample after DUT combinational logic settles
        value = reg_src;
        inst_src = 16'h0000;
    endtask

    // Task to check a register value via inst_src
    task automatic check_register(input [15:0] src_onehot, input [15:0] expected, input string reg_name);
        logic [15:0] actual;
        read_register(src_onehot, actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_RESET] %s expected 0x%04h, got 0x%04h", reg_name, expected, actual);
        end
    endtask

    // Task to check that a register is non-zero (for pre-puc verification)
    task automatic check_register_nonzero(input [15:0] src_onehot, input string reg_name);
        logic [15:0] actual;
        read_register(src_onehot, actual);
        if (actual == 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET] %s expected non-zero before puc, got 0x%04h", reg_name, actual);
        end
    endtask

    // Task to check status register outputs
    task automatic check_status_outputs(input logic exp_cpuoff, exp_gie, exp_oscoff, exp_scg1, input logic [3:0] exp_status);
        if (cpuoff !== exp_cpuoff) $fatal(1, "FAIL: [REQ_RESET] cpuoff expected %b, got %b", exp_cpuoff, cpuoff);
        if (gie    !== exp_gie)    $fatal(1, "FAIL: [REQ_RESET] gie expected %b, got %b", exp_gie, gie);
        if (oscoff !== exp_oscoff) $fatal(1, "FAIL: [REQ_RESET] oscoff expected %b, got %b", exp_oscoff, oscoff);
        if (scg1   !== exp_scg1)   $fatal(1, "FAIL: [REQ_RESET] scg1 expected %b, got %b", exp_scg1, scg1);
        if (status !== exp_status) $fatal(1, "FAIL: [REQ_RESET] status expected 4'b%04b, got 4'b%04b", exp_status, status);
    endtask

    // One-hot encoding helper
    function automatic logic [15:0] onehot(int regnum);
        return 1 << regnum;
    endfunction

    // Main test sequence
    initial begin
        // Initialize
        mclk = 1'b0;
        init_inputs();

        // Apply initial reset to start from known state
        apply_puc();

        // ============================================
        // Scenario 1: puc_asserted
        // Verify that after puc, all registers r1-r15 are zero,
        // and status register r2 is cleared (all flags and control bits zero).
        // ============================================
        $display("--- Scenario: puc_asserted ---");

        // First, write non-zero values to all writable registers to ensure
        // puc actually clears them.
        // Write to r1
        write_register(onehot(1),  16'hAAAA);
        // Write to r2 (status register) via reg_sr_wr with a known writable pattern
        // Use 0x01FF which sets all defined status flags and control bits
        write_sr(16'h01FF);
        // Write to r3
        write_register(onehot(3),  16'hBBBB);
        // Write to r4
        write_register(onehot(4),  16'hCCCC);
        // Write to r5
        write_register(onehot(5),  16'hDDDD);
        // Write to r6
        write_register(onehot(6),  16'hEEEE);
        // Write to r7
        write_register(onehot(7),  16'h1111);
        // Write to r8
        write_register(onehot(8),  16'h2222);
        // Write to r9
        write_register(onehot(9),  16'h3333);
        // Write to r10
        write_register(onehot(10), 16'h4444);
        // Write to r11
        write_register(onehot(11), 16'h5555);
        // Write to r12
        write_register(onehot(12), 16'h6666);
        // Write to r13
        write_register(onehot(13), 16'h7777);
        // Write to r14
        write_register(onehot(14), 16'h8888);
        // Write to r15
        write_register(onehot(15), 16'h9999);

        // Verify they are non-zero before puc
        check_register_nonzero(onehot(1),  "r1 before puc");
        check_register_nonzero(onehot(2),  "r2 before puc");
        check_register_nonzero(onehot(3),  "r3 before puc");
        check_register_nonzero(onehot(4),  "r4 before puc");
        check_register_nonzero(onehot(5),  "r5 before puc");
        check_register_nonzero(onehot(6),  "r6 before puc");
        check_register_nonzero(onehot(7),  "r7 before puc");
        check_register_nonzero(onehot(8),  "r8 before puc");
        check_register_nonzero(onehot(9),  "r9 before puc");
        check_register_nonzero(onehot(10), "r10 before puc");
        check_register_nonzero(onehot(11), "r11 before puc");
        check_register_nonzero(onehot(12), "r12 before puc");
        check_register_nonzero(onehot(13), "r13 before puc");
        check_register_nonzero(onehot(14), "r14 before puc");
        check_register_nonzero(onehot(15), "r15 before puc");

        // Now apply puc
        apply_puc();

        // After puc, all registers r1-r15 must be zero
        check_register(onehot(1),  16'h0000, "r1 after puc");
        check_register(onehot(2),  16'h0000, "r2 after puc");
        check_register(onehot(3),  16'h0000, "r3 after puc");
        check_register(onehot(4),  16'h0000, "r4 after puc");
        check_register(onehot(5),  16'h0000, "r5 after puc");
        check_register(onehot(6),  16'h0000, "r6 after puc");
        check_register(onehot(7),  16'h0000, "r7 after puc");
        check_register(onehot(8),  16'h0000, "r8 after puc");
        check_register(onehot(9),  16'h0000, "r9 after puc");
        check_register(onehot(10), 16'h0000, "r10 after puc");
        check_register(onehot(11), 16'h0000, "r11 after puc");
        check_register(onehot(12), 16'h0000, "r12 after puc");
        check_register(onehot(13), 16'h0000, "r13 after puc");
        check_register(onehot(14), 16'h0000, "r14 after puc");
        check_register(onehot(15), 16'h0000, "r15 after puc");

        // Check status outputs are all zero
        check_status_outputs(1'b0, 1'b0, 1'b0, 1'b0, 4'b0000);

        $display("PASS: puc_asserted");

        // ============================================
        // Scenario 2: puc_with_dest_write
        // Verify that puc overrides a simultaneous dest write.
        // ============================================
        $display("--- Scenario: puc_with_dest_write ---");

        // First, write a non-zero value to r1
        write_register(onehot(1), 16'hDEAD);

        // Now attempt to write a different value to r1 while asserting puc
        inst_dest    = onehot(1);
        reg_dest_val = 16'hBEEF;
        reg_dest_wr  = 1'b1;
        puc          = 1'b1;
        @(posedge mclk);
        puc          = 1'b0;
        reg_dest_wr  = 1'b0;
        inst_dest    = 16'h0000;

        // r1 should be zero (puc wins)
        check_register(onehot(1), 16'h0000, "r1 after puc+dest_write");

        // Also verify other registers are zero
        check_register(onehot(2), 16'h0000, "r2 after puc+dest_write");
        check_register(onehot(3), 16'h0000, "r3 after puc+dest_write");

        $display("PASS: puc_with_dest_write");

        // ============================================
        // Scenario 3: puc_with_sr_write
        // Verify that puc overrides a simultaneous sr write.
        // ============================================
        $display("--- Scenario: puc_with_sr_write ---");

        // First, write a non-zero value to r2 (status register)
        write_sr(16'h01FF);

        // Verify r2 is non-zero
        check_register_nonzero(onehot(2), "r2 before puc+sr_write");

        // Now attempt to write a different value to r2 while asserting puc
        inst_dest    = onehot(2);
        reg_dest_val = 16'h1234;
        reg_sr_wr    = 1'b1;
        puc          = 1'b1;
        @(posedge mclk);
        puc          = 1'b0;
        reg_sr_wr    = 1'b0;
        inst_dest    = 16'h0000;

        // r2 should be zero (puc wins)
        check_register(onehot(2), 16'h0000, "r2 after puc+sr_write");
        check_status_outputs(1'b0, 1'b0, 1'b0, 1'b0, 4'b0000);

        $display("PASS: puc_with_sr_write");

        // ============================================
        // All scenarios passed
        // ============================================
        $display("PASS: [REQ_RESET]");
        $finish;
    end

endmodule
