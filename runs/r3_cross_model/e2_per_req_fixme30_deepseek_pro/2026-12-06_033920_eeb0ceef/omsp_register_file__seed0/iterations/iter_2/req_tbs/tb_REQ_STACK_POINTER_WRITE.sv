module tb_REQ_STACK_POINTER_WRITE;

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
    initial mclk = 1'b0;
    always #5 mclk = ~mclk;

    // Expected value tracking for r1 (stack pointer)
    logic [15:0] expected_r1;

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

    // Task to read r1 value via DUT output with proper settling time
    task automatic read_r1_via_src(output logic [15:0] val);
        // Set inst_src to select r1 (one-hot bit 1)
        inst_src <= 16'h0002;
        // Wait for combinational propagation through the DUT
        // Use a full clock cycle to ensure all paths have settled
        @(posedge mclk);
        #1; // Small additional margin after clock edge
        val = reg_src;
    endtask

    // Task to apply a clock cycle with given stimulus
    task automatic apply_cycle(
        input logic [15:0] sp_val,
        input logic        sp_wr,
        input logic        incr,
        input logic [15:0] dest_sel,
        input logic        dest_wr,
        input logic [15:0] dest_val,
        input logic [15:0] src_sel
    );
        reg_sp_val   <= sp_val;
        reg_sp_wr    <= sp_wr;
        reg_incr     <= incr;
        inst_dest    <= dest_sel;
        reg_dest_wr  <= dest_wr;
        reg_dest_val <= dest_val;
        inst_src     <= src_sel;
        @(posedge mclk);
    endtask

    // Task to check r1 value matches expected
    task automatic check_r1(input logic [15:0] expected, input string scenario);
        logic [15:0] actual;
        read_r1_via_src(actual);
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s: r1 mismatch. Expected 0x%04h, got 0x%04h",
                   scenario, expected, actual);
        end
    endtask

    // ============================================================
    // Test Scenarios
    // ============================================================
    initial begin
        // Initialize
        init_inputs();
        expected_r1 = 16'h0000;

        // Apply reset
        apply_reset();

        // After reset, r1 should be 0
        check_r1(16'h0000, "after_reset");

        // --------------------------------------------------------
        // Scenario: sp_write_active
        // Description: When reg_sp_wr is asserted, r1 is updated
        //              with reg_sp_val, with bit 0 masked to zero.
        // --------------------------------------------------------
        begin
            logic [15:0] test_val;
            test_val = 16'h1234;
            // Write to SP
            apply_cycle(test_val, 1'b1, 1'b0, 16'h0000, 1'b0, 16'h0000, 16'h0000);
            expected_r1 = test_val & 16'hFFFE; // bit 0 masked to zero
            check_r1(expected_r1, "sp_write_active_even");

            test_val = 16'hABCD;
            apply_cycle(test_val, 1'b1, 1'b0, 16'h0000, 1'b0, 16'h0000, 16'h0000);
            expected_r1 = test_val & 16'hFFFE;
            check_r1(expected_r1, "sp_write_active_even2");
        end

        // --------------------------------------------------------
        // Scenario: sp_write_odd_value
        // Description: When reg_sp_val has bit 0 set, the written
        //              value has bit 0 masked to zero.
        // --------------------------------------------------------
        begin
            logic [15:0] test_val_odd;
            test_val_odd = 16'h5555; // bit 0 = 1
            apply_cycle(test_val_odd, 1'b1, 1'b0, 16'h0000, 1'b0, 16'h0000, 16'h0000);
            expected_r1 = test_val_odd & 16'hFFFE; // 0x5554
            check_r1(expected_r1, "sp_write_odd_value_5555");

            test_val_odd = 16'h0001;
            apply_cycle(test_val_odd, 1'b1, 1'b0, 16'h0000, 1'b0, 16'h0000, 16'h0000);
            expected_r1 = 16'h0000; // 0x0001 & 0xFFFE = 0x0000
            check_r1(expected_r1, "sp_write_odd_value_0001");

            test_val_odd = 16'hFFFF;
            apply_cycle(test_val_odd, 1'b1, 1'b0, 16'h0000, 1'b0, 16'h0000, 16'h0000);
            expected_r1 = 16'hFFFE;
            check_r1(expected_r1, "sp_write_odd_value_FFFF");
        end

        // --------------------------------------------------------
        // Scenario: sp_write_with_increment
        // Description: SP write takes priority over increment
        //              operations. When both reg_sp_wr and reg_incr
        //              are asserted, r1 should be updated with
        //              reg_sp_val (bit 0 masked), not incremented.
        // --------------------------------------------------------
        begin
            logic [15:0] sp_val_before;
            logic [15:0] sp_write_val;

            // First, set r1 to a known value via SP write
            sp_val_before = 16'h1000;
            apply_cycle(sp_val_before, 1'b1, 1'b0, 16'h0000, 1'b0, 16'h0000, 16'h0000);
            expected_r1 = sp_val_before & 16'hFFFE;
            check_r1(expected_r1, "sp_write_with_increment_setup");

            // Now assert both reg_sp_wr and reg_incr with inst_src selecting r1
            sp_write_val = 16'h2000;
            apply_cycle(sp_write_val, 1'b1, 1'b1, 16'h0000, 1'b0, 16'h0000, 16'h0002); // src = r1
            expected_r1 = sp_write_val & 16'hFFFE; // SP write takes priority
            check_r1(expected_r1, "sp_write_with_increment_priority");

            // Verify increment did NOT happen: expected is sp_write_val masked, not sp_val_before + incr
            if (expected_r1 == (sp_val_before + 16'h0002)) begin
                $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] sp_write_with_increment: increment incorrectly took priority");
            end
        end

        // --------------------------------------------------------
        // Scenario: destination_write_priority
        // Description: Destination write (reg_dest_wr with inst_dest
        //              selecting r1) takes priority over SP write.
        //              All writes to r1 (the stack pointer) have
        //              bit 0 masked to zero, including destination
        //              writes.
        // --------------------------------------------------------
        begin
            logic [15:0] dest_write_val;
            logic [15:0] sp_val_attempt;
            logic [15:0] masked_dest_val;
            logic [15:0] masked_sp_val;

            // First, set r1 to a known value
            apply_cycle(16'h3000, 1'b1, 1'b0, 16'h0000, 1'b0, 16'h0000, 16'h0000);
            expected_r1 = 16'h3000;
            check_r1(expected_r1, "dest_write_priority_setup");

            // Now assert both reg_dest_wr (to r1) and reg_sp_wr
            dest_write_val = 16'hA5A5;
            sp_val_attempt  = 16'h5A5A;
            masked_dest_val = dest_write_val & 16'hFFFE; // 0xA5A4
            masked_sp_val   = sp_val_attempt & 16'hFFFE; // 0x5A5A

            apply_cycle(sp_val_attempt, 1'b1, 1'b0, 16'h0002, 1'b1, dest_write_val, 16'h0000);
            // Destination write takes priority, but bit 0 is still masked
            expected_r1 = masked_dest_val;
            check_r1(expected_r1, "dest_write_priority_over_sp_write");

            // Verify SP write did NOT happen: result should not equal masked SP value
            if (expected_r1 == masked_sp_val) begin
                $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] destination_write_priority: SP write incorrectly took priority over dest write");
            end
        end

        // --------------------------------------------------------
        // Additional: Verify SP write does not affect other registers
        // --------------------------------------------------------
        begin
            logic [15:0] r4_val;
            // Write to r4 via dest write
            apply_cycle(16'h0000, 1'b0, 1'b0, 16'h0010, 1'b1, 16'hCAFE, 16'h0000); // dest = r4
            // Now do SP write, check r4 unchanged
            apply_cycle(16'hBEEF, 1'b1, 1'b0, 16'h0000, 1'b0, 16'h0000, 16'h0000);
            expected_r1 = 16'hBEEE; // SP updated with bit 0 masked
            check_r1(expected_r1, "sp_write_r4_unchanged_sp_check");

            // Read r4 - set inst_src and wait for propagation
            inst_src <= 16'h0010; // r4
            @(posedge mclk);
            #1;
            r4_val = reg_src;
            if (r4_val !== 16'hCAFE) begin
                $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] SP write corrupted r4. Expected 0xCAFE, got 0x%04h", r4_val);
            end
        end

        // --------------------------------------------------------
        // Additional: Verify reset clears r1
        // --------------------------------------------------------
        begin
            apply_reset();
            expected_r1 = 16'h0000;
            check_r1(expected_r1, "reset_clears_r1");
        end

        // All tests passed
        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        $finish;
    end

endmodule
