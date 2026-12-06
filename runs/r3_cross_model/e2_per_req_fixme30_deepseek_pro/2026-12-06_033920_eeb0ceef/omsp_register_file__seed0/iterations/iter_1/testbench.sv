`timescale 1ns/1ps

// ===== Requirement Group: REQ_DEST_REGISTER_WRITE =====
module tb_REQ_DEST_REGISTER_WRITE;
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

    // Task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
        // After reset, all registers are 0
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

    // Task to initialize all control signals to inactive
    task automatic init_signals();
        alu_stat     <= 4'b0;
        alu_stat_wr  <= 4'b0;
        inst_bw      <= 1'b0;
        inst_dest    <= 16'h0000;
        inst_src     <= 16'h0000;
        pc           <= 16'h0000;
        reg_dest_val <= 16'h0000;
        reg_dest_wr  <= 1'b0;
        reg_pc_call  <= 1'b0;
        reg_sp_val   <= 16'h0000;
        reg_sp_wr    <= 1'b0;
        reg_sr_wr    <= 1'b0;
        reg_sr_clr   <= 1'b0;
        reg_incr     <= 1'b0;
    endtask

    // Task to perform a register write and check result
    task automatic check_write(
        input [15:0] dest_onehot,
        input [15:0] write_val,
        input        is_byte,
        input [15:0] expected_val,
        input string reg_name
    );
        // Setup
        inst_dest    <= dest_onehot;
        reg_dest_val <= write_val;
        inst_bw      <= is_byte;
        reg_dest_wr  <= 1'b1;
        @(posedge mclk);
        reg_dest_wr  <= 1'b0;
        @(posedge mclk);

        // Check reg_dest output
        if (reg_dest !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s write: expected 0x%04h, got 0x%04h",
                   reg_name, expected_val, reg_dest); end
        end
    endtask

    // Task to read a register via inst_dest and check against expected
    task automatic read_and_check(
        input [15:0] dest_onehot,
        input [15:0] expected_val,
        input string reg_name
    );
        inst_dest <= dest_onehot;
        #1; // small delay for combinational output
        if (reg_dest !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s readback: expected 0x%04h, got 0x%04h",
                   reg_name, expected_val, reg_dest); end
        end
    endtask

    // Main test sequence
    initial begin
        mclk = 1'b0;
        init_signals();
        apply_reset();
        init_signals();

        // =============================================
        // Test word_write_r1
        // =============================================
        $display("Test: word_write_r1");
        // R1 is stack pointer, bit 0 masked to 0
        check_write(16'h0002, 16'hABCD, 1'b0, 16'hABCC, "R1 (word)");
        exp_r1 = 16'hABCC;
        read_and_check(16'h0002, exp_r1, "R1");

        // =============================================
        // Test byte_write_r1
        // =============================================
        $display("Test: byte_write_r1");
        // Byte write: upper 8 bits zeroed, then bit 0 masked
        // write_val = 16'hXXCD, byte mode => 16'h00CD, bit0 mask => 16'h00CC
        check_write(16'h0002, 16'hFFCD, 1'b1, 16'h00CC, "R1 (byte)");
        exp_r1 = 16'h00CC;
        read_and_check(16'h0002, exp_r1, "R1");

        // =============================================
        // Test word_write_r3
        // =============================================
        $display("Test: word_write_r3");
        check_write(16'h0008, 16'h1234, 1'b0, 16'h1234, "R3 (word)");
        exp_r3 = 16'h1234;
        read_and_check(16'h0008, exp_r3, "R3");

        // =============================================
        // Test byte_write_r3
        // =============================================
        $display("Test: byte_write_r3");
        check_write(16'h0008, 16'hAB56, 1'b1, 16'h0056, "R3 (byte)");
        exp_r3 = 16'h0056;
        read_and_check(16'h0008, exp_r3, "R3");

        // =============================================
        // Test word_write_r4
        // =============================================
        $display("Test: word_write_r4");
        check_write(16'h0010, 16'hDEAD, 1'b0, 16'hDEAD, "R4 (word)");
        exp_r4 = 16'hDEAD;
        read_and_check(16'h0010, exp_r4, "R4");

        // =============================================
        // Test byte_write_r4
        // =============================================
        $display("Test: byte_write_r4");
        check_write(16'h0010, 16'hBEEF, 1'b1, 16'h00EF, "R4 (byte)");
        exp_r4 = 16'h00EF;
        read_and_check(16'h0010, exp_r4, "R4");

        // =============================================
        // Test word_write_r5
        // =============================================
        $display("Test: word_write_r5");
        check_write(16'h0020, 16'hCAFE, 1'b0, 16'hCAFE, "R5 (word)");
        exp_r5 = 16'hCAFE;
        read_and_check(16'h0020, exp_r5, "R5");

        // =============================================
        // Test byte_write_r5
        // =============================================
        $display("Test: byte_write_r5");
        check_write(16'h0020, 16'hBA98, 1'b1, 16'h0098, "R5 (byte)");
        exp_r5 = 16'h0098;
        read_and_check(16'h0020, exp_r5, "R5");

        // =============================================
        // Test word_write_r6
        // =============================================
        $display("Test: word_write_r6");
        check_write(16'h0040, 16'hF00D, 1'b0, 16'hF00D, "R6 (word)");
        exp_r6 = 16'hF00D;
        read_and_check(16'h0040, exp_r6, "R6");

        // =============================================
        // Test byte_write_r6
        // =============================================
        $display("Test: byte_write_r6");
        check_write(16'h0040, 16'hD00D, 1'b1, 16'h000D, "R6 (byte)");
        exp_r6 = 16'h000D;
        read_and_check(16'h0040, exp_r6, "R6");

        // =============================================
        // Test word_write_r7
        // =============================================
        $display("Test: word_write_r7");
        check_write(16'h0080, 16'hB0B0, 1'b0, 16'hB0B0, "R7 (word)");
        exp_r7 = 16'hB0B0;
        read_and_check(16'h0080, exp_r7, "R7");

        // =============================================
        // Test byte_write_r7
        // =============================================
        $display("Test: byte_write_r7");
        check_write(16'h0080, 16'hC0C0, 1'b1, 16'h00C0, "R7 (byte)");
        exp_r7 = 16'h00C0;
        read_and_check(16'h0080, exp_r7, "R7");

        // =============================================
        // Test word_write_r8
        // =============================================
        $display("Test: word_write_r8");
        check_write(16'h0100, 16'hA5A5, 1'b0, 16'hA5A5, "R8 (word)");
        exp_r8 = 16'hA5A5;
        read_and_check(16'h0100, exp_r8, "R8");

        // =============================================
        // Test byte_write_r8
        // =============================================
        $display("Test: byte_write_r8");
        check_write(16'h0100, 16'h5A5A, 1'b1, 16'h005A, "R8 (byte)");
        exp_r8 = 16'h005A;
        read_and_check(16'h0100, exp_r8, "R8");

        // =============================================
        // Test word_write_r9
        // =============================================
        $display("Test: word_write_r9");
        check_write(16'h0200, 16'h3C3C, 1'b0, 16'h3C3C, "R9 (word)");
        exp_r9 = 16'h3C3C;
        read_and_check(16'h0200, exp_r9, "R9");

        // =============================================
        // Test byte_write_r9
        // =============================================
        $display("Test: byte_write_r9");
        check_write(16'h0200, 16'hC3C3, 1'b1, 16'h00C3, "R9 (byte)");
        exp_r9 = 16'h00C3;
        read_and_check(16'h0200, exp_r9, "R9");

        // =============================================
        // Test word_write_r10
        // =============================================
        $display("Test: word_write_r10");
        check_write(16'h0400, 16'h7E7E, 1'b0, 16'h7E7E, "R10 (word)");
        exp_r10 = 16'h7E7E;
        read_and_check(16'h0400, exp_r10, "R10");

        // =============================================
        // Test byte_write_r10
        // =============================================
        $display("Test: byte_write_r10");
        check_write(16'h0400, 16'hE7E7, 1'b1, 16'h00E7, "R10 (byte)");
        exp_r10 = 16'h00E7;
        read_and_check(16'h0400, exp_r10, "R10");

        // =============================================
        // Test word_write_r11
        // =============================================
        $display("Test: word_write_r11");
        check_write(16'h0800, 16'h8181, 1'b0, 16'h8181, "R11 (word)");
        exp_r11 = 16'h8181;
        read_and_check(16'h0800, exp_r11, "R11");

        // =============================================
        // Test byte_write_r11
        // =============================================
        $display("Test: byte_write_r11");
        check_write(16'h0800, 16'h1818, 1'b1, 16'h0018, "R11 (byte)");
        exp_r11 = 16'h0018;
        read_and_check(16'h0800, exp_r11, "R11");

        // =============================================
        // Test word_write_r12
        // =============================================
        $display("Test: word_write_r12");
        check_write(16'h1000, 16'h4242, 1'b0, 16'h4242, "R12 (word)");
        exp_r12 = 16'h4242;
        read_and_check(16'h1000, exp_r12, "R12");

        // =============================================
        // Test byte_write_r12
        // =============================================
        $display("Test: byte_write_r12");
        check_write(16'h1000, 16'h2424, 1'b1, 16'h0024, "R12 (byte)");
        exp_r12 = 16'h0024;
        read_and_check(16'h1000, exp_r12, "R12");

        // =============================================
        // Test word_write_r13
        // =============================================
        $display("Test: word_write_r13");
        check_write(16'h2000, 16'h9999, 1'b0, 16'h9999, "R13 (word)");
        exp_r13 = 16'h9999;
        read_and_check(16'h2000, exp_r13, "R13");

        // =============================================
        // Test byte_write_r13
        // =============================================
        $display("Test: byte_write_r13");
        check_write(16'h2000, 16'h6666, 1'b1, 16'h0066, "R13 (byte)");
        exp_r13 = 16'h0066;
        read_and_check(16'h2000, exp_r13, "R13");

        // =============================================
        // Test word_write_r14
        // =============================================
        $display("Test: word_write_r14");
        check_write(16'h4000, 16'hBEEF, 1'b0, 16'hBEEF, "R14 (word)");
        exp_r14 = 16'hBEEF;
        read_and_check(16'h4000, exp_r14, "R14");

        // =============================================
        // Test byte_write_r14
        // =============================================
        $display("Test: byte_write_r14");
        check_write(16'h4000, 16'hDEAD, 1'b1, 16'h00AD, "R14 (byte)");
        exp_r14 = 16'h00AD;
        read_and_check(16'h4000, exp_r14, "R14");

        // =============================================
        // Test word_write_r15
        // =============================================
        $display("Test: word_write_r15");
        check_write(16'h8000, 16'hCAFE, 1'b0, 16'hCAFE, "R15 (word)");
        exp_r15 = 16'hCAFE;
        read_and_check(16'h8000, exp_r15, "R15");

        // =============================================
        // Test byte_write_r15
        // =============================================
        $display("Test: byte_write_r15");
        check_write(16'h8000, 16'hF00D, 1'b1, 16'h000D, "R15 (byte)");
        exp_r15 = 16'h000D;
        read_and_check(16'h8000, exp_r15, "R15");

        // =============================================
        // Test byte_write_nonzero_upper_byte
        // =============================================
        $display("Test: byte_write_nonzero_upper_byte");
        // Write to R4 with upper byte non-zero, verify it gets zeroed
        check_write(16'h0010, 16'hAA55, 1'b1, 16'h0055, "R4 (nonzero upper byte)");
        exp_r4 = 16'h0055;
        read_and_check(16'h0010, exp_r4, "R4");

        // =============================================
        // Test odd_stack_pointer_destination
        // =============================================
        $display("Test: odd_stack_pointer_destination");
        // Write odd value to R1 (SP) in word mode, bit 0 should be masked
        check_write(16'h0002, 16'h1235, 1'b0, 16'h1234, "R1 (odd SP word)");
        exp_r1 = 16'h1234;
        read_and_check(16'h0002, exp_r1, "R1");

        // Write odd value to R1 (SP) in byte mode, upper zeroed, bit 0 masked
        check_write(16'h0002, 16'hFF03, 1'b1, 16'h0002, "R1 (odd SP byte)");
        exp_r1 = 16'h0002;
        read_and_check(16'h0002, exp_r1, "R1");

        // =============================================
        // All tests passed
        // =============================================
        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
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
        .pc_sw_wr        (pc_sw_wr),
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
    initial begin
        mclk = 1'b0;
        forever #5 mclk = ~mclk;
    end

    // Task to apply reset
    task automatic apply_reset();
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        @(posedge mclk);
    endtask

    // Task to initialize all inputs to inactive/default state
    task automatic init_inputs();
        alu_stat        = 4'b0;
        alu_stat_wr     = 4'b0;
        inst_bw         = 1'b0;
        inst_dest       = 16'b0;
        inst_src        = 16'b0;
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

    // Helper to wait for a number of clock cycles
    task automatic wait_cycles(int n);
        repeat (n) @(posedge mclk);
    endtask

    // Compute expected pc_sw value based on inst_bw and reg_dest_val
    // According to spec: reg_dest_val_in is modified for byte operations
    // by zeroing the upper 8 bits.
    function automatic logic [15:0] compute_expected_pc_sw(
        input logic bw,
        input logic [15:0] dest_val
    );
        if (bw)
            compute_expected_pc_sw = {8'h00, dest_val[7:0]};
        else
            compute_expected_pc_sw = dest_val;
    endfunction

    // Check pc_sw and pc_sw_wr against expected values
    // When pc_sw_wr is expected to be 1, also verify pc_sw value.
    // When pc_sw_wr is expected to be 0, only verify pc_sw_wr is 0
    // (spec does not define pc_sw value when pc_sw_wr is deasserted).
    task automatic check_pc_sw(
        input string scenario,
        input logic [15:0] expected_pc_sw,
        input logic        expected_pc_sw_wr
    );
        // Allow a small delta for combinational propagation
        #1;
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario, expected_pc_sw_wr, pc_sw_wr); end
        end
        // Only check pc_sw value when pc_sw_wr is expected to be asserted
        if (expected_pc_sw_wr === 1'b1) begin
            if (pc_sw !== expected_pc_sw) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                       scenario, expected_pc_sw, pc_sw); end
            end
        end
    endtask

    // ============================================================
    // Test Scenarios
    // ============================================================

    initial begin
        init_inputs();
        apply_reset();

        // --------------------------------------------------------
        // Scenario: pc_write_active (word mode)
        // Description: When inst_dest selects r0 (PC) and reg_dest_wr is asserted,
        //              pc_sw should reflect reg_dest_val_in (word mode: no modification)
        //              and pc_sw_wr should be asserted.
        // --------------------------------------------------------
        begin
            string scenario = "pc_write_active_word";
            logic [15:0] expected_val;
            inst_bw = 1'b0;
            inst_dest = 16'h0001; // r0 (PC) is bit 0
            reg_dest_val = 16'hABCD;
            reg_dest_wr = 1'b1;
            reg_pc_call = 1'b0;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            // De-assert
            reg_dest_wr = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Scenario: pc_call_active (word mode)
        // Description: When reg_pc_call is asserted, pc_sw should reflect
        //              reg_dest_val_in and pc_sw_wr should be asserted,
        //              regardless of inst_dest.
        // --------------------------------------------------------
        begin
            string scenario = "pc_call_active_word";
            logic [15:0] expected_val;
            inst_bw = 1'b0;
            inst_dest = 16'h0000; // Not r0
            reg_dest_val = 16'h1234;
            reg_dest_wr = 1'b0;
            reg_pc_call = 1'b1;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_pc_call = 1'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Scenario: pc_write_byte_mode
        // Description: When inst_dest selects r0, reg_dest_wr is asserted,
        //              and inst_bw indicates byte operation (inst_bw=1),
        //              pc_sw should be {8'h00, reg_dest_val[7:0]}.
        // --------------------------------------------------------
        begin
            string scenario = "pc_write_byte_mode";
            logic [15:0] expected_val;
            inst_bw = 1'b1; // Byte mode
            inst_dest = 16'h0001; // r0
            reg_dest_val = 16'hABCD;
            reg_dest_wr = 1'b1;
            reg_pc_call = 1'b0;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_dest_wr = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Scenario: pc_write_word_mode (explicit)
        // --------------------------------------------------------
        begin
            string scenario = "pc_write_word_mode_explicit";
            logic [15:0] expected_val;
            inst_bw = 1'b0; // Word mode
            inst_dest = 16'h0001; // r0
            reg_dest_val = 16'h55AA;
            reg_dest_wr = 1'b1;
            reg_pc_call = 1'b0;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_dest_wr = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Additional corner: pc_sw_wr should be 0 when neither condition met
        // (write to non-PC register, no call)
        // --------------------------------------------------------
        begin
            string scenario = "no_pc_write_no_call";
            inst_bw = 1'b0;
            inst_dest = 16'h0002; // r1, not r0
            reg_dest_val = 16'hDEAD;
            reg_dest_wr = 1'b1; // Write to r1
            reg_pc_call = 1'b0;
            // Only check pc_sw_wr is 0; pc_sw value is not checked per spec
            #1;
            if (pc_sw_wr !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected 0, got %b",
                       scenario, pc_sw_wr); end
            end
            reg_dest_wr = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Additional corner: pc_sw_wr with reg_pc_call in byte mode
        // --------------------------------------------------------
        begin
            string scenario = "pc_call_byte_mode";
            logic [15:0] expected_val;
            inst_bw = 1'b1;
            inst_dest = 16'h0000;
            reg_dest_val = 16'hBEEF;
            reg_dest_wr = 1'b0;
            reg_pc_call = 1'b1;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_pc_call = 1'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Additional corner: pc_sw_wr when both reg_dest_wr to r0 and reg_pc_call
        // --------------------------------------------------------
        begin
            string scenario = "pc_write_and_call_simultaneous";
            logic [15:0] expected_val;
            inst_bw = 1'b0;
            inst_dest = 16'h0001; // r0
            reg_dest_val = 16'hCAFE;
            reg_dest_wr = 1'b1;
            reg_pc_call = 1'b1;
            expected_val = compute_expected_pc_sw(inst_bw, reg_dest_val);
            // Both conditions true, pc_sw_wr should still be 1
            check_pc_sw(scenario, expected_val, 1'b1);
            reg_dest_wr = 1'b0;
            reg_pc_call = 1'b0;
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // --------------------------------------------------------
        // Additional corner: pc_sw_wr deasserted when writing to r0
        // but reg_dest_wr is 0 and reg_pc_call is 0
        // --------------------------------------------------------
        begin
            string scenario = "r0_selected_no_write_no_call";
            inst_bw = 1'b0;
            inst_dest = 16'h0001; // r0 selected
            reg_dest_val = 16'hFFFF;
            reg_dest_wr = 1'b0;
            reg_pc_call = 1'b0;
            #1;
            if (pc_sw_wr !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected 0, got %b",
                       scenario, pc_sw_wr); end
            end
            inst_dest = 16'b0;
            wait_cycles(1);
        end

        // All checks passed
        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_DEST_REGISTER_WRITE u_REQ_DEST_REGISTER_WRITE();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
