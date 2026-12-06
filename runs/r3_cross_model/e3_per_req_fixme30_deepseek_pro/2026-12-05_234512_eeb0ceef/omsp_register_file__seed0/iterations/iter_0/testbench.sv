`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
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

    // Task to apply reset and check initial state
    task automatic apply_puc_and_check();
        // Apply puc
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        @(negedge mclk);

        // After reset, check that all registers r1-r15 are zero
        // We check by reading each register through reg_src
        // r0 is special (always pc), not checked for zero
        for (int i = 1; i <= 15; i++) begin
            inst_src = 16'(1 << i);
            inst_dest = 16'h0000;
            reg_dest_wr = 1'b0;
            reg_sp_wr = 1'b0;
            reg_sr_wr = 1'b0;
            reg_sr_clr = 1'b0;
            reg_incr = 1'b0;
            reg_pc_call = 1'b0;
            inst_bw = 1'b0;
            alu_stat = 4'h0;
            alu_stat_wr = 4'h0;
            reg_dest_val = 16'h0000;
            reg_sp_val = 16'h0000;
            pc = 16'h0000;
            @(negedge mclk);
            if (reg_src !== 16'h0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Register r%0d not zero after puc. Expected 16'h0000, got 16'h%04h", i, reg_src); end
            end
        end

        // Check status register r2 flags via status output
        if (status !== 4'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Status flags not zero after puc. Expected 4'h0, got 4'h%01h", status); end
        end

        // Check control bits from r2
        if (cpuoff !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] cpuoff not zero after puc. Expected 1'b0, got 1'b%01b", cpuoff); end
        end
        if (gie !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] gie not zero after puc. Expected 1'b0, got 1'b%01b", gie); end
        end
        if (oscoff !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] oscoff not zero after puc. Expected 1'b0, got 1'b%01b", oscoff); end
        end
        if (scg1 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] scg1 not zero after puc. Expected 1'b0, got 1'b%01b", scg1); end
        end
    endtask

    // Task to write a value to a register and verify
    task automatic write_and_check(int reg_idx, logic [15:0] value);
        inst_dest = 16'(1 << reg_idx);
        inst_src = 16'h0000;
        reg_dest_val = value;
        reg_dest_wr = 1'b1;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        reg_sp_val = 16'h0000;
        pc = 16'h0000;
        @(posedge mclk);
        @(negedge mclk);

        // Read back
        inst_dest = 16'h0000;
        inst_src = 16'(1 << reg_idx);
        reg_dest_wr = 1'b0;
        @(negedge mclk);
        if (reg_src !== value) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Register r%0d write/read mismatch. Expected 16'h%04h, got 16'h%04h", reg_idx, value, reg_src); end
        end
    endtask

    // Task to write to status register and verify
    task automatic write_sr_and_check(logic [15:0] value);
        // r2 is status register
        inst_dest = 16'(1 << 2);
        inst_src = 16'h0000;
        reg_dest_val = value;
        reg_dest_wr = 1'b1;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b1;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        reg_sp_val = 16'h0000;
        pc = 16'h0000;
        @(posedge mclk);
        @(negedge mclk);

        // Read back
        inst_dest = 16'h0000;
        inst_src = 16'(1 << 2);
        reg_dest_wr = 1'b0;
        reg_sr_wr = 1'b0;
        @(negedge mclk);
        if (reg_src !== value) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Status register r2 write/read mismatch. Expected 16'h%04h, got 16'h%04h", value, reg_src); end
        end
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize all inputs
        mclk = 1'b0;
        puc = 1'b0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 1'b0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        pc = 16'h0000;

        // Wait a few cycles
        repeat(2) @(posedge mclk);

        // ============================================
        // Scenario 1: puc_asserted
        // ============================================
        $display("Running scenario: puc_asserted");
        apply_puc_and_check();

        // ============================================
        // Scenario 2: puc_with_dest_write
        // ============================================
        $display("Running scenario: puc_with_dest_write");

        // First, write some values to registers
        write_and_check(1, 16'hAAAA);
        write_and_check(3, 16'hBBBB);
        write_and_check(5, 16'hCCCC);
        write_and_check(15, 16'hDDDD);

        // Verify they were written
        inst_dest = 16'h0000;
        inst_src = 16'(1 << 1);
        reg_dest_wr = 1'b0;
        @(negedge mclk);
        if (reg_src !== 16'hAAAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Pre-puc write to r1 failed. Expected 16'hAAAA, got 16'h%04h", reg_src); end
        end

        // Now apply puc while a dest write is active
        inst_dest = 16'(1 << 4);
        inst_src = 16'h0000;
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1'b1;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b0;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        reg_sp_val = 16'h0000;
        pc = 16'h0000;

        // Assert puc
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        reg_dest_wr = 1'b0;
        @(negedge mclk);

        // Check that all registers are zero after puc, despite the concurrent write
        for (int i = 1; i <= 15; i++) begin
            inst_src = 16'(1 << i);
            inst_dest = 16'h0000;
            @(negedge mclk);
            if (reg_src !== 16'h0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Register r%0d not zero after puc with concurrent dest write. Expected 16'h0000, got 16'h%04h", i, reg_src); end
            end
        end

        // Check status flags
        if (status !== 4'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Status flags not zero after puc with concurrent dest write. Expected 4'h0, got 4'h%01h", status); end
        end

        // Check control bits
        if (cpuoff !== 1'b0 || gie !== 1'b0 || oscoff !== 1'b0 || scg1 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Control bits not zero after puc with concurrent dest write"); end
        end

        // ============================================
        // Scenario 3: puc_with_sr_write
        // ============================================
        $display("Running scenario: puc_with_sr_write");

        // First, write some values to registers including status register
        write_and_check(1, 16'hAAAA);
        write_sr_and_check(16'h00F0); // Set some control bits and flags

        // Verify status register was written
        inst_dest = 16'h0000;
        inst_src = 16'(1 << 2);
        reg_dest_wr = 1'b0;
        reg_sr_wr = 1'b0;
        @(negedge mclk);
        if (reg_src !== 16'h00F0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Pre-puc write to r2 failed. Expected 16'h00F0, got 16'h%04h", reg_src); end
        end

        // Now apply puc while a status register write is active
        inst_dest = 16'(1 << 2);
        inst_src = 16'h0000;
        reg_dest_val = 16'hFFFF;
        reg_dest_wr = 1'b1;
        reg_sp_wr = 1'b0;
        reg_sr_wr = 1'b1;
        reg_sr_clr = 1'b0;
        reg_incr = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw = 1'b0;
        alu_stat = 4'hF;
        alu_stat_wr = 4'hF;
        reg_sp_val = 16'h0000;
        pc = 16'h0000;

        // Assert puc
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        reg_dest_wr = 1'b0;
        reg_sr_wr = 1'b0;
        @(negedge mclk);

        // Check that all registers are zero after puc, despite the concurrent sr write
        for (int i = 1; i <= 15; i++) begin
            inst_src = 16'(1 << i);
            inst_dest = 16'h0000;
            @(negedge mclk);
            if (reg_src !== 16'h0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Register r%0d not zero after puc with concurrent sr write. Expected 16'h0000, got 16'h%04h", i, reg_src); end
            end
        end

        // Check status flags
        if (status !== 4'h0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Status flags not zero after puc with concurrent sr write. Expected 4'h0, got 4'h%01h", status); end
        end

        // Check control bits
        if (cpuoff !== 1'b0 || gie !== 1'b0 || oscoff !== 1'b0 || scg1 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] Control bits not zero after puc with concurrent sr write"); end
        end

        // All checks passed
        $display("PASS: [REQ_RESET]");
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
    //              over SP write (reg_sp_wr).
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
        // Destination write should win, and for dest write, inst_bw determines
        // if byte masking applies. Here inst_bw=0 (word), so full value.
        expected_sp = 16'hBEEF;
        if (sp_val !== expected_sp)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] destination_write_priority: Expected SP=0x%04h (dest write priority), got 0x%04h", expected_sp, sp_val); end

        // Also test with inst_bw=1 (byte operation) to ensure dest write still wins
        // but with byte masking (upper byte zeroed)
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
        // Byte operation: only lower 8 bits of reg_dest_val are written, upper 8 zeroed
        expected_sp = {8'h00, 8'hCD};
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

// ===== Requirement Group: REQ_STATUS_OUTPUTS =====
module tb_REQ_STATUS_OUTPUTS;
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

    // Task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
    endtask

    // Task to initialize all inputs to inactive/default state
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

    // Task to write to status register (r2) via reg_dest_wr
    // inst_dest must be 16'h0004 (one-hot for r2)
    task automatic write_r2(input [15:0] value);
        inst_dest       <= 16'h0004;
        reg_dest_val    <= value;
        reg_dest_wr     <= 1'b1;
        @(posedge mclk);
        reg_dest_wr     <= 1'b0;
        inst_dest       <= 16'b0;
    endtask

    // Task to write to status register via reg_sr_wr (using alu_stat and alu_stat_wr)
    task automatic write_r2_sr_wr(input [3:0] alu_stat_val, input [3:0] alu_stat_wr_val);
        alu_stat        <= alu_stat_val;
        alu_stat_wr     <= alu_stat_wr_val;
        reg_sr_wr       <= 1'b1;
        @(posedge mclk);
        reg_sr_wr       <= 1'b0;
        alu_stat_wr     <= 4'b0;
    endtask

    // Task to clear status register via reg_sr_clr
    task automatic clear_r2();
        reg_sr_clr <= 1'b1;
        @(posedge mclk);
        reg_sr_clr <= 1'b0;
    endtask

    // Task to check status flags output
    task automatic check_status_flags(input [3:0] expected);
        if (status !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status flags mismatch. Expected %b, got %b", expected, status); end
        end
    endtask

    // Task to check gie output
    task automatic check_gie(input logic expected);
        if (gie !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] gie mismatch. Expected %b, got %b", expected, gie); end
        end
    endtask

    // Task to check cpuoff output
    task automatic check_cpuoff(input logic expected);
        if (cpuoff !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff mismatch. Expected %b, got %b", expected, cpuoff); end
        end
    endtask

    // Task to check oscoff output
    task automatic check_oscoff(input logic expected);
        if (oscoff !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] oscoff mismatch. Expected %b, got %b", expected, oscoff); end
        end
    endtask

    // Task to check scg1 output
    task automatic check_scg1(input logic expected);
        if (scg1 !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] scg1 mismatch. Expected %b, got %b", expected, scg1); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize clock and inputs
        mclk = 1'b0;
        init_inputs();

        // Apply reset
        apply_reset();

        // After reset, all status bits and control bits should be 0
        check_status_flags(4'b0000);
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // =============================================
        // Test: status_flags_output
        // Write various values to r2 and check status[3:0]
        // =============================================
        $display("Test: status_flags_output");
        // Write 4'b1010 to r2 (V=1, N=0, Z=1, C=0)
        write_r2(16'h020A); // bits[3:0] = 4'b1010, bit 8 = 0
        check_status_flags(4'b1010);

        // Write 4'b0101 to r2
        write_r2(16'h0005);
        check_status_flags(4'b0101);

        // Write 4'b1111 to r2
        write_r2(16'h000F);
        check_status_flags(4'b1111);

        // Write 4'b0000 to r2
        write_r2(16'h0000);
        check_status_flags(4'b0000);

        // =============================================
        // Test: gie_output_set
        // Set bit 3 of r2 and check gie output
        // =============================================
        $display("Test: gie_output_set");
        write_r2(16'h0008); // bit 3 = 1
        check_gie(1'b1);
        check_status_flags(4'b1000); // V=1 because bit 3 is also V? No, V is bit 8. Status[3:0] are bits 0,1,2,8. Bit 3 is GIE, not in status[3:0].
        // Actually status[3:0] = {r2[8], r2[2], r2[1], r2[0]}. So writing 0x0008 sets r2[3]=1, r2[2:0]=0, r2[8]=0 => status=4'b0000.
        check_status_flags(4'b0000);

        // =============================================
        // Test: cpuoff_output_set
        // Set bit 4 of r2 and check cpuoff output
        // =============================================
        $display("Test: cpuoff_output_set");
        write_r2(16'h0010); // bit 4 = 1
        check_cpuoff(1'b1);
        check_status_flags(4'b0000);

        // =============================================
        // Test: oscoff_output_set
        // Set bit 5 of r2 and check oscoff output
        // =============================================
        $display("Test: oscoff_output_set");
        write_r2(16'h0020); // bit 5 = 1
        check_oscoff(1'b1);
        check_status_flags(4'b0000);

        // =============================================
        // Test: scg1_output_set
        // Set bit 7 of r2 and check scg1 output
        // =============================================
        $display("Test: scg1_output_set");
        write_r2(16'h0080); // bit 7 = 1
        check_scg1(1'b1);
        check_status_flags(4'b0000);

        // =============================================
        // Test: gie_output_clear
        // Clear bit 3 of r2 and check gie output
        // =============================================
        $display("Test: gie_output_clear");
        // First set all bits
        write_r2(16'h00FF);
        check_gie(1'b1);
        // Now clear only bit 3
        write_r2(16'h00F7); // bit 3 = 0
        check_gie(1'b0);

        // =============================================
        // Test: cpuoff_output_clear
        // Clear bit 4 of r2 and check cpuoff output
        // =============================================
        $display("Test: cpuoff_output_clear");
        write_r2(16'h00FF);
        check_cpuoff(1'b1);
        write_r2(16'h00EF); // bit 4 = 0
        check_cpuoff(1'b0);

        // =============================================
        // Test: oscoff_output_clear
        // Clear bit 5 of r2 and check oscoff output
        // =============================================
        $display("Test: oscoff_output_clear");
        write_r2(16'h00FF);
        check_oscoff(1'b1);
        write_r2(16'h00DF); // bit 5 = 0
        check_oscoff(1'b0);

        // =============================================
        // Test: scg1_output_clear
        // Clear bit 7 of r2 and check scg1 output
        // =============================================
        $display("Test: scg1_output_clear");
        write_r2(16'h00FF);
        check_scg1(1'b1);
        write_r2(16'h007F); // bit 7 = 0
        check_scg1(1'b0);

        // =============================================
        // Test: cpuoff_immediate_write
        // When r2 is written, cpuoff should reflect the new value immediately (combinational)
        // We'll check that cpuoff updates on the same cycle as the write, not one cycle later.
        // Since we use non-blocking assignments and check after posedge, we need to verify
        // that cpuoff reflects the written value without an extra clock cycle.
        // =============================================
        $display("Test: cpuoff_immediate_write");
        // Clear r2 first
        write_r2(16'h0000);
        check_cpuoff(1'b0);

        // Now write with cpuoff bit set and check immediately after the same posedge
        inst_dest       <= 16'h0004;
        reg_dest_val    <= 16'h0010; // bit 4 = 1
        reg_dest_wr     <= 1'b1;
        @(posedge mclk);
        // After posedge, the register should be updated and cpuoff should reflect the new value
        // Check immediately (combinational path from r2 to cpuoff)
        if (cpuoff !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff not set immediately after write. Expected 1, got %b", cpuoff); end
        end
        reg_dest_wr     <= 1'b0;
        inst_dest       <= 16'b0;

        // Also verify that after another cycle it remains set
        @(posedge mclk);
        check_cpuoff(1'b1);

        // Test clearing cpuoff immediately
        inst_dest       <= 16'h0004;
        reg_dest_val    <= 16'h0000;
        reg_dest_wr     <= 1'b1;
        @(posedge mclk);
        if (cpuoff !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] cpuoff_immediate_write: cpuoff not cleared immediately after write. Expected 0, got %b", cpuoff); end
        end
        reg_dest_wr     <= 1'b0;
        inst_dest       <= 16'b0;

        // =============================================
        // Additional tests: reg_sr_wr and reg_sr_clr effects on outputs
        // =============================================
        $display("Test: reg_sr_wr effects on outputs");
        // Clear r2
        write_r2(16'h0000);
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // Use reg_sr_wr to set specific bits via alu_stat_wr
        // alu_stat_wr bits correspond to V, N, Z, C (status flags), not control bits.
        // Control bits (GIE, CPUOFF, OSCOFF, SCG1) are not directly writable via alu_stat_wr.
        // They are only writable via reg_dest_wr to r2.
        // But we should verify that reg_sr_wr does not affect control bits.
        write_r2_sr_wr(4'b1111, 4'b1111); // Write all status flags
        check_status_flags(4'b1111);
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);

        // =============================================
        // Test: reg_sr_clr effects
        // =============================================
        $display("Test: reg_sr_clr effects on outputs");
        // Set all bits in r2
        write_r2(16'h00FF);
        check_gie(1'b1);
        check_cpuoff(1'b1);
        check_oscoff(1'b1);
        check_scg1(1'b1);
        check_status_flags(4'b1111); // bits 0,1,2,8 set

        // Clear r2 via reg_sr_clr
        clear_r2();
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);
        check_status_flags(4'b0000);

        // =============================================
        // Test: V flag (bit 8) in status output
        // =============================================
        $display("Test: V flag in status output");
        write_r2(16'h0100); // bit 8 = 1, others 0
        check_status_flags(4'b1000); // V=1, N=0, Z=0, C=0
        write_r2(16'h0000);
        check_status_flags(4'b0000);

        // =============================================
        // Test: Simultaneous control bits
        // =============================================
        $display("Test: Simultaneous control bits");
        write_r2(16'h00B8); // bits 7,5,4,3 set (SCG1, OSCOFF, CPUOFF, GIE)
        check_gie(1'b1);
        check_cpuoff(1'b1);
        check_oscoff(1'b1);
        check_scg1(1'b1);
        check_status_flags(4'b1000); // bit 8=0, bit 2=0, bit 1=0, bit 0=0 (0x00B8 has bits 3,4,5,7 set, not 0,1,2,8)

        // =============================================
        // Test: reg_incr does not affect status/control outputs
        // =============================================
        $display("Test: reg_incr does not affect status outputs");
        write_r2(16'h0000);
        // Attempt increment on r2 (inst_src = 16'h0004)
        inst_src <= 16'h0004;
        reg_incr <= 1'b1;
        @(posedge mclk);
        reg_incr <= 1'b0;
        inst_src <= 16'b0;
        // r2 should not be incremented (increment only applies to general registers? spec says source register specified by inst_src)
        // But r2 is special; we just verify outputs remain unchanged
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);
        check_status_flags(4'b0000);

        // =============================================
        // Test: reg_sp_wr does not affect status outputs
        // =============================================
        $display("Test: reg_sp_wr does not affect status outputs");
        write_r2(16'h0000);
        reg_sp_val <= 16'h1234;
        reg_sp_wr <= 1'b1;
        @(posedge mclk);
        reg_sp_wr <= 1'b0;
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);
        check_status_flags(4'b0000);

        // =============================================
        // Test: pc_sw and pc_sw_wr do not affect status outputs
        // =============================================
        $display("Test: pc_sw does not affect status outputs");
        write_r2(16'h0000);
        // Trigger a PC call
        reg_pc_call <= 1'b1;
        @(posedge mclk);
        reg_pc_call <= 1'b0;
        check_gie(1'b0);
        check_cpuoff(1'b0);
        check_oscoff(1'b0);
        check_scg1(1'b0);
        check_status_flags(4'b0000);

        // All tests passed
        $display("PASS: [REQ_STATUS_OUTPUTS]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SOURCE_READ =====
// Testbench for REQ_SOURCE_READ
// Verifies that reg_src output correctly muxes registers r0-r15
// based on one-hot inst_src_in signal, with special handling for
// reg_sr_clr forcing selection of r2.

module tb_REQ_SOURCE_READ;
    reg __req_done = 1'b0;

    // DUT outputs
    wire            cpuoff;
    wire            gie;
    wire            oscoff;
    wire [15:0]     pc_sw;
    wire            pc_sw_wr;
    wire [15:0]     reg_dest;
    wire [15:0]     reg_src;
    wire            scg1;
    wire [3:0]      status;

    // DUT inputs
    reg  [3:0]      alu_stat;
    reg  [3:0]      alu_stat_wr;
    reg             inst_bw;
    reg  [15:0]     inst_dest;
    reg  [15:0]     inst_src;
    reg             mclk;
    reg  [15:0]     pc;
    reg             puc;
    reg  [15:0]     reg_dest_val;
    reg             reg_dest_wr;
    reg             reg_pc_call;
    reg  [15:0]     reg_sp_val;
    reg             reg_sp_wr;
    reg             reg_sr_wr;
    reg             reg_sr_clr;
    reg             reg_incr;

    // Expected register file model
    reg [15:0]      exp_r [0:15];  // expected values for r0-r15

    // Test control
    integer         test_idx;
    integer         i;
    reg [15:0]      expected_src;
    reg [15:0]      one_hot_sel;

    // Instantiate DUT
    omsp_register_file u_dut (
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
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Task: Initialize DUT and expected model
    task automatic init_all();
        begin
            mclk          = 0;
            puc           = 1;
            alu_stat      = 4'b0;
            alu_stat_wr   = 4'b0;
            inst_bw       = 0;
            inst_dest     = 16'b0;
            inst_src      = 16'b0;
            pc            = 16'h0000;
            reg_dest_val  = 16'b0;
            reg_dest_wr   = 0;
            reg_pc_call   = 0;
            reg_sp_val    = 16'b0;
            reg_sp_wr     = 0;
            reg_sr_wr     = 0;
            reg_sr_clr    = 0;
            reg_incr      = 0;

            // Apply reset
            repeat(2) @(posedge mclk);
            puc <= 0;
            repeat(2) @(posedge mclk);

            // Initialize expected model: all registers zero after reset
            for (i = 0; i < 16; i = i + 1) begin
                exp_r[i] = 16'h0000;
            end
        end
    endtask

    // Task: Write a value to a specific register through DUT operations
    // Uses reg_dest_wr with appropriate inst_dest one-hot encoding
    task automatic write_register(input [3:0] reg_num, input [15:0] value);
        begin
            inst_dest     <= (1 << reg_num);
            reg_dest_val  <= value;
            reg_dest_wr   <= 1;
            inst_bw       <= 0;  // word operation
            @(posedge mclk);
            reg_dest_wr   <= 0;
            inst_dest     <= 16'b0;
            @(posedge mclk);
            // Update expected model
            exp_r[reg_num] = value;
        end
    endtask

    // Task: Write to status register (r2) using reg_sr_wr
    task automatic write_status_register(input [15:0] value);
        begin
            inst_dest     <= 16'h0004;  // one-hot for r2
            reg_dest_val  <= value;
            reg_sr_wr     <= 1;
            inst_bw       <= 0;
            @(posedge mclk);
            reg_sr_wr     <= 0;
            inst_dest     <= 16'b0;
            @(posedge mclk);
            // Update expected model - status register write may modify only
            // certain bits based on alu_stat_wr, but for our test we write
            // full value with all alu_stat_wr bits set
            exp_r[2] = value;
        end
    endtask

    // Task: Write to stack pointer (r1) using reg_sp_wr
    task automatic write_sp_register(input [15:0] value);
        begin
            reg_sp_val <= value;
            reg_sp_wr  <= 1;
            @(posedge mclk);
            reg_sp_wr  <= 0;
            @(posedge mclk);
            exp_r[1] = value;
        end
    endtask

    // Task: Set PC value
    task automatic set_pc(input [15:0] value);
        begin
            pc <= value;
            @(posedge mclk);
            // r0 always reflects current pc
            exp_r[0] = value;
        end
    endtask

    // Task: Check reg_src output against expected value
    task automatic check_reg_src(input [15:0] expected, input string scenario);
        begin
            @(negedge mclk);  // sample away from clock edge
            if (reg_src !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: reg_src = 0x%04h, expected = 0x%04h",
                       scenario, reg_src, expected); end
            end
        end
    endtask

    // Task: Set up source selection and check output
    task automatic test_source_read(
        input [3:0]  reg_num,
        input        use_sr_clr,
        input string scenario_name
    );
        reg [15:0] local_expected;
        begin
            // Set up inst_src one-hot
            if (use_sr_clr) begin
                // When reg_sr_clr is asserted, inst_src_in forces selection of r2
                // regardless of inst_src value
                inst_src   <= 16'h0000;  // set to something other than r2
                reg_sr_clr <= 1;
                local_expected = exp_r[2];
            end else begin
                inst_src   <= (1 << reg_num);
                reg_sr_clr <= 0;
                local_expected = exp_r[reg_num];
            end

            @(negedge mclk);  // let combinational logic settle
            check_reg_src(local_expected, scenario_name);

            // Clear signals
            inst_src   <= 16'b0;
            reg_sr_clr <= 0;
            @(posedge mclk);
        end
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        init_all();

        $display("=== REQ_SOURCE_READ: Starting tests ===");

        // --------------------------------------------------------
        // First, initialize all registers with known unique values
        // --------------------------------------------------------

        // r0 is always pc; set pc to known value
        set_pc(16'hA000);

        // r1 (SP) via reg_sp_wr
        write_sp_register(16'h1111);

        // r2 (SR) via reg_sr_wr with alu_stat_wr set to update all status bits
        alu_stat_wr <= 4'b1111;
        write_status_register(16'h2222);
        alu_stat_wr <= 4'b0000;

        // r3 through r15 via reg_dest_wr
        write_register(3,  16'h3333);
        write_register(4,  16'h4444);
        write_register(5,  16'h5555);
        write_register(6,  16'h6666);
        write_register(7,  16'h7777);
        write_register(8,  16'h8888);
        write_register(9,  16'h9999);
        write_register(10, 16'hAAAA);
        write_register(11, 16'hBBBB);
        write_register(12, 16'hCCCC);
        write_register(13, 16'hDDDD);
        write_register(14, 16'hEEEE);
        write_register(15, 16'hFFFF);

        // --------------------------------------------------------
        // Test read_r0: r0 should reflect current pc value
        // --------------------------------------------------------
        test_source_read(0, 0, "read_r0");

        // Change pc and verify r0 tracks it
        set_pc(16'hBEEF);
        test_source_read(0, 0, "read_r0_after_pc_change");

        // --------------------------------------------------------
        // Test read_r1 through read_r15 (normal reads)
        // --------------------------------------------------------
        test_source_read(1,  0, "read_r1");
        test_source_read(2,  0, "read_r2");
        test_source_read(3,  0, "read_r3");
        test_source_read(4,  0, "read_r4");
        test_source_read(5,  0, "read_r5");
        test_source_read(6,  0, "read_r6");
        test_source_read(7,  0, "read_r7");
        test_source_read(8,  0, "read_r8");
        test_source_read(9,  0, "read_r9");
        test_source_read(10, 0, "read_r10");
        test_source_read(11, 0, "read_r11");
        test_source_read(12, 0, "read_r12");
        test_source_read(13, 0, "read_r13");
        test_source_read(14, 0, "read_r14");
        test_source_read(15, 0, "read_r15");

        // --------------------------------------------------------
        // Test read_with_sr_clr: reg_sr_clr forces selection of r2
        // --------------------------------------------------------
        // Set inst_src to various non-r2 values and verify r2 is selected
        test_source_read(0,  1, "read_with_sr_clr_inst_src_r0");
        test_source_read(5,  1, "read_with_sr_clr_inst_src_r5");
        test_source_read(15, 1, "read_with_sr_clr_inst_src_r15");

        // Change r2 value and verify sr_clr still selects updated r2
        alu_stat_wr <= 4'b1111;
        write_status_register(16'hCAFE);
        alu_stat_wr <= 4'b0000;
        test_source_read(7, 1, "read_with_sr_clr_updated_r2");

        // --------------------------------------------------------
        // Corner case: Verify that when reg_sr_clr is deasserted,
        // normal inst_src selection resumes
        // --------------------------------------------------------
        inst_src   <= (1 << 9);
        reg_sr_clr <= 0;
        @(negedge mclk);
        check_reg_src(exp_r[9], "sr_clr_deasserted_resumes_normal");
        inst_src   <= 16'b0;
        @(posedge mclk);

        // --------------------------------------------------------
        // Corner case: Multiple one-hot bits set in inst_src
        // (behavior is implementation-defined, but we verify
        //  that the output is deterministic and doesn't crash)
        // --------------------------------------------------------
        inst_src   <= 16'h0005;  // both r0 and r2 selected
        reg_sr_clr <= 0;
        @(negedge mclk);
        // Don't check exact value (implementation-defined), just ensure no X
        if (reg_src === 16'hxxxx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] multiple_one_hot: reg_src is X"); end
        end
        inst_src   <= 16'b0;
        @(posedge mclk);

        // --------------------------------------------------------
        // Corner case: No bits set in inst_src
        // --------------------------------------------------------
        inst_src   <= 16'h0000;
        reg_sr_clr <= 0;
        @(negedge mclk);
        if (reg_src === 16'hxxxx) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] no_bits_set: reg_src is X"); end
        end
        @(posedge mclk);

        // --------------------------------------------------------
        // Corner case: reg_sr_clr with no inst_src bits set
        // --------------------------------------------------------
        inst_src   <= 16'h0000;
        reg_sr_clr <= 1;
        @(negedge mclk);
        check_reg_src(exp_r[2], "sr_clr_no_inst_src_bits");
        inst_src   <= 16'b0;
        reg_sr_clr <= 0;
        @(posedge mclk);

        // --------------------------------------------------------
        // All tests passed
        // --------------------------------------------------------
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
        .reg_pc_call    (reg_pc_call),
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Expected register model
    logic [15:0] exp_regs [0:15];

    // Task to initialize DUT and model
    task automatic init();
        mclk = 0;
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        pc = 16'h0000;
        reg_dest_val = 16'b0;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'b0;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;

        // Apply reset
        @(posedge mclk);
        puc = 0;
        @(posedge mclk);

        // Initialize expected model: all registers zero after reset
        for (int i = 0; i < 16; i++) begin
            exp_regs[i] = 16'h0000;
        end
    endtask

    // Task to write a value to a specific register via DUT interface
    task automatic write_reg(int reg_idx, logic [15:0] value);
        // Set up one-hot destination
        inst_dest = 16'b0;
        inst_dest[reg_idx] = 1'b1;
        reg_dest_val = value;
        reg_dest_wr = 1;
        inst_bw = 0; // word operation

        @(posedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'b0;
        @(posedge mclk);

        // Update expected model
        exp_regs[reg_idx] = value;
    endtask

    // Task to write to status register (r2) via sr_wr
    task automatic write_sr(logic [15:0] value);
        inst_dest = 16'h0004; // r2 one-hot
        reg_dest_val = value;
        reg_dest_wr = 1;
        reg_sr_wr = 1;
        inst_bw = 0;

        @(posedge mclk);
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        inst_dest = 16'b0;
        @(posedge mclk);

        exp_regs[2] = value;
    endtask

    // Task to write to SP (r1) via sp_wr
    task automatic write_sp(logic [15:0] value);
        inst_dest = 16'h0002; // r1 one-hot
        reg_sp_val = value;
        reg_sp_wr = 1;
        inst_bw = 0;

        @(posedge mclk);
        reg_sp_wr = 0;
        inst_dest = 16'b0;
        @(posedge mclk);

        exp_regs[1] = value;
    endtask

    // Task to check reg_dest output against expected value
    task automatic check_dest(int reg_idx);
        logic [15:0] expected_val;
        // r0 always reflects current pc
        if (reg_idx == 0) begin
            expected_val = pc;
        end else begin
            expected_val = exp_regs[reg_idx];
        end

        // Set one-hot inst_dest
        inst_dest = 16'b0;
        inst_dest[reg_idx] = 1'b1;

        // Allow combinational propagation
        #1;

        if (reg_dest !== expected_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest for r%0d mismatch. Expected: 0x%04h, Got: 0x%04h",
                   reg_idx, expected_val, reg_dest); end
        end

        // Clear inst_dest
        inst_dest = 16'b0;
        #1;
    endtask

    // Main test sequence
    initial begin
        init();

        // Test r0: always reflects pc
        pc = 16'hA5A5;
        #1;
        check_dest(0);
        pc = 16'h1234;
        #1;
        check_dest(0);

        // Write known values to all registers r1-r15
        // r1 via sp_wr
        write_sp(16'h1111);
        // r2 via sr_wr
        write_sr(16'h2222);
        // r3-r15 via normal write
        for (int i = 3; i < 16; i++) begin
            write_reg(i, 16'h1000 + i);
        end

        // Now check all destinations
        check_dest(0);
        check_dest(1);
        check_dest(2);
        check_dest(3);
        check_dest(4);
        check_dest(5);
        check_dest(6);
        check_dest(7);
        check_dest(8);
        check_dest(9);
        check_dest(10);
        check_dest(11);
        check_dest(12);
        check_dest(13);
        check_dest(14);
        check_dest(15);

        // Additional corner: change pc and verify r0 tracks
        pc = 16'hDEAD;
        #1;
        check_dest(0);

        // Additional corner: write new values and re-check
        write_reg(5, 16'h5555);
        write_reg(10, 16'hAAAA);
        write_reg(15, 16'hFFFF);
        check_dest(5);
        check_dest(10);
        check_dest(15);

        // Verify that inst_dest=0 (no selection) does not cause false match
        // (reg_dest should be unknown or driven to some value, but we just ensure
        //  that our checks only run when one-hot is active)
        inst_dest = 16'b0;
        #1;
        // No check here, just ensuring no false positive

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

    // Task to check pc_sw and pc_sw_wr
    task automatic check_pc_switch(
        input string scenario,
        input logic [15:0] exp_pc_sw,
        input logic        exp_pc_sw_wr
    );
        if (pc_sw !== exp_pc_sw) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected 0x%04h, got 0x%04h",
                   scenario, exp_pc_sw, pc_sw); end
        end
        if (pc_sw_wr !== exp_pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %b, got %b",
                   scenario, exp_pc_sw_wr, pc_sw_wr); end
        end
    endtask

    // Task to perform a write to a register and verify pc_sw behavior
    task automatic test_pc_write(
        input string scenario,
        input logic        bw,
        input logic [15:0] dest_val,
        input logic        call_active
    );
        logic [15:0] expected_val;
        logic        exp_wr;

        // Calculate expected pc_sw value based on inst_bw
        if (bw) begin
            // Byte mode: only lower 8 bits, upper 8 bits zeroed
            expected_val = {8'b0, dest_val[7:0]};
        end else begin
            // Word mode: full 16 bits
            expected_val = dest_val;
        end

        // pc_sw_wr should be asserted when dest is r0 with write, or when reg_pc_call is active
        exp_wr = 1'b1;

        // Apply stimulus
        inst_bw         <= bw;
        inst_dest       <= 16'h0001;  // r0 (PC) is bit 0
        reg_dest_val    <= dest_val;
        reg_dest_wr     <= ~call_active;  // If call_active, use reg_pc_call instead
        reg_pc_call     <= call_active;
        @(posedge mclk);

        // Check outputs after the clock edge
        check_pc_switch(scenario, expected_val, exp_wr);

        // Deassert signals
        inst_dest       <= 16'b0;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b0;
        @(posedge mclk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        mclk = 1'b0;
        init_inputs();
        puc = 1'b1;

        // Apply reset
        apply_reset();

        // After reset, verify pc_sw and pc_sw_wr are deasserted
        check_pc_switch("after_reset", 16'h0000, 1'b0);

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
        check_pc_switch("non_pc_write", 16'h0000, 1'b0);
        inst_dest       <= 16'b0;
        reg_dest_wr     <= 1'b0;
        @(posedge mclk);

        // Test: pc_sw_wr should NOT be asserted when reg_dest_wr=0 and reg_pc_call=0
        inst_bw         <= 1'b0;
        inst_dest       <= 16'h0001;  // r0
        reg_dest_val    <= 16'hFFFF;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b0;
        @(posedge mclk);
        check_pc_switch("no_write_no_call", 16'h0000, 1'b0);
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

        // Test: pc_sw_wr deasserts after write cycle
        inst_bw         <= 1'b0;
        inst_dest       <= 16'h0001;
        reg_dest_val    <= 16'hDEAD;
        reg_dest_wr     <= 1'b1;
        reg_pc_call     <= 1'b0;
        @(posedge mclk);
        check_pc_switch("asserted_during_write", 16'hDEAD, 1'b1);
        inst_dest       <= 16'b0;
        reg_dest_wr     <= 1'b0;
        @(posedge mclk);
        check_pc_switch("deasserted_after_write", 16'h0000, 1'b0);

        // Test: pc_sw_wr deasserts after CALL cycle
        inst_bw         <= 1'b0;
        inst_dest       <= 16'h0001;
        reg_dest_val    <= 16'hBEEF;
        reg_dest_wr     <= 1'b0;
        reg_pc_call     <= 1'b1;
        @(posedge mclk);
        check_pc_switch("call_asserted", 16'hBEEF, 1'b1);
        reg_pc_call     <= 1'b0;
        @(posedge mclk);
        check_pc_switch("call_deasserted", 16'h0000, 1'b0);

        // All tests passed
        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_STACK_POINTER_WRITE u_REQ_STACK_POINTER_WRITE();
    tb_REQ_STATUS_OUTPUTS u_REQ_STATUS_OUTPUTS();
    tb_REQ_SOURCE_READ u_REQ_SOURCE_READ();
    tb_REQ_DESTINATION_READ u_REQ_DESTINATION_READ();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_STACK_POINTER_WRITE.__req_done && u_REQ_STATUS_OUTPUTS.__req_done && u_REQ_SOURCE_READ.__req_done && u_REQ_DESTINATION_READ.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
