module tb_REQ_PC_SWITCH;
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
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr expected 1, got %b",
                   scenario, pc_sw_wr);
        end
        if (pc_sw !== exp_pc_sw) begin
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                   scenario, exp_pc_sw, pc_sw);
        end
    endtask

    // Task to check pc_sw_wr is deasserted (pc_sw value is not checked per spec)
    task automatic check_pc_switch_inactive(
        input string scenario
    );
        if (pc_sw_wr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr expected 0, got %b",
                   scenario, pc_sw_wr);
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
        $finish;
    end

endmodule
