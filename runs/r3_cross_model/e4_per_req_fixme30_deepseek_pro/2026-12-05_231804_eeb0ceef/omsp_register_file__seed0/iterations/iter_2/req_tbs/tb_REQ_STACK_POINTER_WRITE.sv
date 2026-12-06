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
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Expected value tracking for r1 (stack pointer)
    logic [15:0] expected_r1;

    // Helper: mask bit 0 to zero (stack pointer word alignment)
    function automatic logic [15:0] sp_mask(input logic [15:0] val);
        return {val[15:1], 1'b0};
    endfunction

    // Task to apply reset
    task automatic apply_reset;
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        @(posedge mclk);
        expected_r1 = 16'h0000;
    endtask

    // Task to initialize all inputs to inactive state
    task automatic init_inputs;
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

    // Task to read r1 value via reg_src port
    task automatic read_r1_via_src(output logic [15:0] val);
        inst_src <= 16'h0002; // one-hot for r1 (bit 1)
        #1;
        val = reg_src;
        inst_src <= 16'h0000;
        #1;
    endtask

    // Task to read r1 value via reg_dest port
    task automatic read_r1_via_dest(output logic [15:0] val);
        inst_dest <= 16'h0002; // one-hot for r1 (bit 1)
        #1;
        val = reg_dest;
        inst_dest <= 16'h0000;
        #1;
    endtask

    // Task to perform a clock cycle with given inputs
    task automatic do_cycle(
        input logic [15:0] in_inst_dest,
        input logic [15:0] in_inst_src,
        input logic        in_reg_dest_wr,
        input logic        in_reg_sp_wr,
        input logic        in_reg_incr,
        input logic [15:0] in_reg_dest_val,
        input logic [15:0] in_reg_sp_val,
        input logic        in_inst_bw
    );
        inst_dest    <= in_inst_dest;
        inst_src     <= in_inst_src;
        reg_dest_wr  <= in_reg_dest_wr;
        reg_sp_wr    <= in_reg_sp_wr;
        reg_incr     <= in_reg_incr;
        reg_dest_val <= in_reg_dest_val;
        reg_sp_val   <= in_reg_sp_val;
        inst_bw      <= in_inst_bw;
        @(posedge mclk);
        inst_dest    <= 16'h0000;
        inst_src     <= 16'h0000;
        reg_dest_wr  <= 1'b0;
        reg_sp_wr    <= 1'b0;
        reg_incr     <= 1'b0;
        reg_dest_val <= 16'h0000;
        reg_sp_val   <= 16'h0000;
        inst_bw      <= 1'b0;
    endtask

    // Task to check r1 value matches expected
    task automatic check_r1(input string scenario);
        logic [15:0] actual_val;
        read_r1_via_src(actual_val);
        if (actual_val !== expected_r1) begin
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s: r1 mismatch. Expected 0x%04h, got 0x%04h",
                   scenario, expected_r1, actual_val);
        end
    endtask

    // ============================================================
    // Test Scenarios
    // ============================================================

    initial begin
        mclk = 1'b0;
        init_inputs();
        apply_reset();

        // Verify r1 is 0 after reset
        check_r1("after_reset");

        // --------------------------------------------------------
        // Scenario: sp_write_active
        // Description: When reg_sp_wr is asserted, r1 is updated with
        // reg_sp_val with bit 0 masked to zero.
        // --------------------------------------------------------
        begin
            logic [15:0] test_val;
            logic [15:0] expected_val;

            // Test with even value
            test_val = 16'h1234;
            expected_val = sp_mask(test_val);
            do_cycle(
                16'h0000,  // inst_dest (none)
                16'h0000,  // inst_src (none)
                1'b0,      // reg_dest_wr
                1'b1,      // reg_sp_wr
                1'b0,      // reg_incr
                16'h0000,  // reg_dest_val
                test_val,  // reg_sp_val
                1'b0       // inst_bw
            );
            expected_r1 = expected_val;
            check_r1("sp_write_active_even");

            // Test with odd value - bit 0 should be masked to 0
            test_val = 16'hABCD;
            expected_val = sp_mask(test_val);
            do_cycle(
                16'h0000,
                16'h0000,
                1'b0,
                1'b1,
                1'b0,
                16'h0000,
                test_val,
                1'b0
            );
            expected_r1 = expected_val;
            check_r1("sp_write_active_odd");

            // Test with value 0xFFFF -> should become 0xFFFE
            test_val = 16'hFFFF;
            expected_val = sp_mask(test_val);
            do_cycle(
                16'h0000,
                16'h0000,
                1'b0,
                1'b1,
                1'b0,
                16'h0000,
                test_val,
                1'b0
            );
            expected_r1 = expected_val;
            check_r1("sp_write_active_all_ones");

            // Test with value 0x0001 -> should become 0x0000
            test_val = 16'h0001;
            expected_val = sp_mask(test_val);
            do_cycle(
                16'h0000,
                16'h0000,
                1'b0,
                1'b1,
                1'b0,
                16'h0000,
                test_val,
                1'b0
            );
            expected_r1 = expected_val;
            check_r1("sp_write_active_lsb_only");
        end

        // --------------------------------------------------------
        // Scenario: sp_write_odd_value
        // Description: Specifically verify that odd values have bit 0
        // masked to zero when written via reg_sp_wr.
        // --------------------------------------------------------
        begin
            logic [15:0] test_val;
            logic [15:0] exp_val;
            integer i;

            for (i = 0; i < 4; i++) begin
                case (i)
                    0: begin test_val = 16'h0003; exp_val = sp_mask(test_val); end
                    1: begin test_val = 16'h5555; exp_val = sp_mask(test_val); end
                    2: begin test_val = 16'hAAAA; exp_val = sp_mask(test_val); end
                    3: begin test_val = 16'h0001; exp_val = sp_mask(test_val); end
                endcase
                do_cycle(
                    16'h0000,
                    16'h0000,
                    1'b0,
                    1'b1,
                    1'b0,
                    16'h0000,
                    test_val,
                    1'b0
                );
                expected_r1 = exp_val;
                check_r1($sformatf("sp_write_odd_value_%0d", i));
            end
        end

        // --------------------------------------------------------
        // Scenario: sp_write_with_increment
        // Description: When both reg_sp_wr and reg_incr are asserted,
        // the stack pointer write takes priority over increment.
        // --------------------------------------------------------
        begin
            logic [15:0] sp_val;
            logic [15:0] expected_val;

            // First set r1 to a known value via sp write
            sp_val = 16'h1000;
            expected_val = sp_mask(sp_val);
            do_cycle(
                16'h0000,
                16'h0000,
                1'b0,
                1'b1,
                1'b0,
                16'h0000,
                sp_val,
                1'b0
            );
            expected_r1 = expected_val;
            check_r1("sp_write_with_increment_initial");

            // Now assert both reg_sp_wr and reg_incr with inst_src pointing to r1
            // reg_sp_wr should take priority, so r1 gets reg_sp_val (bit 0 masked)
            sp_val = 16'h2000;
            expected_val = sp_mask(sp_val);
            do_cycle(
                16'h0000,
                16'h0002,  // inst_src = r1
                1'b0,
                1'b1,      // reg_sp_wr
                1'b1,      // reg_incr
                16'h0000,
                sp_val,
                1'b0       // inst_bw = 0 (word, incr by 2)
            );
            expected_r1 = expected_val;
            check_r1("sp_write_with_increment_priority");

            // Test with odd sp_val to verify masking still applies
            sp_val = 16'h3001;
            expected_val = sp_mask(sp_val);
            do_cycle(
                16'h0000,
                16'h0002,
                1'b0,
                1'b1,
                1'b1,
                16'h0000,
                sp_val,
                1'b1       // inst_bw = 1 (byte, incr by 1)
            );
            expected_r1 = expected_val;
            check_r1("sp_write_with_increment_odd_priority");
        end

        // --------------------------------------------------------
        // Scenario: destination_write_priority
        // Description: Destination write (reg_dest_wr with inst_dest
        // pointing to r1) takes priority over reg_sp_wr.
        // The stack pointer r1 always enforces word alignment (bit 0
        // masked to zero) on all writes, including destination writes.
        // --------------------------------------------------------
        begin
            logic [15:0] dest_val;
            logic [15:0] sp_val;
            logic [15:0] expected_val;

            // Set r1 to known value first
            sp_val = 16'h4000;
            expected_val = sp_mask(sp_val);
            do_cycle(
                16'h0000,
                16'h0000,
                1'b0,
                1'b1,
                1'b0,
                16'h0000,
                sp_val,
                1'b0
            );
            expected_r1 = expected_val;
            check_r1("destination_write_priority_initial");

            // Assert both reg_dest_wr (to r1) and reg_sp_wr
            // Destination write wins, but r1 still enforces bit 0 masking
            dest_val = 16'hCAFE;
            sp_val   = 16'hBEEF; // this should be ignored
            expected_val = sp_mask(dest_val);
            do_cycle(
                16'h0002,  // inst_dest = r1
                16'h0000,
                1'b1,      // reg_dest_wr
                1'b1,      // reg_sp_wr (overridden by dest write)
                1'b0,
                dest_val,
                sp_val,
                1'b0
            );
            expected_r1 = expected_val;
            check_r1("destination_write_priority_over_sp");

            // Test with odd dest_val - r1 masks bit 0 even on dest writes
            dest_val = 16'hCAFF;
            sp_val   = 16'h0000;
            expected_val = sp_mask(dest_val);
            do_cycle(
                16'h0002,
                16'h0000,
                1'b1,
                1'b1,
                1'b0,
                dest_val,
                sp_val,
                1'b0
            );
            expected_r1 = expected_val;
            check_r1("destination_write_priority_odd_dest");

            // Test with dest_val = 0x0001 -> r1 should get 0x0000
            dest_val = 16'h0001;
            sp_val   = 16'hFFFF;
            expected_val = sp_mask(dest_val);
            do_cycle(
                16'h0002,
                16'h0000,
                1'b1,
                1'b1,
                1'b0,
                dest_val,
                sp_val,
                1'b0
            );
            expected_r1 = expected_val;
            check_r1("destination_write_priority_odd_dest_lsb");
        end

        // --------------------------------------------------------
        // Additional: Verify reg_sp_wr does not affect other registers
        // --------------------------------------------------------
        begin
            logic [15:0] r0_val;
            logic [15:0] r2_val;

            // Set pc to known value (r0 reflects pc)
            pc <= 16'hDEAD;
            #1;
            inst_src <= 16'h0001; // r0
            #1;
            r0_val = reg_src;
            inst_src <= 16'h0000;
            #1;

            // Read r2 (status register)
            inst_src <= 16'h0004; // r2
            #1;
            r2_val = reg_src;
            inst_src <= 16'h0000;
            #1;

            // Perform sp write
            do_cycle(
                16'h0000,
                16'h0000,
                1'b0,
                1'b1,
                1'b0,
                16'h0000,
                16'h5555,
                1'b0
            );
            expected_r1 = sp_mask(16'h5555);

            // Verify r0 unchanged (still reflects pc)
            inst_src <= 16'h0001;
            #1;
            if (reg_src !== 16'hDEAD) begin
                $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] r0 changed unexpectedly during sp write");
            end
            inst_src <= 16'h0000;
            #1;

            // Verify r2 unchanged
            inst_src <= 16'h0004;
            #1;
            if (reg_src !== r2_val) begin
                $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] r2 changed unexpectedly during sp write");
            end
            inst_src <= 16'h0000;
            #1;

            check_r1("sp_write_other_regs_unchanged");
        end

        // --------------------------------------------------------
        // Additional: Verify reset clears r1
        // --------------------------------------------------------
        begin
            // Set r1 to non-zero via sp write
            do_cycle(
                16'h0000,
                16'h0000,
                1'b0,
                1'b1,
                1'b0,
                16'h0000,
                16'h1234,
                1'b0
            );
            expected_r1 = sp_mask(16'h1234);
            check_r1("pre_reset_check");

            // Apply reset
            apply_reset();
            check_r1("post_reset_check");
        end

        // --------------------------------------------------------
        // Additional: Verify increment alone works on r1
        // --------------------------------------------------------
        begin
            // Set r1 to known value via sp write
            do_cycle(
                16'h0000,
                16'h0000,
                1'b0,
                1'b1,
                1'b0,
                16'h0000,
                16'h1000,
                1'b0
            );
            expected_r1 = sp_mask(16'h1000);
            check_r1("incr_alone_initial");

            // Increment r1 by 2 (word mode)
            do_cycle(
                16'h0000,
                16'h0002,  // inst_src = r1
                1'b0,
                1'b0,
                1'b1,      // reg_incr
                16'h0000,
                16'h0000,
                1'b0       // inst_bw = 0 -> incr by 2
            );
            expected_r1 = 16'h1002;
            check_r1("incr_alone_word");

            // Increment r1 by 1 (byte mode)
            do_cycle(
                16'h0000,
                16'h0002,
                1'b0,
                1'b0,
                1'b1,
                16'h0000,
                16'h0000,
                1'b1       // inst_bw = 1 -> incr by 1
            );
            expected_r1 = 16'h1003;
            check_r1("incr_alone_byte");
        end

        // --------------------------------------------------------
        // Additional: Verify sp write with inst_bw does not affect
        // the masking behavior (bit 0 always masked)
        // --------------------------------------------------------
        begin
            do_cycle(
                16'h0000,
                16'h0000,
                1'b0,
                1'b1,
                1'b0,
                16'h0000,
                16'hABCD,
                1'b1       // inst_bw = 1
            );
            expected_r1 = sp_mask(16'hABCD);
            check_r1("sp_write_with_inst_bw");
        end

        // --------------------------------------------------------
        // Additional: Verify destination write to r1 with inst_bw=1
        // still enforces bit 0 masking on r1
        // --------------------------------------------------------
        begin
            do_cycle(
                16'h0002,  // inst_dest = r1
                16'h0000,
                1'b1,      // reg_dest_wr
                1'b0,
                1'b0,
                16'hABCD,  // odd value
                16'h0000,
                1'b1       // inst_bw = 1 (byte operation)
            );
            expected_r1 = sp_mask(16'hABCD);
            check_r1("dest_write_r1_byte_odd_masked");
        end

        // All tests passed
        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        $finish;
    end

endmodule
