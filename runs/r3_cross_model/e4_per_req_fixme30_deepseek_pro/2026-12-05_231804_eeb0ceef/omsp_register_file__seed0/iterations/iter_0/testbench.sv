`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s expected 0x%04h, got 0x%04h", reg_name, expected, actual); end
        end
    endtask

    // Task to check status register outputs
    task automatic check_status_outputs(input logic exp_cpuoff, exp_gie, exp_oscoff, exp_scg1, input logic [3:0] exp_status);
        if (cpuoff !== exp_cpuoff) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] cpuoff expected %b, got %b", exp_cpuoff, cpuoff); end
        if (gie    !== exp_gie)    begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gie expected %b, got %b", exp_gie, gie); end
        if (oscoff !== exp_oscoff) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] oscoff expected %b, got %b", exp_oscoff, oscoff); end
        if (scg1   !== exp_scg1)   begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] scg1 expected %b, got %b", exp_scg1, scg1); end
        if (status !== exp_status) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] status expected 4'b%04b, got 4'b%04b", exp_status, status); end
    endtask

    // One-hot encoding helpers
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
        // Write to r2 (status register) via reg_sr_wr
        inst_dest    = onehot(2);
        reg_dest_val = 16'hFFFF;
        reg_sr_wr    = 1'b1;
        @(posedge mclk);
        reg_sr_wr    = 1'b0;
        inst_dest    = 16'h0000;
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
        check_register(onehot(1),  16'hAAAA, "r1 before puc");
        check_register(onehot(2),  16'hFFFF, "r2 before puc");
        check_register(onehot(3),  16'hBBBB, "r3 before puc");
        check_register(onehot(4),  16'hCCCC, "r4 before puc");
        check_register(onehot(5),  16'hDDDD, "r5 before puc");
        check_register(onehot(6),  16'hEEEE, "r6 before puc");
        check_register(onehot(7),  16'h1111, "r7 before puc");
        check_register(onehot(8),  16'h2222, "r8 before puc");
        check_register(onehot(9),  16'h3333, "r9 before puc");
        check_register(onehot(10), 16'h4444, "r10 before puc");
        check_register(onehot(11), 16'h5555, "r11 before puc");
        check_register(onehot(12), 16'h6666, "r12 before puc");
        check_register(onehot(13), 16'h7777, "r13 before puc");
        check_register(onehot(14), 16'h8888, "r14 before puc");
        check_register(onehot(15), 16'h9999, "r15 before puc");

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
        inst_dest    = onehot(2);
        reg_dest_val = 16'hFFFF;
        reg_sr_wr    = 1'b1;
        @(posedge mclk);
        reg_sr_wr    = 1'b0;
        inst_dest    = 16'h0000;

        // Verify r2 is non-zero
        check_register(onehot(2), 16'hFFFF, "r2 before puc+sr_write");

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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_REGISTER_INCREMENT =====
module tb_REQ_REGISTER_INCREMENT;
    reg __req_done = 1'b0;

    // DUT signals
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

    // Expected register values (tracked independently)
    logic [15:0] exp_r1, exp_r2, exp_r3, exp_r4, exp_r5, exp_r6, exp_r7;
    logic [15:0] exp_r8, exp_r9, exp_r10, exp_r11, exp_r12, exp_r13, exp_r14, exp_r15;

    // Helper: one-hot encoding for registers
    localparam logic [15:0] DEST_R1  = 16'h0002;
    localparam logic [15:0] DEST_R2  = 16'h0004;
    localparam logic [15:0] DEST_R3  = 16'h0008;
    localparam logic [15:0] DEST_R4  = 16'h0010;
    localparam logic [15:0] DEST_R5  = 16'h0020;
    localparam logic [15:0] DEST_R6  = 16'h0040;
    localparam logic [15:0] DEST_R7  = 16'h0080;
    localparam logic [15:0] DEST_R8  = 16'h0100;
    localparam logic [15:0] DEST_R9  = 16'h0200;
    localparam logic [15:0] DEST_R10 = 16'h0400;
    localparam logic [15:0] DEST_R11 = 16'h0800;
    localparam logic [15:0] DEST_R12 = 16'h1000;
    localparam logic [15:0] DEST_R13 = 16'h2000;
    localparam logic [15:0] DEST_R14 = 16'h4000;
    localparam logic [15:0] DEST_R15 = 16'h8000;

    // Task: initialize DUT to known state
    task automatic init_dut();
        mclk = 0;
        puc = 1;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        pc = 16'h0000;

        // Apply reset
        repeat(2) @(posedge mclk);
        puc = 0;
        repeat(2) @(posedge mclk);

        // Initialize expected values
        exp_r1  = 16'h0000;
        exp_r2  = 16'h0000;
        exp_r3  = 16'h0000;
        exp_r4  = 16'h0000;
        exp_r5  = 16'h0000;
        exp_r6  = 16'h0000;
        exp_r7  = 16'h0000;
        exp_r8  = 16'h0000;
        exp_r9  = 16'h0000;
        exp_r10 = 16'h0000;
        exp_r11 = 16'h0000;
        exp_r12 = 16'h0000;
        exp_r13 = 16'h0000;
        exp_r14 = 16'h0000;
        exp_r15 = 16'h0000;
    endtask

    // Task: write a value to a register via reg_dest_wr
    task automatic write_register(input logic [15:0] dest_onehot, input logic [15:0] value);
        @(negedge mclk);
        inst_dest = dest_onehot;
        reg_dest_val = value;
        reg_dest_wr = 1;
        inst_bw = 0; // word operation
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        // Update expected value
        case (dest_onehot)
            DEST_R1:  exp_r1  = value;
            DEST_R2:  exp_r2  = value;
            DEST_R3:  exp_r3  = value;
            DEST_R4:  exp_r4  = value;
            DEST_R5:  exp_r5  = value;
            DEST_R6:  exp_r6  = value;
            DEST_R7:  exp_r7  = value;
            DEST_R8:  exp_r8  = value;
            DEST_R9:  exp_r9  = value;
            DEST_R10: exp_r10 = value;
            DEST_R11: exp_r11 = value;
            DEST_R12: exp_r12 = value;
            DEST_R13: exp_r13 = value;
            DEST_R14: exp_r14 = value;
            DEST_R15: exp_r15 = value;
        endcase
    endtask

    // Task: perform increment operation and check result
    task automatic check_increment(
        input logic [15:0] src_onehot,
        input logic        bw,           // 0=word, 1=byte
        input logic        sr_clr,       // reg_sr_clr active
        input string       reg_name,
        input logic [15:0] expected_val
    );
        logic [15:0] incr_amount;
        logic [15:0] prev_val;
        logic [15:0] exp_val;

        incr_amount = bw ? 16'h0001 : 16'h0002;

        // Determine previous value based on register
        case (src_onehot)
            DEST_R1:  prev_val = exp_r1;
            DEST_R2:  prev_val = exp_r2;
            DEST_R3:  prev_val = exp_r3;
            DEST_R4:  prev_val = exp_r4;
            DEST_R5:  prev_val = exp_r5;
            DEST_R6:  prev_val = exp_r6;
            DEST_R7:  prev_val = exp_r7;
            DEST_R8:  prev_val = exp_r8;
            DEST_R9:  prev_val = exp_r9;
            DEST_R10: prev_val = exp_r10;
            DEST_R11: prev_val = exp_r11;
            DEST_R12: prev_val = exp_r12;
            DEST_R13: prev_val = exp_r13;
            DEST_R14: prev_val = exp_r14;
            DEST_R15: prev_val = exp_r15;
            default:  prev_val = 16'hxxxx;
        endcase

        // Calculate expected value
        if (src_onehot == DEST_R1) begin
            // R1: mask bit 0 to zero after increment
            exp_val = (prev_val + incr_amount) & 16'hFFFE;
        end else begin
            exp_val = prev_val + incr_amount;
        end

        // Apply stimulus
        @(negedge mclk);
        inst_src = src_onehot;
        inst_bw = bw;
        reg_incr = 1;
        reg_sr_clr = sr_clr;
        if (sr_clr) begin
            // inst_src_in becomes 16'h0004 (R2) when reg_sr_clr is active
            // So we need to check R2 increment instead
            // But the spec says: "inst_src_in ... set to 16'h0004 when reg_sr_clr"
            // This means the increment targets R2, not the original inst_src
            // We'll handle this in the increment_with_sr_clr test separately
        end
        @(negedge mclk);
        reg_incr = 0;
        reg_sr_clr = 0;
        inst_src = 16'h0000;

        // Update expected value
        case (src_onehot)
            DEST_R1:  exp_r1  = exp_val;
            DEST_R2:  exp_r2  = exp_val;
            DEST_R3:  exp_r3  = exp_val;
            DEST_R4:  exp_r4  = exp_val;
            DEST_R5:  exp_r5  = exp_val;
            DEST_R6:  exp_r6  = exp_val;
            DEST_R7:  exp_r7  = exp_val;
            DEST_R8:  exp_r8  = exp_val;
            DEST_R9:  exp_r9  = exp_val;
            DEST_R10: exp_r10 = exp_val;
            DEST_R11: exp_r11 = exp_val;
            DEST_R12: exp_r12 = exp_val;
            DEST_R13: exp_r13 = exp_val;
            DEST_R14: exp_r14 = exp_val;
            DEST_R15: exp_r15 = exp_val;
        endcase

        // Read back and check
        @(negedge mclk);
        inst_dest = src_onehot;
        @(negedge mclk);
        #1; // Allow combinational settling
        if (reg_dest !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] %s increment mismatch. Expected: %h, Got: %h",
                   reg_name, expected_val, reg_dest); end
        end
        inst_dest = 16'h0000;
    endtask

    // Task: test increment for a specific register (both word and byte)
    task automatic test_register_increment(
        input logic [15:0] dest_onehot,
        input string       reg_name
    );
        logic [15:0] init_val_word;
        logic [15:0] init_val_byte;
        logic [15:0] exp_word;
        logic [15:0] exp_byte;

        // Choose initial values that won't cause wraparound in normal tests
        init_val_word = 16'h1234;
        init_val_byte = 16'h0056;

        // Write initial value
        write_register(dest_onehot, init_val_word);

        // Calculate expected word increment
        if (dest_onehot == DEST_R1)
            exp_word = (init_val_word + 16'h0002) & 16'hFFFE;
        else
            exp_word = init_val_word + 16'h0002;

        // Test word increment
        check_increment(dest_onehot, 1'b0, 1'b0, {reg_name, "_word"}, exp_word);

        // Write byte initial value
        write_register(dest_onehot, init_val_byte);

        // Calculate expected byte increment
        if (dest_onehot == DEST_R1)
            exp_byte = (init_val_byte + 16'h0001) & 16'hFFFE;
        else
            exp_byte = init_val_byte + 16'h0001;

        // Test byte increment
        check_increment(dest_onehot, 1'b1, 1'b0, {reg_name, "_byte"}, exp_byte);
    endtask

    // Main test sequence
    initial begin
        init_dut();

        // Test all registers R1 through R15
        test_register_increment(DEST_R1,  "R1");
        test_register_increment(DEST_R2,  "R2");
        test_register_increment(DEST_R3,  "R3");
        test_register_increment(DEST_R4,  "R4");
        test_register_increment(DEST_R5,  "R5");
        test_register_increment(DEST_R6,  "R6");
        test_register_increment(DEST_R7,  "R7");
        test_register_increment(DEST_R8,  "R8");
        test_register_increment(DEST_R9,  "R9");
        test_register_increment(DEST_R10, "R10");
        test_register_increment(DEST_R11, "R11");
        test_register_increment(DEST_R12, "R12");
        test_register_increment(DEST_R13, "R13");
        test_register_increment(DEST_R14, "R14");
        test_register_increment(DEST_R15, "R15");

        // Test wraparound for word increment
        begin
            logic [15:0] exp_wrap;
            write_register(DEST_R3, 16'hFFFF);
            exp_wrap = 16'hFFFF + 16'h0002; // Should wrap to 0x0001
            check_increment(DEST_R3, 1'b0, 1'b0, "R3_word_wraparound", exp_wrap);
        end

        // Test wraparound for byte increment
        begin
            logic [15:0] exp_wrap;
            write_register(DEST_R4, 16'hFFFF);
            exp_wrap = 16'hFFFF + 16'h0001; // Should wrap to 0x0000
            check_increment(DEST_R4, 1'b1, 1'b0, "R4_byte_wraparound", exp_wrap);
        end

        // Test increment with reg_sr_clr active
        // When reg_sr_clr is active, inst_src_in becomes 16'h0004 (R2)
        // So the increment should target R2 regardless of inst_src
        begin
            logic [15:0] prev_r2;
            logic [15:0] exp_r2_val;

            // Set R2 to a known value
            write_register(DEST_R2, 16'h0A5A);
            prev_r2 = exp_r2;

            // Apply increment with reg_sr_clr active, inst_src pointing to R5
            @(negedge mclk);
            inst_src = DEST_R5;  // This should be overridden by sr_clr
            inst_bw = 1'b0;      // word increment
            reg_incr = 1;
            reg_sr_clr = 1;
            @(negedge mclk);
            reg_incr = 0;
            reg_sr_clr = 0;
            inst_src = 16'h0000;

            // R2 should have been incremented by 2 (word)
            exp_r2_val = prev_r2 + 16'h0002;
            exp_r2 = exp_r2_val;

            // R5 should remain unchanged
            // Read R2 to verify
            @(negedge mclk);
            inst_dest = DEST_R2;
            @(negedge mclk);
            #1;
            if (reg_dest !== exp_r2_val) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] increment_with_sr_clr: R2 mismatch. Expected: %h, Got: %h",
                       exp_r2_val, reg_dest); end
            end
            inst_dest = 16'h0000;

            // Read R5 to verify it didn't change
            @(negedge mclk);
            inst_dest = DEST_R5;
            @(negedge mclk);
            #1;
            if (reg_dest !== exp_r5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] increment_with_sr_clr: R5 should not change. Expected: %h, Got: %h",
                       exp_r5, reg_dest); end
            end
            inst_dest = 16'h0000;
        end

        $display("PASS: [REQ_REGISTER_INCREMENT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STATUS_REGISTER_UPDATE =====
module tb_REQ_STATUS_REGISTER_UPDATE;
    reg __req_done = 1'b0;

    // DUT signals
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

    // Expected state tracking
    logic [15:0]        expected_r2;
    logic [3:0]         expected_status;

    // Clock generation
    always #5 mclk = ~mclk;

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

    // Task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat        = 4'b0000;
        alu_stat_wr     = 4'b0000;
        inst_bw         = 1'b0;
        inst_dest       = 16'h0000;
        inst_src        = 16'h0000;
        pc              = 16'h0000;
        reg_dest_val    = 16'h0000;
        reg_dest_wr     = 1'b0;
        reg_pc_call     = 1'b0;
        reg_sp_val      = 16'h0000;
        reg_sp_wr       = 1'b0;
        reg_sr_wr       = 1'b0;
        reg_sr_clr      = 1'b0;
        reg_incr        = 1'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        expected_r2     = 16'h0000;
        expected_status = 4'b0000;
    endtask

    // Task to wait for a clock edge and check status register
    task automatic check_status_after_cycle();
        @(posedge mclk);
        #1; // small delay to allow outputs to settle
        if (status !== expected_status) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] Status mismatch. Expected: %b, Got: %b",
                   expected_status, status); end
        end
    endtask

    // Task to set up a write to r2 via reg_dest_wr
    task automatic setup_r2_write(input [15:0] value);
        inst_dest       = 16'h0004; // one-hot for r2 (bit 2)
        reg_dest_val    = value;
        reg_dest_wr     = 1'b1;
        reg_sr_wr       = 1'b1;
    endtask

    // Task to clear r2 write setup
    task automatic clear_r2_write();
        inst_dest       = 16'h0000;
        reg_dest_val    = 16'h0000;
        reg_dest_wr     = 1'b0;
        reg_sr_wr       = 1'b0;
    endtask

    // Task to update expected r2 based on current operation
    task automatic update_expected_r2();
        if (reg_sr_clr) begin
            expected_r2 = 16'h0000;
        end else if (reg_sr_wr && (inst_dest[2] == 1'b1)) begin
            // r2 write: lower 4 bits from alu_stat if alu_stat_wr set, else from reg_dest_val
            // upper bits [7:3] from reg_dest_val
            logic [3:0] new_flags;
            new_flags[0] = alu_stat_wr[0] ? alu_stat[0] : reg_dest_val[0];
            new_flags[1] = alu_stat_wr[1] ? alu_stat[1] : reg_dest_val[1];
            new_flags[2] = alu_stat_wr[2] ? alu_stat[2] : reg_dest_val[2];
            new_flags[3] = alu_stat_wr[3] ? alu_stat[3] : reg_dest_val[3];
            expected_r2[3:0] = new_flags;
            expected_r2[7:3] = reg_dest_val[7:3];
            // bits [15:8] remain unchanged (spec says upper bits [7:3] updated, rest retained)
            // Actually spec: "The upper bits [7:3] are updated from the destination value when r2_wr is asserted, otherwise retained."
            // Bits [15:8] are not mentioned, assume retained.
        end else begin
            // Only alu_stat_wr updates (no r2 write, no clear)
            for (int i = 0; i < 4; i++) begin
                if (alu_stat_wr[i]) begin
                    expected_r2[i] = alu_stat[i];
                end
            end
        end
        expected_status = expected_r2[3:0];
    endtask

    // Main test sequence
    initial begin
        mclk = 1'b0;
        init_inputs();
        apply_reset();

        // Verify reset state
        if (status !== 4'b0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] After reset, status should be 0, got %b", status); end
        end

        // ============================================
        // Scenario: sr_clear_active
        // ============================================
        $display("Test: sr_clear_active");
        // First set some flags via alu_stat_wr
        alu_stat    = 4'b1111;
        alu_stat_wr = 4'b1111;
        update_expected_r2();
        check_status_after_cycle();

        // Now assert reg_sr_clr
        alu_stat_wr = 4'b0000;
        reg_sr_clr  = 1'b1;
        update_expected_r2();
        check_status_after_cycle();
        reg_sr_clr  = 1'b0;

        // ============================================
        // Scenario: sr_write_update
        // ============================================
        $display("Test: sr_write_update");
        // Write to r2 via reg_dest_wr with no alu_stat_wr
        setup_r2_write(16'hA5A5);
        alu_stat_wr = 4'b0000;
        update_expected_r2();
        check_status_after_cycle();
        clear_r2_write();

        // ============================================
        // Scenario: sr_retain_flags
        // ============================================
        $display("Test: sr_retain_flags");
        // Set flags to known value
        alu_stat    = 4'b1010;
        alu_stat_wr = 4'b1111;
        update_expected_r2();
        check_status_after_cycle();

        // Now do nothing (no writes, no clears)
        alu_stat_wr = 4'b0000;
        update_expected_r2();
        check_status_after_cycle();

        // ============================================
        // Scenarios: alu_flag_X_write_0 and alu_flag_X_write_1
        // ============================================
        for (int i = 0; i < 4; i++) begin
            // Test writing 0 to flag i
            $display("Test: alu_flag_%0d_write_0", i);
            // First set all flags to 1
            alu_stat    = 4'b1111;
            alu_stat_wr = 4'b1111;
            update_expected_r2();
            check_status_after_cycle();

            // Now write 0 to flag i only
            alu_stat    = 4'b0000; // all zeros, but only bit i matters
            alu_stat_wr = (1 << i);
            update_expected_r2();
            check_status_after_cycle();

            // Test writing 1 to flag i
            $display("Test: alu_flag_%0d_write_1", i);
            // First set all flags to 0
            alu_stat    = 4'b0000;
            alu_stat_wr = 4'b1111;
            update_expected_r2();
            check_status_after_cycle();

            // Now write 1 to flag i only
            alu_stat    = 4'b1111; // all ones, but only bit i matters
            alu_stat_wr = (1 << i);
            update_expected_r2();
            check_status_after_cycle();
        end

        // ============================================
        // Scenario: alu_priority_over_sr_write
        // ============================================
        $display("Test: alu_priority_over_sr_write");
        // Set up a write to r2 with reg_dest_val having certain flags
        // But also set alu_stat_wr to override some flags
        // Expected: alu_stat takes priority for bits where alu_stat_wr is set
        setup_r2_write(16'h000F); // reg_dest_val flags = 1111
        alu_stat    = 4'b0000;    // alu_stat flags = 0000
        alu_stat_wr = 4'b1111;    // override all flags
        update_expected_r2();
        check_status_after_cycle();
        clear_r2_write();

        // Another test: partial override
        setup_r2_write(16'h000F); // reg_dest_val flags = 1111
        alu_stat    = 4'b0000;    // alu_stat flags = 0000
        alu_stat_wr = 4'b0011;    // override only bits 0 and 1
        update_expected_r2();
        check_status_after_cycle();
        clear_r2_write();

        // ============================================
        // Additional corner: upper bits [7:3] update via r2 write
        // ============================================
        $display("Test: upper_bits_update_via_r2_write");
        // Write a value with specific upper bits
        setup_r2_write(16'h00E0); // bits [7:3] = 11100
        alu_stat_wr = 4'b0000;
        update_expected_r2();
        check_status_after_cycle();
        clear_r2_write();

        // Verify upper bits retained when no r2 write
        alu_stat_wr = 4'b0000;
        update_expected_r2();
        check_status_after_cycle();

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STATUS_OUTPUTS =====
module tb_REQ_STATUS_OUTPUTS;
    reg __req_done = 1'b0;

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
        .inst_src      (inst_src),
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

    // Expected state tracking
    logic [15:0] expected_r2;
    logic [3:0]  expected_status;
    logic        expected_gie;
    logic        expected_cpuoff;
    logic        expected_oscoff;
    logic        expected_scg1;

    // Helper to update expected state after a write to r2
    task automatic update_expected_r2(input [15:0] new_val);
        expected_r2 = new_val;
        expected_status = expected_r2[8:5];  // V,N,Z,C are bits 8,2,1,0? Wait, spec says bits 8,2,1,0 for V,N,Z,C.
        // Let's re-read: "status output (bits 8, 2, 1, 0 for V, N, Z, C)"
        // So status[3] = r2[8] (V), status[2] = r2[2] (N), status[1] = r2[1] (Z), status[0] = r2[0] (C)
        expected_status[3] = expected_r2[8];
        expected_status[2] = expected_r2[2];
        expected_status[1] = expected_r2[1];
        expected_status[0] = expected_r2[0];
        expected_gie     = expected_r2[3];
        expected_cpuoff  = expected_r2[4];
        expected_oscoff  = expected_r2[5];
        expected_scg1    = expected_r2[7];
    endtask

    // Check all status-related outputs against expected state
    task automatic check_status_outputs();
        if (status !== expected_status) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status mismatch: got %b, expected %b", status, expected_status); end
        end
        if (gie !== expected_gie) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie mismatch: got %b, expected %b", gie, expected_gie); end
        end
        if (cpuoff !== expected_cpuoff) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff mismatch: got %b, expected %b", cpuoff, expected_cpuoff); end
        end
        if (oscoff !== expected_oscoff) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff mismatch: got %b, expected %b", oscoff, expected_oscoff); end
        end
        if (scg1 !== expected_scg1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 mismatch: got %b, expected %b", scg1, expected_scg1); end
        end
    endtask

    // Apply reset and initialize expected state
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        // After reset, r2 should be 0
        update_expected_r2(16'h0000);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Write to r2 via reg_dest_wr with inst_dest selecting r2 (bit 2 set)
    task automatic write_r2(input [15:0] value);
        // Set up write to r2
        inst_dest <= 16'h0004;  // one-hot for r2 (bit 2)
        reg_dest_val <= value;
        reg_dest_wr <= 1'b1;
        inst_bw <= 1'b0;  // word operation
        // Disable other writes
        reg_sr_wr <= 1'b0;
        reg_sr_clr <= 1'b0;
        reg_sp_wr <= 1'b0;
        reg_incr <= 1'b0;
        reg_pc_call <= 1'b0;
        alu_stat_wr <= 4'b0000;
        @(posedge mclk);
        reg_dest_wr <= 1'b0;
        update_expected_r2(value);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Write to r2 via reg_sr_wr (status register write)
    task automatic write_r2_sr_wr(input [15:0] value);
        inst_dest <= 16'h0004;  // r2 selected
        reg_dest_val <= value;
        reg_dest_wr <= 1'b0;
        reg_sr_wr <= 1'b1;
        reg_sr_clr <= 1'b0;
        inst_bw <= 1'b0;
        reg_sp_wr <= 1'b0;
        reg_incr <= 1'b0;
        reg_pc_call <= 1'b0;
        alu_stat_wr <= 4'b0000;
        @(posedge mclk);
        reg_sr_wr <= 1'b0;
        update_expected_r2(value);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Clear r2 via reg_sr_clr
    task automatic clear_r2();
        inst_dest <= 16'h0004;
        reg_dest_wr <= 1'b0;
        reg_sr_wr <= 1'b0;
        reg_sr_clr <= 1'b1;
        inst_bw <= 1'b0;
        reg_sp_wr <= 1'b0;
        reg_incr <= 1'b0;
        reg_pc_call <= 1'b0;
        alu_stat_wr <= 4'b0000;
        @(posedge mclk);
        reg_sr_clr <= 1'b0;
        update_expected_r2(16'h0000);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Update r2 via ALU status write (alu_stat_wr)
    task automatic update_r2_alu(input [3:0] new_alu_stat, input [3:0] wr_mask);
        inst_dest <= 16'h0004;
        reg_dest_wr <= 1'b0;
        reg_sr_wr <= 1'b0;
        reg_sr_clr <= 1'b0;
        alu_stat <= new_alu_stat;
        alu_stat_wr <= wr_mask;
        inst_bw <= 1'b0;
        reg_sp_wr <= 1'b0;
        reg_incr <= 1'b0;
        reg_pc_call <= 1'b0;
        @(posedge mclk);
        alu_stat_wr <= 4'b0000;
        // Update expected r2 based on mask
        if (wr_mask[0]) expected_r2[0] = new_alu_stat[0]; // C
        if (wr_mask[1]) expected_r2[1] = new_alu_stat[1]; // Z
        if (wr_mask[2]) expected_r2[2] = new_alu_stat[2]; // N
        if (wr_mask[3]) expected_r2[8] = new_alu_stat[3]; // V (bit 8)
        update_expected_r2(expected_r2);
        @(posedge mclk);
        check_status_outputs();
    endtask

    // Test procedure
    initial begin
        // Initialize all inputs
        mclk = 1'b0;
        puc = 1'b0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_sp_wr = 1'b0;
        reg_sp_val = 16'h0000;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
        inst_bw = 1'b0;
        pc = 16'h0000;

        // Apply reset
        apply_reset();

        // Test 1: status_flags_output
        // Write various patterns to r2 and verify status output
        $display("Test: status_flags_output");
        write_r2(16'h0107); // V=1 (bit8), N=1 (bit2), Z=1 (bit1), C=1 (bit0)
        write_r2(16'h0000); // all flags clear
        write_r2(16'h0104); // V=1, N=1, Z=0, C=0
        write_r2(16'h0002); // V=0, N=0, Z=1, C=0
        write_r2(16'h0001); // V=0, N=0, Z=0, C=1

        // Test 2: gie_output_set
        $display("Test: gie_output_set");
        write_r2(16'h0008); // GIE bit (bit 3) set
        write_r2(16'h0000); // clear

        // Test 3: cpuoff_output_set
        $display("Test: cpuoff_output_set");
        write_r2(16'h0010); // CPUOFF bit (bit 4) set
        write_r2(16'h0000); // clear

        // Test 4: oscoff_output_set
        $display("Test: oscoff_output_set");
        write_r2(16'h0020); // OSCOFF bit (bit 5) set
        write_r2(16'h0000); // clear

        // Test 5: scg1_output_set
        $display("Test: scg1_output_set");
        write_r2(16'h0080); // SCG1 bit (bit 7) set
        write_r2(16'h0000); // clear

        // Test 6: gie_output_clear
        $display("Test: gie_output_clear");
        write_r2(16'h0008); // set GIE
        write_r2(16'h0000); // clear GIE

        // Test 7: cpuoff_output_clear
        $display("Test: cpuoff_output_clear");
        write_r2(16'h0010); // set CPUOFF
        write_r2(16'h0000); // clear CPUOFF

        // Test 8: oscoff_output_clear
        $display("Test: oscoff_output_clear");
        write_r2(16'h0020); // set OSCOFF
        write_r2(16'h0000); // clear OSCOFF

        // Test 9: scg1_output_clear
        $display("Test: scg1_output_clear");
        write_r2(16'h0080); // set SCG1
        write_r2(16'h0000); // clear SCG1

        // Test 10: cpuoff_immediate_write
        // According to spec: "cpuoff output (bit 4 or combinational next value when r2_wr is active)"
        // This means cpuoff should reflect the value being written immediately (combinationally) when r2 is being written.
        $display("Test: cpuoff_immediate_write");
        // Set up write to r2 with CPUOFF=1
        inst_dest = 16'h0004;
        reg_dest_val = 16'h0010;
        reg_dest_wr = 1'b1;
        inst_bw = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_sp_wr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        alu_stat_wr = 4'b0000;
        // Before clock edge, cpuoff should already be 1 (combinational)
        #1; // small delay for combinational logic
        if (cpuoff !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff should be 1 combinationally during write, got %b", cpuoff); end
        end
        @(posedge mclk);
        reg_dest_wr <= 1'b0;
        update_expected_r2(16'h0010);
        @(posedge mclk);
        check_status_outputs();

        // Also test with CPUOFF=0 immediate
        inst_dest = 16'h0004;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 1'b1;
        #1;
        if (cpuoff !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff should be 0 combinationally during write, got %b", cpuoff); end
        end
        @(posedge mclk);
        reg_dest_wr <= 1'b0;
        update_expected_r2(16'h0000);
        @(posedge mclk);
        check_status_outputs();

        // Additional: test ALU status write updates
        $display("Test: ALU status write updates");
        write_r2(16'h0000); // start with all zeros
        update_r2_alu(4'b1111, 4'b1111); // set all flags
        update_r2_alu(4'b0000, 4'b1111); // clear all flags
        update_r2_alu(4'b1010, 4'b0101); // partial update

        // Test reg_sr_wr path
        $display("Test: reg_sr_wr path");
        write_r2_sr_wr(16'h01FF); // set all bits
        write_r2_sr_wr(16'h0000); // clear

        // Test reg_sr_clr path
        $display("Test: reg_sr_clr path");
        write_r2(16'h01FF); // set all bits
        clear_r2(); // should clear to 0

        $display("PASS: [REQ_STATUS_OUTPUTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SOURCE_READ =====
module tb_REQ_SOURCE_READ;
    reg __req_done = 1'b0;
    // DUT signals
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
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    initial begin
        mclk = 1'b0;
        forever #5 mclk = ~mclk;
    end

    // Expected register model
    logic [15:0] exp_regs [0:15];

    // Task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat        = 4'b0;
        alu_stat_wr     = 4'b0;
        inst_bw         = 1'b0;
        inst_dest       = 16'b0;
        inst_src        = 16'b0;
        pc              = 16'b0;
        puc             = 1'b0;
        reg_dest_val    = 16'b0;
        reg_dest_wr     = 1'b0;
        reg_pc_call     = 1'b0;
        reg_sp_val      = 16'b0;
        reg_sp_wr       = 1'b0;
        reg_sr_wr       = 1'b0;
        reg_sr_clr      = 1'b0;
        reg_incr        = 1'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        // After reset, all registers should be 0
        for (int i = 0; i < 16; i++) begin
            exp_regs[i] = 16'b0;
        end
    endtask

    // Task to write a value to a specific register via DUT interface
    // This uses reg_dest_wr and inst_dest to write to general registers
    task automatic write_register(int reg_idx, logic [15:0] value);
        inst_dest = (1 << reg_idx);
        reg_dest_val = value;
        reg_dest_wr = 1'b1;
        inst_bw = 1'b0; // word operation
        @(posedge mclk);
        reg_dest_wr = 1'b0;
        inst_dest = 16'b0;
        // Update expected model
        exp_regs[reg_idx] = value;
        // r0 always reflects pc, so if we wrote r0, it will be overwritten by pc
        // We'll handle r0 separately in read checks
    endtask

    // Task to write to status register (r2) via reg_sr_wr
    task automatic write_status_register(logic [15:0] value);
        reg_dest_val = value;
        reg_sr_wr = 1'b1;
        inst_bw = 1'b0;
        @(posedge mclk);
        reg_sr_wr = 1'b0;
        exp_regs[2] = value;
    endtask

    // Task to write to stack pointer (r1) via reg_sp_wr
    task automatic write_sp_register(logic [15:0] value);
        reg_sp_val = value;
        reg_sp_wr = 1'b1;
        @(posedge mclk);
        reg_sp_wr = 1'b0;
        exp_regs[1] = value;
    endtask

    // Task to set PC value
    task automatic set_pc(logic [15:0] value);
        pc = value;
        // r0 always reflects pc
        exp_regs[0] = value;
    endtask

    // Task to check reg_src output against expected value
    task automatic check_reg_src(logic [15:0] expected, string scenario);
        @(negedge mclk); // sample after settling
        if (reg_src !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: reg_src = 0x%04h, expected = 0x%04h",
                   scenario, reg_src, expected); end
        end
    endtask

    // Task to select source register and check output
    task automatic read_and_check(int reg_idx, string scenario);
        inst_src = (1 << reg_idx);
        reg_sr_clr = 1'b0;
        // Allow combinational propagation
        #1;
        check_reg_src(exp_regs[reg_idx], scenario);
        inst_src = 16'b0;
    endtask

    // Main test sequence
    initial begin
        init_inputs();
        apply_reset();

        // Initialize all registers with known values
        // r0 is special - always reflects pc
        set_pc(16'hA000);
        write_sp_register(16'h1111);        // r1
        write_status_register(16'h2222);     // r2
        write_register(3, 16'h3333);         // r3
        write_register(4, 16'h4444);         // r4
        write_register(5, 16'h5555);         // r5
        write_register(6, 16'h6666);         // r6
        write_register(7, 16'h7777);         // r7
        write_register(8, 16'h8888);         // r8
        write_register(9, 16'h9999);         // r9
        write_register(10, 16'hAAAA);        // r10
        write_register(11, 16'hBBBB);        // r11
        write_register(12, 16'hCCCC);        // r12
        write_register(13, 16'hDDDD);        // r13
        write_register(14, 16'hEEEE);        // r14
        write_register(15, 16'hFFFF);        // r15

        // Test read_r0: r0 should reflect current pc value
        read_and_check(0, "read_r0");

        // Test read_r1
        read_and_check(1, "read_r1");

        // Test read_r2
        read_and_check(2, "read_r2");

        // Test read_r3
        read_and_check(3, "read_r3");

        // Test read_r4
        read_and_check(4, "read_r4");

        // Test read_r5
        read_and_check(5, "read_r5");

        // Test read_r6
        read_and_check(6, "read_r6");

        // Test read_r7
        read_and_check(7, "read_r7");

        // Test read_r8
        read_and_check(8, "read_r8");

        // Test read_r9
        read_and_check(9, "read_r9");

        // Test read_r10
        read_and_check(10, "read_r10");

        // Test read_r11
        read_and_check(11, "read_r11");

        // Test read_r12
        read_and_check(12, "read_r12");

        // Test read_r13
        read_and_check(13, "read_r13");

        // Test read_r14
        read_and_check(14, "read_r14");

        // Test read_r15
        read_and_check(15, "read_r15");

        // Test read_with_sr_clr: when reg_sr_clr is asserted,
        // inst_src_in forces selection of r2 (bit 2) regardless of inst_src
        begin
            // Set inst_src to something other than r2
            inst_src = (1 << 5); // select r5
            reg_sr_clr = 1'b1;
            #1;
            // Should output r2 value regardless of inst_src
            check_reg_src(exp_regs[2], "read_with_sr_clr (inst_src=r5, sr_clr=1)");
            reg_sr_clr = 1'b0;
            inst_src = 16'b0;

            // Try with inst_src = 0
            inst_src = 16'b0;
            reg_sr_clr = 1'b1;
            #1;
            check_reg_src(exp_regs[2], "read_with_sr_clr (inst_src=0, sr_clr=1)");
            reg_sr_clr = 1'b0;

            // Try with inst_src selecting r15
            inst_src = (1 << 15);
            reg_sr_clr = 1'b1;
            #1;
            check_reg_src(exp_regs[2], "read_with_sr_clr (inst_src=r15, sr_clr=1)");
            reg_sr_clr = 1'b0;
            inst_src = 16'b0;
        end

        // Additional corner case: change pc and verify r0 tracks it
        set_pc(16'hDEAD);
        read_and_check(0, "read_r0_after_pc_change");

        // Additional corner case: write new value to r2 and verify sr_clr still works
        write_status_register(16'hBEEF);
        inst_src = (1 << 7); // select r7
        reg_sr_clr = 1'b1;
        #1;
        check_reg_src(exp_regs[2], "read_with_sr_clr_after_r2_update");
        reg_sr_clr = 1'b0;
        inst_src = 16'b0;

        // Verify that after sr_clr deassertion, normal selection resumes
        inst_src = (1 << 7);
        #1;
        check_reg_src(exp_regs[7], "read_r7_after_sr_clr_deassert");
        inst_src = 16'b0;

        $display("PASS: [REQ_SOURCE_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_DESTINATION_READ =====
module tb_REQ_DESTINATION_READ;
    reg __req_done = 1'b0;
    // DUT signals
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
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Expected register values (tracked independently)
    logic [15:0] exp_r0;
    logic [15:0] exp_r1;
    logic [15:0] exp_r2;
    logic [15:0] exp_r3;
    logic [15:0] exp_r4;
    logic [15:0] exp_r5;
    logic [15:0] exp_r6;
    logic [15:0] exp_r7;
    logic [15:0] exp_r8;
    logic [15:0] exp_r9;
    logic [15:0] exp_r10;
    logic [15:0] exp_r11;
    logic [15:0] exp_r12;
    logic [15:0] exp_r13;
    logic [15:0] exp_r14;
    logic [15:0] exp_r15;

    // Task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        // After reset, all registers are 0, but r0 reflects pc
        exp_r0  = 16'h0000;
        exp_r1  = 16'h0000;
        exp_r2  = 16'h0000;
        exp_r3  = 16'h0000;
        exp_r4  = 16'h0000;
        exp_r5  = 16'h0000;
        exp_r6  = 16'h0000;
        exp_r7  = 16'h0000;
        exp_r8  = 16'h0000;
        exp_r9  = 16'h0000;
        exp_r10 = 16'h0000;
        exp_r11 = 16'h0000;
        exp_r12 = 16'h0000;
        exp_r13 = 16'h0000;
        exp_r14 = 16'h0000;
        exp_r15 = 16'h0000;
        @(posedge mclk);
    endtask

    // Task to write a register via reg_dest_wr
    task automatic write_register(input [15:0] dest_onehot, input [15:0] value);
        inst_dest    <= dest_onehot;
        reg_dest_val <= value;
        reg_dest_wr  <= 1'b1;
        inst_bw      <= 1'b0; // word operation
        @(posedge mclk);
        reg_dest_wr  <= 1'b0;
        // Update expected value
        case (dest_onehot)
            16'h0001: exp_r0  = value; // r0 will be overwritten by pc on next cycle, but we track the write
            16'h0002: exp_r1  = value;
            16'h0004: exp_r2  = value;
            16'h0008: exp_r3  = value;
            16'h0010: exp_r4  = value;
            16'h0020: exp_r5  = value;
            16'h0040: exp_r6  = value;
            16'h0080: exp_r7  = value;
            16'h0100: exp_r8  = value;
            16'h0200: exp_r9  = value;
            16'h0400: exp_r10 = value;
            16'h0800: exp_r11 = value;
            16'h1000: exp_r12 = value;
            16'h2000: exp_r13 = value;
            16'h4000: exp_r14 = value;
            16'h8000: exp_r15 = value;
        endcase
        @(posedge mclk);
    endtask

    // Task to check reg_dest output
    task automatic check_dest(input [15:0] dest_onehot, input [15:0] expected_value, input string reg_name);
        inst_dest <= dest_onehot;
        // Allow combinational propagation
        #1;
        if (reg_dest !== expected_value) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest for %s mismatch. Expected 0x%04h, got 0x%04h",
                   reg_name, expected_value, reg_dest); end
        end
    endtask

    // Task to set pc value
    task automatic set_pc(input [15:0] pc_value);
        pc <= pc_value;
        // r0 always reflects pc
        exp_r0 = pc_value;
        @(posedge mclk);
    endtask

    // Initialize all inputs
    initial begin
        mclk         = 1'b0;
        puc          = 1'b0;
        pc           = 16'h0000;
        inst_dest    = 16'h0000;
        inst_src     = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr  = 1'b0;
        reg_sp_val   = 16'h0000;
        reg_sp_wr    = 1'b0;
        reg_sr_wr    = 1'b0;
        reg_sr_clr   = 1'b0;
        reg_incr     = 1'b0;
        alu_stat     = 4'b0000;
        alu_stat_wr  = 4'b0000;
        inst_bw      = 1'b0;
        reg_pc_call  = 1'b0;

        // Apply reset
        apply_reset();

        // Test read_dest_r0: r0 should reflect current pc
        set_pc(16'hABCD);
        check_dest(16'h0001, 16'hABCD, "r0");

        set_pc(16'h1234);
        check_dest(16'h0001, 16'h1234, "r0");

        // Test read_dest_r1
        write_register(16'h0002, 16'hDEAD);
        check_dest(16'h0002, 16'hDEAD, "r1");

        // Test read_dest_r2
        write_register(16'h0004, 16'hBEEF);
        check_dest(16'h0004, 16'hBEEF, "r2");

        // Test read_dest_r3
        write_register(16'h0008, 16'hCAFE);
        check_dest(16'h0008, 16'hCAFE, "r3");

        // Test read_dest_r4
        write_register(16'h0010, 16'hF00D);
        check_dest(16'h0010, 16'hF00D, "r4");

        // Test read_dest_r5
        write_register(16'h0020, 16'hBA11);
        check_dest(16'h0020, 16'hBA11, "r5");

        // Test read_dest_r6
        write_register(16'h0040, 16'hC0DE);
        check_dest(16'h0040, 16'hC0DE, "r6");

        // Test read_dest_r7
        write_register(16'h0080, 16'hD00D);
        check_dest(16'h0080, 16'hD00D, "r7");

        // Test read_dest_r8
        write_register(16'h0100, 16'hE100);
        check_dest(16'h0100, 16'hE100, "r8");

        // Test read_dest_r9
        write_register(16'h0200, 16'hF200);
        check_dest(16'h0200, 16'hF200, "r9");

        // Test read_dest_r10
        write_register(16'h0400, 16'hA300);
        check_dest(16'h0400, 16'hA300, "r10");

        // Test read_dest_r11
        write_register(16'h0800, 16'hB400);
        check_dest(16'h0800, 16'hB400, "r11");

        // Test read_dest_r12
        write_register(16'h1000, 16'hC500);
        check_dest(16'h1000, 16'hC500, "r12");

        // Test read_dest_r13
        write_register(16'h2000, 16'hD600);
        check_dest(16'h2000, 16'hD600, "r13");

        // Test read_dest_r14
        write_register(16'h4000, 16'hE700);
        check_dest(16'h4000, 16'hE700, "r14");

        // Test read_dest_r15
        write_register(16'h8000, 16'hF800);
        check_dest(16'h8000, 16'hF800, "r15");

        // Additional corner case: verify r0 still reflects pc after other writes
        set_pc(16'h55AA);
        check_dest(16'h0001, 16'h55AA, "r0 after pc change");

        // Verify that previously written registers retain their values
        check_dest(16'h0002, 16'hDEAD, "r1 retention");
        check_dest(16'h0004, 16'hBEEF, "r2 retention");
        check_dest(16'h0008, 16'hCAFE, "r3 retention");
        check_dest(16'h0010, 16'hF00D, "r4 retention");
        check_dest(16'h0020, 16'hBA11, "r5 retention");
        check_dest(16'h0040, 16'hC0DE, "r6 retention");
        check_dest(16'h0080, 16'hD00D, "r7 retention");
        check_dest(16'h0100, 16'hE100, "r8 retention");
        check_dest(16'h0200, 16'hF200, "r9 retention");
        check_dest(16'h0400, 16'hA300, "r10 retention");
        check_dest(16'h0800, 16'hB400, "r11 retention");
        check_dest(16'h1000, 16'hC500, "r12 retention");
        check_dest(16'h2000, 16'hD600, "r13 retention");
        check_dest(16'h4000, 16'hE700, "r14 retention");
        check_dest(16'h8000, 16'hF800, "r15 retention");

        // Corner case: no destination selected (inst_dest = 0)
        inst_dest <= 16'h0000;
        #1;
        // When no destination is selected, output could be anything, but we just ensure no fatal error
        // The spec says reg_dest is a mux of all registers selected by one-hot inst_dest.
        // With no bits set, behavior is undefined; we just verify it doesn't hang.

        // Corner case: multiple bits set in inst_dest (invalid one-hot)
        inst_dest <= 16'h0003; // r0 and r1
        #1;
        // Behavior is undefined for invalid one-hot; just ensure simulation continues.

        $display("PASS: [REQ_DESTINATION_READ]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;
    // DUT signals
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

    // Expected value tracking
    logic [15:0] expected_pc_sw;
    logic        expected_pc_sw_wr;

    // Helper task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
    endtask

    // Helper task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat      <= 4'b0;
        alu_stat_wr   <= 4'b0;
        inst_bw       <= 1'b0;
        inst_dest     <= 16'b0;
        inst_src      <= 16'b0;
        reg_dest_val  <= 16'b0;
        reg_dest_wr   <= 1'b0;
        reg_pc_call   <= 1'b0;
        reg_sp_val    <= 16'b0;
        reg_sp_wr     <= 1'b0;
        reg_sr_wr     <= 1'b0;
        reg_sr_clr    <= 1'b0;
        reg_incr      <= 1'b0;
        pc            <= 16'b0;
    endtask

    // Helper task to apply a clock cycle with given inputs
    task automatic apply_cycle(
        input logic [15:0] dest_val,
        input logic [15:0] dest_sel,
        input logic        dest_wr,
        input logic        pc_call,
        input logic        bw,
        input logic [15:0] current_pc
    );
        reg_dest_val  <= dest_val;
        inst_dest     <= dest_sel;
        reg_dest_wr   <= dest_wr;
        reg_pc_call   <= pc_call;
        inst_bw       <= bw;
        pc            <= current_pc;
        @(posedge mclk);
    endtask

    // Check pc_sw and pc_sw_wr against expected values
    task automatic check_pc_switch(
        input string scenario
    );
        @(negedge mclk); // Sample after posedge where outputs settle
        if (pc_sw !== expected_pc_sw) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                   scenario, expected_pc_sw, pc_sw); end
        end
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario, expected_pc_sw_wr, pc_sw_wr); end
        end
    endtask

    // Test scenario: pc_write_active
    task automatic test_pc_write_active();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // Word mode write to PC (r0)
        scenario_name = "pc_write_active (word mode)";
        test_val = 16'hABCD;
        test_pc  = 16'h1234;
        expected_pc_sw    = test_val; // reg_dest_val_in = test_val (word mode)
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);

        // Another word mode write to PC with different value
        scenario_name = "pc_write_active (word mode, second value)";
        test_val = 16'h55AA;
        test_pc  = 16'hF00D;
        expected_pc_sw    = test_val;
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: pc_call_active
    task automatic test_pc_call_active();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // CALL instruction: reg_pc_call asserted, dest_wr may be 0
        scenario_name = "pc_call_active (word mode)";
        test_val = 16'hDEAD;
        test_pc  = 16'hBEEF;
        expected_pc_sw    = test_val; // reg_dest_val_in = test_val (word mode)
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0000, 1'b0, 1'b1, 1'b0, test_pc);
        check_pc_switch(scenario_name);

        // CALL with both reg_pc_call and reg_dest_wr asserted
        scenario_name = "pc_call_active (both call and dest_wr)";
        test_val = 16'hCAFE;
        test_pc  = 16'hBABE;
        expected_pc_sw    = test_val;
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b1, 1'b0, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: pc_write_byte_mode
    task automatic test_pc_write_byte_mode();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // Byte mode write to PC: upper 8 bits should be zeroed
        scenario_name = "pc_write_byte_mode";
        test_val = 16'hABCD;
        test_pc  = 16'h1234;
        expected_pc_sw    = {8'b0, test_val[7:0]}; // reg_dest_val_in = {8'b0, reg_dest_val[7:0]}
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b1, test_pc);
        check_pc_switch(scenario_name);

        // Byte mode with different value
        scenario_name = "pc_write_byte_mode (second value)";
        test_val = 16'hFF00;
        test_pc  = 16'hAAAA;
        expected_pc_sw    = {8'b0, test_val[7:0]};
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b1, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: pc_write_word_mode
    task automatic test_pc_write_word_mode();
        logic [15:0] test_val;
        logic [15:0] test_pc;
        string       scenario_name;

        // Word mode write to PC: full 16 bits passed through
        scenario_name = "pc_write_word_mode";
        test_val = 16'hABCD;
        test_pc  = 16'h1234;
        expected_pc_sw    = test_val; // reg_dest_val_in = test_val (word mode)
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);

        // Word mode with all bits set
        scenario_name = "pc_write_word_mode (all ones)";
        test_val = 16'hFFFF;
        test_pc  = 16'h0000;
        expected_pc_sw    = test_val;
        expected_pc_sw_wr = 1'b1;
        apply_cycle(test_val, 16'h0001, 1'b1, 1'b0, 1'b0, test_pc);
        check_pc_switch(scenario_name);
    endtask

    // Test scenario: no pc_sw_wr when not writing to PC and no call
    task automatic test_no_pc_switch();
        string scenario_name;

        // Write to non-PC register (r1)
        scenario_name = "no_pc_switch (write to r1)";
        expected_pc_sw    = 16'b0; // pc_sw should be 0 when no PC write
        expected_pc_sw_wr = 1'b0;
        apply_cycle(16'hABCD, 16'h0002, 1'b1, 1'b0, 1'b0, 16'h1234);
        check_pc_switch(scenario_name);

        // No write at all
        scenario_name = "no_pc_switch (no write)";
        expected_pc_sw    = 16'b0;
        expected_pc_sw_wr = 1'b0;
        apply_cycle(16'h0000, 16'h0000, 1'b0, 1'b0, 1'b0, 16'h1234);
        check_pc_switch(scenario_name);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mclk = 1'b0;
        init_inputs();
        expected_pc_sw    = 16'b0;
        expected_pc_sw_wr = 1'b0;

        // Apply reset
        apply_reset();

        // Run all test scenarios
        test_pc_write_active();
        test_pc_call_active();
        test_pc_write_byte_mode();
        test_pc_write_word_mode();
        test_no_pc_switch();

        // All tests passed
        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_REGISTER_INCREMENT u_REQ_REGISTER_INCREMENT();
    tb_REQ_STATUS_REGISTER_UPDATE u_REQ_STATUS_REGISTER_UPDATE();
    tb_REQ_STATUS_OUTPUTS u_REQ_STATUS_OUTPUTS();
    tb_REQ_SOURCE_READ u_REQ_SOURCE_READ();
    tb_REQ_DESTINATION_READ u_REQ_DESTINATION_READ();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_REGISTER_INCREMENT.__req_done && u_REQ_STATUS_REGISTER_UPDATE.__req_done && u_REQ_STATUS_OUTPUTS.__req_done && u_REQ_SOURCE_READ.__req_done && u_REQ_DESTINATION_READ.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
