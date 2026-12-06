`timescale 1ns / 1ps

module tb_REQ_DEST_REGISTER_WRITE;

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
            $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s: reg_dest mismatch. Expected %h, got %h",
                   scenario_name, expected_val, reg_dest);
        end

        // Verify by reading back through source port
        inst_dest    <= 16'h0000;
        inst_src     <= dest_onehot;
        reg_dest_wr  <= 1'b0;
        @(posedge mclk);
        @(negedge mclk);

        if (reg_src !== expected_val) begin
            $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s: reg_src readback mismatch. Expected %h, got %h",
                   scenario_name, expected_val, reg_src);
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
                    $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] %s: Register r%0d unexpectedly changed. Expected %h, got %h",
                           scenario_name, i, expected_regs[i], reg_src);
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
            $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] R0 does not reflect PC. Expected %h, got %h",
                   pc, reg_src);
        end
        inst_src <= 16'h0000;

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        $finish;
    end

endmodule
