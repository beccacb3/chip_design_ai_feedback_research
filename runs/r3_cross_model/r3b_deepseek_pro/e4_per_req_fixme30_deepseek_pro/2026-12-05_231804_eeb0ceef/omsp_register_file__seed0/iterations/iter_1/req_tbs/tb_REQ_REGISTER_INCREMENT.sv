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

    // Task: write a value to a general-purpose register via reg_dest_wr
    // Note: R2 (status register) has special write semantics and is handled separately.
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

    // Task: write a value to R2 (status register) using reg_sr_wr
    // R2 is the status register; writes via reg_dest_wr may be constrained.
    // We use reg_sr_wr to set R2 to a known value for increment testing.
    task automatic write_r2_via_sr_wr(input logic [15:0] value);
        @(negedge mclk);
        reg_dest_val = value;
        reg_sr_wr = 1;
        inst_bw = 0; // word operation
        @(negedge mclk);
        reg_sr_wr = 0;
        exp_r2 = value;
    endtask

    // Task: read a register via inst_dest and return its value
    task automatic read_register(input logic [15:0] dest_onehot, output logic [15:0] val);
        @(negedge mclk);
        inst_dest = dest_onehot;
        @(negedge mclk);
        #1; // Allow combinational settling
        val = reg_dest;
        inst_dest = 16'h0000;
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
        logic [15:0] actual_val;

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
        read_register(src_onehot, actual_val);
        if (actual_val !== expected_val) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] %s increment mismatch. Expected: %h, Got: %h",
                   reg_name, expected_val, actual_val);
        end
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

        // Test all general-purpose registers R1, R3 through R15
        // R1 is the stack pointer (special masking behavior)
        test_register_increment(DEST_R1,  "R1");
        // R2 is the status register — tested separately with architecturally valid values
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

        // Test R2 (status register) increment using reg_sr_wr to set initial value
        // R2 has constrained write semantics; use reg_sr_wr for architecturally valid writes.
        begin
            logic [15:0] r2_init_word;
            logic [15:0] r2_init_byte;
            logic [15:0] exp_word;
            logic [15:0] exp_byte;

            // Use values that fit within the defined status register bit fields
            // Bits [7:0] contain status flags and control bits; upper bits may be reserved.
            r2_init_word = 16'h0034;
            r2_init_byte = 16'h0012;

            // Write initial value via reg_sr_wr
            write_r2_via_sr_wr(r2_init_word);
            exp_word = r2_init_word + 16'h0002;
            check_increment(DEST_R2, 1'b0, 1'b0, "R2_word", exp_word);

            write_r2_via_sr_wr(r2_init_byte);
            exp_byte = r2_init_byte + 16'h0001;
            check_increment(DEST_R2, 1'b1, 1'b0, "R2_byte", exp_byte);
        end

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
            logic [15:0] actual_val;

            // Set R2 to a known value via reg_sr_wr
            write_r2_via_sr_wr(16'h005A);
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
            read_register(DEST_R2, actual_val);
            if (actual_val !== exp_r2_val) begin
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] increment_with_sr_clr: R2 mismatch. Expected: %h, Got: %h",
                       exp_r2_val, actual_val);
            end

            // Read R5 to verify it didn't change
            read_register(DEST_R5, actual_val);
            if (actual_val !== exp_r5) begin
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] increment_with_sr_clr: R5 should not change. Expected: %h, Got: %h",
                       exp_r5, actual_val);
            end
        end

        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

endmodule
