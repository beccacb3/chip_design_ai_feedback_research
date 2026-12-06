`timescale 1ns / 1ps

module tb_REQ_REGISTER_INCREMENT;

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

    // Task: initialize all inputs to inactive state
    task automatic init_inputs;
        alu_stat      = 4'b0;
        alu_stat_wr   = 4'b0;
        inst_bw       = 1'b0;
        inst_dest     = 16'h0000;
        inst_src      = 16'h0000;
        pc            = 16'h0000;
        reg_dest_val  = 16'h0000;
        reg_dest_wr   = 1'b0;
        reg_pc_call   = 1'b0;
        reg_sp_val    = 16'h0000;
        reg_sp_wr     = 1'b0;
        reg_sr_wr     = 1'b0;
        reg_sr_clr    = 1'b0;
        reg_incr      = 1'b0;
    endtask

    // Task: apply reset
    task automatic apply_reset;
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        @(posedge mclk);
    endtask

    // Task: write a value to a register via reg_dest_wr
    task automatic write_register(input logic [15:0] dest_onehot, input logic [15:0] value);
        inst_dest    = dest_onehot;
        reg_dest_val = value;
        reg_dest_wr  = 1'b1;
        @(posedge mclk);
        reg_dest_wr  = 1'b0;
        inst_dest    = 16'h0000;
        @(posedge mclk);
    endtask

    // Task: perform increment operation
    // Selects source register, sets inst_bw, pulses reg_incr
    // Also sets inst_dest to the same register so the DUT writes back
    task automatic increment_register(input logic [15:0] src_onehot, input logic bw);
        inst_src  = src_onehot;
        inst_dest = src_onehot;
        inst_bw   = bw;
        reg_incr  = 1'b1;
        @(posedge mclk);
        reg_incr  = 1'b0;
        inst_src  = 16'h0000;
        inst_dest = 16'h0000;
        @(posedge mclk);
    endtask

    // Task: read source register value (for checking)
    task automatic read_source(input logic [15:0] src_onehot, output logic [15:0] value);
        inst_src = src_onehot;
        #1;
        value = reg_src;
        inst_src = 16'h0000;
        #1;
    endtask

    // Task: check a register value via source read
    task automatic check_register(input logic [15:0] src_onehot, input logic [15:0] expected, input string reg_name);
        logic [15:0] actual;
        read_source(src_onehot, actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] %s mismatch: expected 0x%04h, got 0x%04h",
                   reg_name, expected, actual);
        end
    endtask

    // Function: compute expected value after increment
    // Returns the new expected value given current value, one-hot src, and bw
    function automatic logic [15:0] compute_increment(
        input logic [15:0] current_val,
        input logic [15:0] src_onehot,
        input logic        bw
    );
        logic [15:0] incr_val;
        logic [15:0] result;
        incr_val = bw ? 16'd2 : 16'd1;
        result = current_val + incr_val;
        // For r1 (SP), mask bit 0 to zero after increment
        if (src_onehot == DEST_R1)
            result[0] = 1'b0;
        return result;
    endfunction

    // Main test sequence
    initial begin
        // Initialize
        mclk = 1'b0;
        init_inputs();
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

        // Apply reset
        apply_reset();

        // Initialize all registers to known values via writes
        // r0 is PC, not directly writable; skip
        // r1 (SP) initial value
        write_register(DEST_R1, 16'h1234);
        exp_r1 = 16'h1234;
        // r2 (SR)
        write_register(DEST_R2, 16'h0000);
        exp_r2 = 16'h0000;
        // r3
        write_register(DEST_R3, 16'hAAAA);
        exp_r3 = 16'hAAAA;
        // r4
        write_register(DEST_R4, 16'h5555);
        exp_r4 = 16'h5555;
        // r5
        write_register(DEST_R5, 16'h1111);
        exp_r5 = 16'h1111;
        // r6
        write_register(DEST_R6, 16'h2222);
        exp_r6 = 16'h2222;
        // r7
        write_register(DEST_R7, 16'h3333);
        exp_r7 = 16'h3333;
        // r8
        write_register(DEST_R8, 16'h4444);
        exp_r8 = 16'h4444;
        // r9
        write_register(DEST_R9, 16'h5555);
        exp_r9 = 16'h5555;
        // r10
        write_register(DEST_R10, 16'h6666);
        exp_r10 = 16'h6666;
        // r11
        write_register(DEST_R11, 16'h7777);
        exp_r11 = 16'h7777;
        // r12
        write_register(DEST_R12, 16'h8888);
        exp_r12 = 16'h8888;
        // r13
        write_register(DEST_R13, 16'h9999);
        exp_r13 = 16'h9999;
        // r14
        write_register(DEST_R14, 16'hAAAA);
        exp_r14 = 16'hAAAA;
        // r15
        write_register(DEST_R15, 16'hBBBB);
        exp_r15 = 16'hBBBB;

        // ============================================
        // Test word increments for all registers
        // ============================================
        // r1 word increment
        increment_register(DEST_R1, 1'b1);
        exp_r1 = compute_increment(exp_r1, DEST_R1, 1'b1);
        check_register(DEST_R1, exp_r1, "r1_word_incr");

        // r3 word increment
        increment_register(DEST_R3, 1'b1);
        exp_r3 = compute_increment(exp_r3, DEST_R3, 1'b1);
        check_register(DEST_R3, exp_r3, "r3_word_incr");

        // r4 word increment
        increment_register(DEST_R4, 1'b1);
        exp_r4 = compute_increment(exp_r4, DEST_R4, 1'b1);
        check_register(DEST_R4, exp_r4, "r4_word_incr");

        // r5 word increment
        increment_register(DEST_R5, 1'b1);
        exp_r5 = compute_increment(exp_r5, DEST_R5, 1'b1);
        check_register(DEST_R5, exp_r5, "r5_word_incr");

        // r6 word increment
        increment_register(DEST_R6, 1'b1);
        exp_r6 = compute_increment(exp_r6, DEST_R6, 1'b1);
        check_register(DEST_R6, exp_r6, "r6_word_incr");

        // r7 word increment
        increment_register(DEST_R7, 1'b1);
        exp_r7 = compute_increment(exp_r7, DEST_R7, 1'b1);
        check_register(DEST_R7, exp_r7, "r7_word_incr");

        // r8 word increment
        increment_register(DEST_R8, 1'b1);
        exp_r8 = compute_increment(exp_r8, DEST_R8, 1'b1);
        check_register(DEST_R8, exp_r8, "r8_word_incr");

        // r9 word increment
        increment_register(DEST_R9, 1'b1);
        exp_r9 = compute_increment(exp_r9, DEST_R9, 1'b1);
        check_register(DEST_R9, exp_r9, "r9_word_incr");

        // r10 word increment
        increment_register(DEST_R10, 1'b1);
        exp_r10 = compute_increment(exp_r10, DEST_R10, 1'b1);
        check_register(DEST_R10, exp_r10, "r10_word_incr");

        // r11 word increment
        increment_register(DEST_R11, 1'b1);
        exp_r11 = compute_increment(exp_r11, DEST_R11, 1'b1);
        check_register(DEST_R11, exp_r11, "r11_word_incr");

        // r12 word increment
        increment_register(DEST_R12, 1'b1);
        exp_r12 = compute_increment(exp_r12, DEST_R12, 1'b1);
        check_register(DEST_R12, exp_r12, "r12_word_incr");

        // r13 word increment
        increment_register(DEST_R13, 1'b1);
        exp_r13 = compute_increment(exp_r13, DEST_R13, 1'b1);
        check_register(DEST_R13, exp_r13, "r13_word_incr");

        // r14 word increment
        increment_register(DEST_R14, 1'b1);
        exp_r14 = compute_increment(exp_r14, DEST_R14, 1'b1);
        check_register(DEST_R14, exp_r14, "r14_word_incr");

        // r15 word increment
        increment_register(DEST_R15, 1'b1);
        exp_r15 = compute_increment(exp_r15, DEST_R15, 1'b1);
        check_register(DEST_R15, exp_r15, "r15_word_incr");

        // ============================================
        // Test byte increments for all registers
        // ============================================
        // r1 byte increment
        increment_register(DEST_R1, 1'b0);
        exp_r1 = compute_increment(exp_r1, DEST_R1, 1'b0);
        check_register(DEST_R1, exp_r1, "r1_byte_incr");

        // r3 byte increment
        increment_register(DEST_R3, 1'b0);
        exp_r3 = compute_increment(exp_r3, DEST_R3, 1'b0);
        check_register(DEST_R3, exp_r3, "r3_byte_incr");

        // r4 byte increment
        increment_register(DEST_R4, 1'b0);
        exp_r4 = compute_increment(exp_r4, DEST_R4, 1'b0);
        check_register(DEST_R4, exp_r4, "r4_byte_incr");

        // r5 byte increment
        increment_register(DEST_R5, 1'b0);
        exp_r5 = compute_increment(exp_r5, DEST_R5, 1'b0);
        check_register(DEST_R5, exp_r5, "r5_byte_incr");

        // r6 byte increment
        increment_register(DEST_R6, 1'b0);
        exp_r6 = compute_increment(exp_r6, DEST_R6, 1'b0);
        check_register(DEST_R6, exp_r6, "r6_byte_incr");

        // r7 byte increment
        increment_register(DEST_R7, 1'b0);
        exp_r7 = compute_increment(exp_r7, DEST_R7, 1'b0);
        check_register(DEST_R7, exp_r7, "r7_byte_incr");

        // r8 byte increment
        increment_register(DEST_R8, 1'b0);
        exp_r8 = compute_increment(exp_r8, DEST_R8, 1'b0);
        check_register(DEST_R8, exp_r8, "r8_byte_incr");

        // r9 byte increment
        increment_register(DEST_R9, 1'b0);
        exp_r9 = compute_increment(exp_r9, DEST_R9, 1'b0);
        check_register(DEST_R9, exp_r9, "r9_byte_incr");

        // r10 byte increment
        increment_register(DEST_R10, 1'b0);
        exp_r10 = compute_increment(exp_r10, DEST_R10, 1'b0);
        check_register(DEST_R10, exp_r10, "r10_byte_incr");

        // r11 byte increment
        increment_register(DEST_R11, 1'b0);
        exp_r11 = compute_increment(exp_r11, DEST_R11, 1'b0);
        check_register(DEST_R11, exp_r11, "r11_byte_incr");

        // r12 byte increment
        increment_register(DEST_R12, 1'b0);
        exp_r12 = compute_increment(exp_r12, DEST_R12, 1'b0);
        check_register(DEST_R12, exp_r12, "r12_byte_incr");

        // r13 byte increment
        increment_register(DEST_R13, 1'b0);
        exp_r13 = compute_increment(exp_r13, DEST_R13, 1'b0);
        check_register(DEST_R13, exp_r13, "r13_byte_incr");

        // r14 byte increment
        increment_register(DEST_R14, 1'b0);
        exp_r14 = compute_increment(exp_r14, DEST_R14, 1'b0);
        check_register(DEST_R14, exp_r14, "r14_byte_incr");

        // r15 byte increment
        increment_register(DEST_R15, 1'b0);
        exp_r15 = compute_increment(exp_r15, DEST_R15, 1'b0);
        check_register(DEST_R15, exp_r15, "r15_byte_incr");

        // ============================================
        // Test wraparound for word increment
        // ============================================
        // Set r3 to 0xFFFE, word increment should wrap to 0x0000
        write_register(DEST_R3, 16'hFFFE);
        exp_r3 = 16'hFFFE;
        increment_register(DEST_R3, 1'b1);
        exp_r3 = compute_increment(exp_r3, DEST_R3, 1'b1);
        check_register(DEST_R3, exp_r3, "r3_word_wraparound");

        // ============================================
        // Test wraparound for byte increment
        // ============================================
        // Set r4 to 0xFFFF, byte increment should wrap to 0x0000
        write_register(DEST_R4, 16'hFFFF);
        exp_r4 = 16'hFFFF;
        increment_register(DEST_R4, 1'b0);
        exp_r4 = compute_increment(exp_r4, DEST_R4, 1'b0);
        check_register(DEST_R4, exp_r4, "r4_byte_wraparound");

        // ============================================
        // Test increment with reg_sr_clr active
        // (inst_src_in becomes 16'h0004, selecting r2)
        // ============================================
        // Set r2 (SR) to a known value via write
        write_register(DEST_R2, 16'h00AB);
        exp_r2 = 16'h00AB;
        // Now perform increment with reg_sr_clr asserted
        // inst_src should be ignored, r2 should be incremented
        // inst_dest must also target r2 for write-back
        inst_src    = DEST_R5;  // irrelevant, should be overridden
        inst_dest   = DEST_R2;  // target r2 for write-back
        inst_bw     = 1'b1;     // word increment
        reg_sr_clr  = 1'b1;
        reg_incr    = 1'b1;
        @(posedge mclk);
        reg_incr    = 1'b0;
        reg_sr_clr  = 1'b0;
        inst_src    = 16'h0000;
        inst_dest   = 16'h0000;
        @(posedge mclk);
        // Expected: r2 incremented by 2 (word)
        exp_r2 = compute_increment(exp_r2, DEST_R2, 1'b1);
        check_register(DEST_R2, exp_r2, "r2_incr_with_sr_clr");

        // ============================================
        // Verify r1 bit 0 masking after increment
        // ============================================
        // Set r1 to a value with bit 0 set, then increment
        write_register(DEST_R1, 16'h1235);  // bit 0 = 1
        exp_r1 = 16'h1235;
        // Word increment: 0x1235 + 2 = 0x1237, bit 0 should be masked to 0 -> 0x1236
        increment_register(DEST_R1, 1'b1);
        exp_r1 = compute_increment(exp_r1, DEST_R1, 1'b1);
        check_register(DEST_R1, exp_r1, "r1_bit0_mask_word");

        // Byte increment: 0x1236 + 1 = 0x1237, bit 0 masked -> 0x1236
        increment_register(DEST_R1, 1'b0);
        exp_r1 = compute_increment(exp_r1, DEST_R1, 1'b0);
        check_register(DEST_R1, exp_r1, "r1_bit0_mask_byte");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

endmodule
