module tb_REQ_REQUEST_STATE_TRANSITIONS;

    // DUT interface signals
    reg         clk;
    reg         rst;
    reg  [7:0]  addr0_i, addr1_i, addr2_i;
    reg  [7:0]  data0_i, data1_i, data2_i;
    reg         stb0_i, stb1_i, stb2_i;
    reg         we0_i,  we1_i,  we2_i;
    reg         req0,   req1,   req2;
    wire        gnt0,   gnt1,   gnt2;
    wire [7:0]  addr_o;
    wire [7:0]  data_o;
    wire        stb_o;
    wire        we_o;

    // DUT instantiation
    wishboneArb dut (
        .clk     (clk),
        .rst     (rst),
        .addr0_i (addr0_i),
        .data0_i (data0_i),
        .stb0_i  (stb0_i),
        .we0_i   (we0_i),
        .req0    (req0),
        .gnt0    (gnt0),
        .addr1_i (addr1_i),
        .data1_i (data1_i),
        .stb1_i  (stb1_i),
        .we1_i   (we1_i),
        .req1    (req1),
        .gnt1    (gnt1),
        .addr2_i (addr2_i),
        .data2_i (data2_i),
        .stb2_i  (stb2_i),
        .we2_i   (we2_i),
        .req2    (req2),
        .gnt2    (gnt2),
        .addr_o  (addr_o),
        .data_o  (data_o),
        .stb_o   (stb_o),
        .we_o    (we_o)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Test context tracking
    reg [8*20:1] test_context;

    // Expected grant values for checking
    reg exp_gnt0, exp_gnt1, exp_gnt2;

    // Task to apply reset
    task apply_reset;
        begin
            rst = 1'b1;
            req0 = 1'b0;
            req1 = 1'b0;
            req2 = 1'b0;
            addr0_i = 8'h00;
            data0_i = 8'h00;
            stb0_i  = 1'b0;
            we0_i   = 1'b0;
            addr1_i = 8'h00;
            data1_i = 8'h00;
            stb1_i  = 1'b0;
            we1_i   = 1'b0;
            addr2_i = 8'h00;
            data2_i = 8'h00;
            stb2_i  = 1'b0;
            we2_i   = 1'b0;
            @(posedge clk);
            rst = 1'b0;
            @(posedge clk);
        end
    endtask

    // Task to wait for N clock cycles
    task wait_cycles;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge clk);
            end
        end
    endtask

    // Task to check grant outputs against expected values
    task check_grants;
        begin
            if (gnt0 !== exp_gnt0) begin
                $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %0s: gnt0 expected %b, got %b", test_context, exp_gnt0, gnt0);
            end
            if (gnt1 !== exp_gnt1) begin
                $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %0s: gnt1 expected %b, got %b", test_context, exp_gnt1, gnt1);
            end
            if (gnt2 !== exp_gnt2) begin
                $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %0s: gnt2 expected %b, got %b", test_context, exp_gnt2, gnt2);
            end
        end
    endtask

    // Task to check that at most one grant is asserted
    task check_onehot_grants;
        integer sum;
        begin
            sum = gnt0 + gnt1 + gnt2;
            if (sum > 1) begin
                $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %0s: Multiple grants asserted (gnt0=%b, gnt1=%b, gnt2=%b)", test_context, gnt0, gnt1, gnt2);
            end
        end
    endtask

    // Task to set master inputs
    task set_master_inputs;
        input [7:0] a0, d0, a1, d1, a2, d2;
        input s0, w0, s1, w1, s2, w2;
        input r0, r1, r2;
        begin
            addr0_i = a0;
            data0_i = d0;
            stb0_i  = s0;
            we0_i   = w0;
            req0    = r0;
            addr1_i = a1;
            data1_i = d1;
            stb1_i  = s1;
            we1_i   = w1;
            req1    = r1;
            addr2_i = a2;
            data2_i = d2;
            stb2_i  = s2;
            we2_i   = w2;
            req2    = r2;
        end
    endtask

    // ========================================================================
    // Test: req0_active_in_req0
    // ========================================================================
    task test_req0_active_in_req0;
        begin
            test_context = "req0_active_in_req0";
            $display("Running: %0s", test_context);
            apply_reset();

            // After reset, state should be REQ_0, no grants
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();

            // Assert req0
            set_master_inputs(
                8'hAA, 8'hBB, 8'h00, 8'h00, 8'h00, 8'h00,
                1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b1, 1'b0, 1'b0
            );
            @(posedge clk);
            // Should now be in GNT_0
            exp_gnt0 = 1'b1; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();
            check_onehot_grants();

            // Deassert req0 to leave grant state
            req0 = 1'b0;
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();
        end
    endtask

    // ========================================================================
    // Test: req0_inactive_in_req0
    // ========================================================================
    task test_req0_inactive_in_req0;
        begin
            test_context = "req0_inactive_in_req0";
            $display("Running: %0s", test_context);
            apply_reset();

            // After reset, state is REQ_0, no grants
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();

            // Keep req0 low, wait one cycle -> should move to REQ_1
            set_master_inputs(
                8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0
            );
            @(posedge clk);
            // Still no grants, state should be REQ_1
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();

            // Now assert req1 to confirm we are in REQ_1
            req1 = 1'b1;
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b1; exp_gnt2 = 1'b0;
            check_grants();
            check_onehot_grants();

            // Cleanup
            req1 = 1'b0;
            @(posedge clk);
        end
    endtask

    // ========================================================================
    // Test: req1_active_in_req1
    // ========================================================================
    task test_req1_active_in_req1;
        begin
            test_context = "req1_active_in_req1";
            $display("Running: %0s", test_context);
            apply_reset();

            // Move to REQ_1 by keeping req0 low
            set_master_inputs(
                8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0
            );
            @(posedge clk); // REQ_0 -> REQ_1

            // Assert req1
            req1 = 1'b1;
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b1; exp_gnt2 = 1'b0;
            check_grants();
            check_onehot_grants();

            // Deassert req1
            req1 = 1'b0;
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();
        end
    endtask

    // ========================================================================
    // Test: req1_inactive_in_req1
    // ========================================================================
    task test_req1_inactive_in_req1;
        begin
            test_context = "req1_inactive_in_req1";
            $display("Running: %0s", test_context);
            apply_reset();

            // Move to REQ_1
            set_master_inputs(
                8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0
            );
            @(posedge clk); // REQ_0 -> REQ_1

            // Keep req1 low, wait one cycle -> should move to REQ_2
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();

            // Assert req2 to confirm we are in REQ_2
            req2 = 1'b1;
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b1;
            check_grants();
            check_onehot_grants();

            // Cleanup
            req2 = 1'b0;
            @(posedge clk);
        end
    endtask

    // ========================================================================
    // Test: req2_active_in_req2
    // ========================================================================
    task test_req2_active_in_req2;
        begin
            test_context = "req2_active_in_req2";
            $display("Running: %0s", test_context);
            apply_reset();

            // Move to REQ_2 by cycling through REQ_0 and REQ_1 with no requests
            set_master_inputs(
                8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0
            );
            @(posedge clk); // REQ_0 -> REQ_1
            @(posedge clk); // REQ_1 -> REQ_2

            // Assert req2
            req2 = 1'b1;
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b1;
            check_grants();
            check_onehot_grants();

            // Deassert req2
            req2 = 1'b0;
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();
        end
    endtask

    // ========================================================================
    // Test: req2_inactive_in_req2
    // ========================================================================
    task test_req2_inactive_in_req2;
        begin
            test_context = "req2_inactive_in_req2";
            $display("Running: %0s", test_context);
            apply_reset();

            // Move to REQ_2
            set_master_inputs(
                8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0
            );
            @(posedge clk); // REQ_0 -> REQ_1
            @(posedge clk); // REQ_1 -> REQ_2

            // Keep req2 low, wait one cycle -> should move to REQ_0
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();

            // Assert req0 to confirm we are in REQ_0
            req0 = 1'b1;
            @(posedge clk);
            exp_gnt0 = 1'b1; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();
            check_onehot_grants();

            // Cleanup
            req0 = 1'b0;
            @(posedge clk);
        end
    endtask

    // ========================================================================
    // Test: all_masters_requesting
    // ========================================================================
    task test_all_masters_requesting;
        begin
            test_context = "all_masters_requesting";
            $display("Running: %0s", test_context);
            apply_reset();

            // Assert all requests
            set_master_inputs(
                8'hA0, 8'hD0, 8'hA1, 8'hD1, 8'hA2, 8'hD2,
                1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
                1'b1, 1'b1, 1'b1
            );
            @(posedge clk);
            // Master 0 should be granted (highest priority)
            exp_gnt0 = 1'b1; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();
            check_onehot_grants();

            // Deassert req0 to release grant
            req0 = 1'b0;
            @(posedge clk);
            // Now master 1 should be granted
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b1; exp_gnt2 = 1'b0;
            check_grants();
            check_onehot_grants();

            // Deassert req1
            req1 = 1'b0;
            @(posedge clk);
            // Now master 2 should be granted
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b1;
            check_grants();
            check_onehot_grants();

            // Deassert req2
            req2 = 1'b0;
            @(posedge clk);
            exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
            check_grants();
        end
    endtask

    // ========================================================================
    // Test: no_master_requesting
    // ========================================================================
    task test_no_master_requesting;
        integer i;
        begin
            test_context = "no_master_requesting";
            $display("Running: %0s", test_context);
            apply_reset();

            // No requests
            set_master_inputs(
                8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
                1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
                1'b0, 1'b0, 1'b0
            );

            // Cycle through several states, verify no grants ever asserted
            for (i = 0; i < 10; i = i + 1) begin
                @(posedge clk);
                exp_gnt0 = 1'b0; exp_gnt1 = 1'b0; exp_gnt2 = 1'b0;
                check_grants();
            end
        end
    endtask

    // ========================================================================
    // Main test sequence
    // ========================================================================
    initial begin
        clk = 1'b0;
        rst = 1'b0;
        // Initialize all inputs
        addr0_i = 8'h00;
        data0_i = 8'h00;
        stb0_i  = 1'b0;
        we0_i   = 1'b0;
        req0    = 1'b0;
        addr1_i = 8'h00;
        data1_i = 8'h00;
        stb1_i  = 1'b0;
        we1_i   = 1'b0;
        req1    = 1'b0;
        addr2_i = 8'h00;
        data2_i = 8'h00;
        stb2_i  = 1'b0;
        we2_i   = 1'b0;
        req2    = 1'b0;

        // Wait a few cycles before starting
        wait_cycles(2);

        // Run all tests
        test_req0_active_in_req0();
        test_req0_inactive_in_req0();
        test_req1_active_in_req1();
        test_req1_inactive_in_req1();
        test_req2_active_in_req2();
        test_req2_inactive_in_req2();
        test_all_masters_requesting();
        test_no_master_requesting();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
