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

    // Expected register model (R1-R15 only; R0 is not a physical register)
    logic [15:0] expected_regs [1:15];

    // Function to convert one-hot to index
    function automatic int onehot_to_idx(input logic [15:0] onehot);
        int idx;
        idx = -1;
        casez (onehot)
            16'h0001: idx = 0;
            16'h0002: idx = 1;
            16'h0004: idx = 2;
            16'h0008: idx = 3;
            16'h0010: idx = 4;
            16'h0020: idx = 5;
            16'h0040: idx = 6;
            16'h0080: idx = 7;
            16'h0100: idx = 8;
            16'h0200: idx = 9;
            16'h0400: idx = 10;
            16'h0800: idx = 11;
            16'h1000: idx = 12;
            16'h2000: idx = 13;
            16'h4000: idx = 14;
            16'h8000: idx = 15;
            default:  idx = -1;
        endcase
        return idx;
    endfunction

    // Task to apply reset
    task automatic apply_reset;
        puc <= 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc <= 1'b0;
        // After reset, all writable registers (R1-R15) should be 0
        for (int i = 1; i <= 15; i++) begin
            expected_regs[i] = 16'h0000;
        end
    endtask

    // Task to initialize DUT to a known state after reset
    task automatic init_dut;
        // Set PC to a known value
        pc <= 16'hA5A5;
        // Disable all write enables
        reg_dest_wr  <= 1'b0;
        reg_sp_wr    <= 1'b0;
        reg_sr_wr    <= 1'b0;
        reg_sr_clr   <= 1'b0;
        reg_incr     <= 1'b0;
        reg_pc_call  <= 1'b0;
        inst_bw      <= 1'b0;
        inst_dest    <= 16'h0000;
        inst_src     <= 16'h0000;
        reg_dest_val <= 16'h0000;
        reg_sp_val   <= 16'h0000;
        alu_stat     <= 4'h0;
        alu_stat_wr  <= 4'h0;
        @(posedge mclk);
        @(negedge mclk);
    endtask

    // Task to perform a register write and check result
    task automatic write_and_check(
        input logic [15:0] dest_onehot,
        input logic        bw,
        input logic [15:0] write_val,
        input string       scenario_name
    );
        logic [15:0] expected_val;
        int reg_idx;

        // Determine register index from one-hot
        reg_idx = onehot_to_idx(dest_onehot);

        // Set up stimulus
        inst_dest    <= dest_onehot;
        inst_bw      <= bw;
        reg_dest_val <= write_val;
        reg_dest_wr  <= 1'b1;
        reg_sp_wr    <= 1'b0;
        reg_sr_wr    <= 1'b0;
        reg_sr_clr   <= 1'b0;
        reg_incr     <= 1'b0;
        reg_pc_call  <= 1'b0;
        inst_src     <= 16'h0000;
        reg_sp_val   <= 16'h0000;
        alu_stat     <= 4'h0;
        alu_stat_wr  <= 4'h0;

        @(posedge mclk);
        @(negedge mclk);

        // Compute expected value
        if (bw == 1'b1) begin
            // Byte operation: upper 8 bits zeroed
            expected_val = {8'h00, write_val[7:0]};
        end else begin
            expected_val = write_val;
        end

        // Special handling for R1 (SP): bit 0 masked to 0
        if (reg_idx == 1) begin
            expected_val[0] = 1'b0;
        end

        // Update expected model (R1-R15 only; R0 is not writable)
        if (reg_idx >= 1 && reg_idx <= 15) begin
            expected_regs[reg_idx] = expected_val;
        end

        // Check reg_dest output
        if (reg_dest !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s: reg_dest mismatch. Expected %h, got %h",
                   scenario_name, expected_val, reg_dest); end
        end

        // Verify by reading back through source port
        inst_dest    <= 16'h0000;
        inst_src     <= dest_onehot;
        reg_dest_wr  <= 1'b0;
        @(posedge mclk);
        @(negedge mclk);

        if (reg_src !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s: reg_src readback mismatch. Expected %h, got %h",
                   scenario_name, expected_val, reg_src); end
        end

        // Clear stimulus
        inst_src <= 16'h0000;
    endtask

    // Task to check that non-targeted writable registers remain unchanged
    // R0 is skipped because it always reflects the PC input and is not a
    // physical register that can be written via reg_dest_wr.
    task automatic check_other_regs_unchanged(
        input int target_idx,
        input string scenario_name
    );
        logic [15:0] onehot;
        for (int i = 1; i <= 15; i++) begin
            if (i != target_idx) begin
                // Build one-hot for register i
                onehot = 16'(1) << i;
                inst_src <= onehot;
                @(posedge mclk);
                @(negedge mclk);
                if (reg_src !== expected_regs[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s: Register r%0d unexpectedly changed. Expected %h, got %h",
                           scenario_name, i, expected_regs[i], reg_src); end
                end
            end
        end
        inst_src <= 16'h0000;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        mclk         = 1'b0;
        puc          = 1'b0;
        pc           = 16'h0000;
        reg_dest_wr  = 1'b0;
        reg_sp_wr    = 1'b0;
        reg_sr_wr    = 1'b0;
        reg_sr_clr   = 1'b0;
        reg_incr     = 1'b0;
        reg_pc_call  = 1'b0;
        inst_bw      = 1'b0;
        inst_dest    = 16'h0000;
        inst_src     = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_sp_val   = 16'h0000;
        alu_stat     = 4'h0;
        alu_stat_wr  = 4'h0;

        // Apply reset
        apply_reset();
        init_dut();

        // ============================================
        // Test word writes to all registers R1-R15
        // ============================================
        $display("Testing word writes to R1-R15...");

        // R1 word write
        write_and_check(16'h0002, 1'b0, 16'hABCD, "word_write_r1");
        check_other_regs_unchanged(1, "word_write_r1");

        // R3 word write
        write_and_check(16'h0008, 1'b0, 16'h1234, "word_write_r3");
        check_other_regs_unchanged(3, "word_write_r3");

        // R4 word write
        write_and_check(16'h0010, 1'b0, 16'h5678, "word_write_r4");
        check_other_regs_unchanged(4, "word_write_r4");

        // R5 word write
        write_and_check(16'h0020, 1'b0, 16'h9ABC, "word_write_r5");
        check_other_regs_unchanged(5, "word_write_r5");

        // R6 word write
        write_and_check(16'h0040, 1'b0, 16'hDEF0, "word_write_r6");
        check_other_regs_unchanged(6, "word_write_r6");

        // R7 word write
        write_and_check(16'h0080, 1'b0, 16'h1111, "word_write_r7");
        check_other_regs_unchanged(7, "word_write_r7");

        // R8 word write
        write_and_check(16'h0100, 1'b0, 16'h2222, "word_write_r8");
        check_other_regs_unchanged(8, "word_write_r8");

        // R9 word write
        write_and_check(16'h0200, 1'b0, 16'h3333, "word_write_r9");
        check_other_regs_unchanged(9, "word_write_r9");

        // R10 word write
        write_and_check(16'h0400, 1'b0, 16'h4444, "word_write_r10");
        check_other_regs_unchanged(10, "word_write_r10");

        // R11 word write
        write_and_check(16'h0800, 1'b0, 16'h5555, "word_write_r11");
        check_other_regs_unchanged(11, "word_write_r11");

        // R12 word write
        write_and_check(16'h1000, 1'b0, 16'h6666, "word_write_r12");
        check_other_regs_unchanged(12, "word_write_r12");

        // R13 word write
        write_and_check(16'h2000, 1'b0, 16'h7777, "word_write_r13");
        check_other_regs_unchanged(13, "word_write_r13");

        // R14 word write
        write_and_check(16'h4000, 1'b0, 16'h8888, "word_write_r14");
        check_other_regs_unchanged(14, "word_write_r14");

        // R15 word write
        write_and_check(16'h8000, 1'b0, 16'h9999, "word_write_r15");
        check_other_regs_unchanged(15, "word_write_r15");

        // ============================================
        // Test byte writes to all registers R1-R15
        // ============================================
        $display("Testing byte writes to R1-R15...");

        // R1 byte write
        write_and_check(16'h0002, 1'b1, 16'hABCD, "byte_write_r1");
        check_other_regs_unchanged(1, "byte_write_r1");

        // R3 byte write
        write_and_check(16'h0008, 1'b1, 16'h1234, "byte_write_r3");
        check_other_regs_unchanged(3, "byte_write_r3");

        // R4 byte write
        write_and_check(16'h0010, 1'b1, 16'h5678, "byte_write_r4");
        check_other_regs_unchanged(4, "byte_write_r4");

        // R5 byte write
        write_and_check(16'h0020, 1'b1, 16'h9ABC, "byte_write_r5");
        check_other_regs_unchanged(5, "byte_write_r5");

        // R6 byte write
        write_and_check(16'h0040, 1'b1, 16'hDEF0, "byte_write_r6");
        check_other_regs_unchanged(6, "byte_write_r6");

        // R7 byte write
        write_and_check(16'h0080, 1'b1, 16'h1111, "byte_write_r7");
        check_other_regs_unchanged(7, "byte_write_r7");

        // R8 byte write
        write_and_check(16'h0100, 1'b1, 16'h2222, "byte_write_r8");
        check_other_regs_unchanged(8, "byte_write_r8");

        // R9 byte write
        write_and_check(16'h0200, 1'b1, 16'h3333, "byte_write_r9");
        check_other_regs_unchanged(9, "byte_write_r9");

        // R10 byte write
        write_and_check(16'h0400, 1'b1, 16'h4444, "byte_write_r10");
        check_other_regs_unchanged(10, "byte_write_r10");

        // R11 byte write
        write_and_check(16'h0800, 1'b1, 16'h5555, "byte_write_r11");
        check_other_regs_unchanged(11, "byte_write_r11");

        // R12 byte write
        write_and_check(16'h1000, 1'b1, 16'h6666, "byte_write_r12");
        check_other_regs_unchanged(12, "byte_write_r12");

        // R13 byte write
        write_and_check(16'h2000, 1'b1, 16'h7777, "byte_write_r13");
        check_other_regs_unchanged(13, "byte_write_r13");

        // R14 byte write
        write_and_check(16'h4000, 1'b1, 16'h8888, "byte_write_r14");
        check_other_regs_unchanged(14, "byte_write_r14");

        // R15 byte write
        write_and_check(16'h8000, 1'b1, 16'h9999, "byte_write_r15");
        check_other_regs_unchanged(15, "byte_write_r15");

        // ============================================
        // Corner case: byte_write_nonzero_upper_byte
        // Write byte value with non-zero upper byte to R3,
        // verify upper 8 bits are zeroed
        // ============================================
        $display("Testing byte_write_nonzero_upper_byte...");
        write_and_check(16'h0008, 1'b1, 16'hFF55, "byte_write_nonzero_upper_byte");
        check_other_regs_unchanged(3, "byte_write_nonzero_upper_byte");

        // ============================================
        // Corner case: odd_stack_pointer_destination
        // Write odd value to R1 (SP), verify bit 0 is masked to 0
        // ============================================
        $display("Testing odd_stack_pointer_destination...");

        // Word write with odd value
        write_and_check(16'h0002, 1'b0, 16'hABCD, "odd_stack_pointer_destination_word");
        check_other_regs_unchanged(1, "odd_stack_pointer_destination_word");

        // Byte write with odd value
        write_and_check(16'h0002, 1'b1, 16'h00EF, "odd_stack_pointer_destination_byte");
        check_other_regs_unchanged(1, "odd_stack_pointer_destination_byte");

        // ============================================
        // Additional check: Verify R0 always reflects PC
        // ============================================
        $display("Checking R0 reflects PC...");
        inst_src <= 16'h0001;
        @(posedge mclk);
        @(negedge mclk);
        if (reg_src !== pc) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] R0 does not reflect PC. Expected %h, got %h",
                   pc, reg_src); end
        end
        inst_src <= 16'h0000;

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_STACK_POINTER_WRITE =====
module tb_REQ_STACK_POINTER_WRITE;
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

    // Helper task: apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
    endtask

    // Helper task: initialize all inputs to inactive/default
    task automatic init_inputs();
        alu_stat      <= 4'b0;
        alu_stat_wr   <= 4'b0;
        inst_bw       <= 1'b0;
        inst_dest     <= 16'b0;
        inst_src      <= 16'b0;
        pc            <= 16'h0000;
        reg_dest_val  <= 16'b0;
        reg_dest_wr   <= 1'b0;
        reg_pc_call   <= 1'b0;
        reg_sp_val    <= 16'b0;
        reg_sp_wr     <= 1'b0;
        reg_sr_wr     <= 1'b0;
        reg_sr_clr    <= 1'b0;
        reg_incr      <= 1'b0;
    endtask

    // Helper task: wait for N clock cycles
    task automatic wait_clks(int n);
        repeat (n) @(posedge mclk);
    endtask

    // Helper task: read r1 (SP) via inst_src
    task automatic read_sp_via_src(output logic [15:0] val);
        inst_src <= 16'h0002; // one-hot for r1
        @(negedge mclk); // let combinational logic settle
        val = reg_src;
        inst_src <= 16'h0000;
    endtask

    // Helper task: read r1 (SP) via inst_dest
    task automatic read_sp_via_dest(output logic [15:0] val);
        inst_dest <= 16'h0002; // one-hot for r1
        @(negedge mclk);
        val = reg_dest;
        inst_dest <= 16'h0000;
    endtask

    // ========================================================================
    // Test: sp_write_active
    // Description: When reg_sp_wr is asserted, the stack pointer register r1
    //              is updated with reg_sp_val, with bit 0 masked to zero.
    // ========================================================================
    task automatic test_sp_write_active();
        logic [15:0] sp_val;
        logic [15:0] expected_sp;

        $display("Running test_sp_write_active...");
        apply_reset();
        init_inputs();

        // Write a value to SP with bit 0 = 1, expect bit 0 masked to 0
        reg_sp_val <= 16'hABCD;
        reg_sp_wr  <= 1'b1;
        @(posedge mclk);
        reg_sp_wr  <= 1'b0;
        @(negedge mclk);

        read_sp_via_src(sp_val);
        expected_sp = 16'hABCD & 16'hFFFE; // bit 0 masked to zero
        if (sp_val !== expected_sp)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] sp_write_active: Expected SP=0x%04h, got 0x%04h", expected_sp, sp_val); end

        // Write another value with bit 0 = 0
        reg_sp_val <= 16'h1234;
        reg_sp_wr  <= 1'b1;
        @(posedge mclk);
        reg_sp_wr  <= 1'b0;
        @(negedge mclk);

        read_sp_via_src(sp_val);
        expected_sp = 16'h1234; // bit 0 already 0
        if (sp_val !== expected_sp)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] sp_write_active (bit0=0): Expected SP=0x%04h, got 0x%04h", expected_sp, sp_val); end

        $display("PASS: test_sp_write_active");
    endtask

    // ========================================================================
    // Test: sp_write_odd_value
    // Description: Specifically test that odd values written to SP have bit 0
    //              forced to zero.
    // ========================================================================
    task automatic test_sp_write_odd_value();
        logic [15:0] sp_val;
        logic [15:0] expected_sp;

        $display("Running test_sp_write_odd_value...");
        apply_reset();
        init_inputs();

        // Test multiple odd values
        for (int i = 0; i < 8; i++) begin
            reg_sp_val <= 16'hFFFF - (i * 2); // odd values: FFFF, FFFD, FFFB, ...
            reg_sp_wr  <= 1'b1;
            @(posedge mclk);
            reg_sp_wr  <= 1'b0;
            @(negedge mclk);

            read_sp_via_src(sp_val);
            expected_sp = reg_sp_val & 16'hFFFE;
            if (sp_val !== expected_sp)
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] sp_write_odd_value: For input 0x%04h, Expected SP=0x%04h, got 0x%04h",
                       reg_sp_val, expected_sp, sp_val); end
        end

        $display("PASS: test_sp_write_odd_value");
    endtask

    // ========================================================================
    // Test: sp_write_with_increment
    // Description: SP write takes priority over increment operations.
    //              When both reg_sp_wr and reg_incr are asserted, SP should
    //              be updated with reg_sp_val (bit 0 masked), not incremented.
    // ========================================================================
    task automatic test_sp_write_with_increment();
        logic [15:0] sp_val;
        logic [15:0] expected_sp;

        $display("Running test_sp_write_with_increment...");
        apply_reset();
        init_inputs();

        // First, set SP to a known value
        reg_sp_val <= 16'h1000;
        reg_sp_wr  <= 1'b1;
        @(posedge mclk);
        reg_sp_wr  <= 1'b0;
        @(negedge mclk);

        // Now assert both reg_sp_wr and reg_incr targeting r1
        inst_src    <= 16'h0002; // r1
        inst_bw     <= 1'b0;     // word increment (by 2)
        reg_sp_val  <= 16'hA5A5; // odd value to test masking
        reg_sp_wr   <= 1'b1;
        reg_incr    <= 1'b1;
        @(posedge mclk);
        reg_sp_wr   <= 1'b0;
        reg_incr    <= 1'b0;
        inst_src    <= 16'h0000;
        @(negedge mclk);

        read_sp_via_src(sp_val);
        expected_sp = 16'hA5A5 & 16'hFFFE; // SP write should win, bit 0 masked
        if (sp_val !== expected_sp)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] sp_write_with_increment: Expected SP=0x%04h (write priority), got 0x%04h", expected_sp, sp_val); end

        // Verify that increment alone works (sanity check)
        reg_sp_val <= 16'h2000;
        reg_sp_wr  <= 1'b1;
        @(posedge mclk);
        reg_sp_wr  <= 1'b0;
        @(negedge mclk);

        inst_src  <= 16'h0002; // r1
        inst_bw   <= 1'b0;     // word increment (by 2)
        reg_incr  <= 1'b1;
        @(posedge mclk);
        reg_incr  <= 1'b0;
        inst_src  <= 16'h0000;
        @(negedge mclk);

        read_sp_via_src(sp_val);
        expected_sp = 16'h2002; // 0x2000 + 2
        if (sp_val !== expected_sp)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] sp_write_with_increment (increment only): Expected SP=0x%04h, got 0x%04h", expected_sp, sp_val); end

        $display("PASS: test_sp_write_with_increment");
    endtask

    // ========================================================================
    // Test: destination_write_priority
    // Description: Destination write (reg_dest_wr) targeting r1 takes priority
    //              over SP write (reg_sp_wr). The DUT applies bit-0 masking to
    //              all writes to r1 (SP), including destination writes.
    // ========================================================================
    task automatic test_destination_write_priority();
        logic [15:0] sp_val;
        logic [15:0] expected_sp;

        $display("Running test_destination_write_priority...");
        apply_reset();
        init_inputs();

        // Set SP to a known value first
        reg_sp_val <= 16'h3000;
        reg_sp_wr  <= 1'b1;
        @(posedge mclk);
        reg_sp_wr  <= 1'b0;
        @(negedge mclk);

        // Now assert both reg_dest_wr (targeting r1) and reg_sp_wr
        // Destination write should win, but bit 0 is masked on all r1 writes
        inst_dest    <= 16'h0002; // r1
        reg_dest_val <= 16'hBEEF;
        reg_dest_wr  <= 1'b1;
        reg_sp_val   <= 16'hDEAD;
        reg_sp_wr    <= 1'b1;
        @(posedge mclk);
        reg_dest_wr  <= 1'b0;
        reg_sp_wr    <= 1'b0;
        inst_dest    <= 16'h0000;
        @(negedge mclk);

        read_sp_via_src(sp_val);
        // Destination write wins, but r1 always has bit 0 masked to zero
        expected_sp = 16'hBEEE;
        if (sp_val !== expected_sp)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] destination_write_priority: Expected SP=0x%04h (dest write priority, bit0 masked), got 0x%04h", expected_sp, sp_val); end

        // Also test with inst_bw=1 (byte operation) to ensure dest write still wins
        // but with byte masking (upper byte zeroed) AND bit 0 masking
        reg_sp_val <= 16'h4000;
        reg_sp_wr  <= 1'b1;
        @(posedge mclk);
        reg_sp_wr  <= 1'b0;
        @(negedge mclk);

        inst_bw      <= 1'b1;     // byte operation
        inst_dest    <= 16'h0002; // r1
        reg_dest_val <= 16'hABCD;
        reg_dest_wr  <= 1'b1;
        reg_sp_val   <= 16'hFFFF;
        reg_sp_wr    <= 1'b1;
        @(posedge mclk);
        reg_dest_wr  <= 1'b0;
        reg_sp_wr    <= 1'b0;
        inst_dest    <= 16'h0000;
        inst_bw      <= 1'b0;
        @(negedge mclk);

        read_sp_via_src(sp_val);
        // Byte operation: only lower 8 bits of reg_dest_val are written, upper 8 zeroed,
        // and bit 0 is masked to zero
        expected_sp = {8'h00, 8'hCC};
        if (sp_val !== expected_sp)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] destination_write_priority (byte): Expected SP=0x%04h, got 0x%04h", expected_sp, sp_val); end

        $display("PASS: test_destination_write_priority");
    endtask

    // ========================================================================
    // Test: sp_write_after_reset
    // Description: Verify SP is 0 after reset, then can be written.
    // ========================================================================
    task automatic test_sp_write_after_reset();
        logic [15:0] sp_val;

        $display("Running test_sp_write_after_reset...");
        init_inputs();
        apply_reset();

        read_sp_via_src(sp_val);
        if (sp_val !== 16'h0000)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] sp_write_after_reset: Expected SP=0x0000 after reset, got 0x%04h", sp_val); end

        // Write and verify
        reg_sp_val <= 16'h55AA;
        reg_sp_wr  <= 1'b1;
        @(posedge mclk);
        reg_sp_wr  <= 1'b0;
        @(negedge mclk);

        read_sp_via_src(sp_val);
        if (sp_val !== 16'h55AA)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] sp_write_after_reset: Expected SP=0x55AA after write, got 0x%04h", sp_val); end

        $display("PASS: test_sp_write_after_reset");
    endtask

    // ========================================================================
    // Main test sequence
    // ========================================================================
    initial begin
        mclk = 1'b0;
        init_inputs();

        $display("==============================================");
        $display("Starting REQ_STACK_POINTER_WRITE tests...");
        $display("==============================================");

        test_sp_write_active();
        test_sp_write_odd_value();
        test_sp_write_with_increment();
        test_destination_write_priority();
        test_sp_write_after_reset();

        $display("==============================================");
        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        $display("==============================================");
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

    // Task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
    endtask

    // Task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat        <= 4'b0;
        alu_stat_wr     <= 4'b0;
        inst_bw         <= 1'b0;
        inst_dest       <= 16'b0;
        inst_src        <= 16'b0;
        pc              <= 16'b0;
        reg_dest_val    <= 16'b0;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b0;
        reg_sp_val      <= 16'b0;
        reg_sp_wr       <= 1'b0;
        reg_sr_wr       <= 1'b0;
        reg_sr_clr      <= 1'b0;
        reg_incr        <= 1'b0;
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int cycles);
        repeat (cycles) @(posedge mclk);
    endtask

    // Task to check pc_sw and pc_sw_wr when pc_sw_wr is expected asserted
    task automatic check_pc_switch_active(
        input string scenario,
        input logic [15:0] exp_pc_sw
    );
        if (pc_sw_wr !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr expected 1, got %b",
                   scenario, pc_sw_wr); end
        end
        if (pc_sw !== exp_pc_sw) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                   scenario, exp_pc_sw, pc_sw); end
        end
    endtask

    // Task to check pc_sw_wr is deasserted (pc_sw value is not checked per spec)
    task automatic check_pc_switch_inactive(
        input string scenario
    );
        if (pc_sw_wr !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr expected 0, got %b",
                   scenario, pc_sw_wr); end
        end
    endtask

    // Task to perform a write to r0 (PC) and verify pc_sw behavior
    task automatic test_pc_write(
        input string scenario,
        input logic        bw,
        input logic [15:0] dest_val,
        input logic        call_active
    );
        logic [15:0] expected_val;

        // Calculate expected pc_sw value based on inst_bw
        if (bw) begin
            // Byte mode: only lower 8 bits, upper 8 bits zeroed
            expected_val = {8'b0, dest_val[7:0]};
        end else begin
            // Word mode: full 16 bits
            expected_val = dest_val;
        end

        // Apply stimulus
        inst_bw         <= bw;
        inst_dest       <= 16'h0001;  // r0 (PC) is bit 0
        reg_dest_val    <= dest_val;
        reg_dest_wr     <= ~call_active;
        reg_pc_call     <= call_active;
        @(posedge mclk);

        // Check outputs after the clock edge
        check_pc_switch_active(scenario, expected_val);

        // Deassert signals
        inst_dest       <= 16'b0;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b0;
        @(posedge mclk);

        // Verify pc_sw_wr deasserts after write cycle
        check_pc_switch_inactive({scenario, "_deasserted"});
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mclk = 1'b0;
        init_inputs();
        puc = 1'b1;

        // Apply reset
        apply_reset();

        // After reset, verify pc_sw_wr is deasserted
        check_pc_switch_inactive("after_reset");

        // ============================================
        // Scenario: pc_write_active
        // Write to r0 (PC) with reg_dest_wr asserted
        // ============================================
        test_pc_write("pc_write_active_word", 1'b0, 16'hABCD, 1'b0);
        test_pc_write("pc_write_active_word_2", 1'b0, 16'h1234, 1'b0);

        // ============================================
        // Scenario: pc_call_active
        // reg_pc_call asserted (CALL instruction)
        // ============================================
        test_pc_write("pc_call_active_word", 1'b0, 16'hDEAD, 1'b1);
        test_pc_write("pc_call_active_word_2", 1'b0, 16'hBEEF, 1'b1);

        // ============================================
        // Scenario: pc_write_byte_mode
        // Write to r0 with inst_bw=1 (byte mode)
        // ============================================
        test_pc_write("pc_write_byte_mode", 1'b1, 16'hABCD, 1'b0);
        test_pc_write("pc_write_byte_mode_2", 1'b1, 16'h12EF, 1'b0);

        // ============================================
        // Scenario: pc_write_word_mode
        // Write to r0 with inst_bw=0 (word mode)
        // ============================================
        test_pc_write("pc_write_word_mode", 1'b0, 16'h55AA, 1'b0);
        test_pc_write("pc_write_word_mode_2", 1'b0, 16'hFF00, 1'b0);

        // ============================================
        // Additional corner cases
        // ============================================

        // Test: pc_sw_wr should NOT be asserted when writing to a non-r0 register
        inst_bw         <= 1'b0;
        inst_dest       <= 16'h0002;  // r1 (not PC)
        reg_dest_val    <= 16'hCAFE;
        reg_dest_wr     <= 1'b1;
        reg_pc_call     <= 1'b0;
        @(posedge mclk);
        check_pc_switch_inactive("non_pc_write");
        inst_dest       <= 16'b0;
        reg_dest_wr     <= 1'b0;
        @(posedge mclk);

        // Test: pc_sw_wr should NOT be asserted when reg_dest_wr=0 and reg_pc_call=0
        // even when inst_dest points to r0
        inst_bw         <= 1'b0;
        inst_dest       <= 16'h0001;  // r0
        reg_dest_val    <= 16'hFFFF;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b0;
        @(posedge mclk);
        check_pc_switch_inactive("no_write_no_call");
        inst_dest       <= 16'b0;
        @(posedge mclk);

        // Test: Byte mode with value 0xFF should produce 0x00FF
        test_pc_write("byte_mode_0xFF", 1'b1, 16'hFFFF, 1'b0);

        // Test: Byte mode with value 0x00 should produce 0x0000
        test_pc_write("byte_mode_0x00", 1'b1, 16'h0000, 1'b0);

        // Test: Word mode with value 0xFFFF should produce 0xFFFF
        test_pc_write("word_mode_0xFFFF", 1'b0, 16'hFFFF, 1'b0);

        // Test: CALL with byte mode (should still zero upper bits)
        test_pc_write("call_byte_mode", 1'b1, 16'hABCD, 1'b1);

        // Test: Multiple consecutive writes
        test_pc_write("consecutive_1", 1'b0, 16'h1111, 1'b0);
        test_pc_write("consecutive_2", 1'b0, 16'h2222, 1'b0);
        test_pc_write("consecutive_3", 1'b1, 16'h33CC, 1'b0);

        // Test: reg_pc_call alone (without reg_dest_wr) asserts pc_sw_wr
        inst_bw         <= 1'b0;
        inst_dest       <= 16'h0001;
        reg_dest_val    <= 16'hBEEF;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b1;
        @(posedge mclk);
        check_pc_switch_active("call_only", 16'hBEEF);
        reg_pc_call     <= 1'b0;
        @(posedge mclk);
        check_pc_switch_inactive("call_only_deasserted");

        // Test: reg_dest_wr alone (without reg_pc_call) asserts pc_sw_wr for r0
        inst_bw         <= 1'b0;
        inst_dest       <= 16'h0001;
        reg_dest_val    <= 16'hDEAD;
        reg_dest_wr     <= 1'b1;
        reg_pc_call     <= 1'b0;
        @(posedge mclk);
        check_pc_switch_active("write_only", 16'hDEAD);
        inst_dest       <= 16'b0;
        reg_dest_wr     <= 1'b0;
        @(posedge mclk);
        check_pc_switch_inactive("write_only_deasserted");

        // Test: Both reg_dest_wr and reg_pc_call asserted simultaneously
        inst_bw         <= 1'b0;
        inst_dest       <= 16'h0001;
        reg_dest_val    <= 16'hCAFE;
        reg_dest_wr     <= 1'b1;
        reg_pc_call     <= 1'b1;
        @(posedge mclk);
        check_pc_switch_active("both_write_and_call", 16'hCAFE);
        inst_dest       <= 16'b0;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b0;
        @(posedge mclk);
        check_pc_switch_inactive("both_write_and_call_deasserted");

        // All tests passed
        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_DEST_REGISTER_WRITE u_REQ_DEST_REGISTER_WRITE();
    tb_REQ_STACK_POINTER_WRITE u_REQ_STACK_POINTER_WRITE();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_STACK_POINTER_WRITE.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
