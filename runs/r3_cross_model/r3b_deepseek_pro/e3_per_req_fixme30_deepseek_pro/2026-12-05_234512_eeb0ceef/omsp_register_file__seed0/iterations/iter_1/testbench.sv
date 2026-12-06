`timescale 1ns/1ps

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
    tb_REQ_STACK_POINTER_WRITE u_REQ_STACK_POINTER_WRITE();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_STACK_POINTER_WRITE.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
