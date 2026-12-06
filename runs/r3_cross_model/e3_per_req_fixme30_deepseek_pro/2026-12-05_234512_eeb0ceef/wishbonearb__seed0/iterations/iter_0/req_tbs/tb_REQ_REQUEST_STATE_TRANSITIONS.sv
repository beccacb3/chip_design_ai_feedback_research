module tb_REQ_REQUEST_STATE_TRANSITIONS;

    // DUT interface signals
    logic        clk;
    logic        rst;
    logic [7:0]  addr0_i, addr1_i, addr2_i;
    logic [7:0]  data0_i, data1_i, data2_i;
    logic        stb0_i, stb1_i, stb2_i;
    logic        we0_i,  we1_i,  we2_i;
    logic        req0,   req1,   req2;
    logic        gnt0,   gnt1,   gnt2;
    logic [7:0]  addr_o;
    logic [7:0]  data_o;
    logic        stb_o;
    logic        we_o;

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

    // State encoding (derived from specification)
    typedef enum logic [2:0] {
        REQ_0 = 3'b000,
        REQ_1 = 3'b001,
        REQ_2 = 3'b010,
        GNT_0 = 3'b011,
        GNT_1 = 3'b100,
        GNT_2 = 3'b101
    } arb_state_t;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        req0 <= 1'b0;
        req1 <= 1'b0;
        req2 <= 1'b0;
        addr0_i <= 8'h00;
        data0_i <= 8'h00;
        stb0_i  <= 1'b0;
        we0_i   <= 1'b0;
        addr1_i <= 8'h00;
        data1_i <= 8'h00;
        stb1_i  <= 1'b0;
        we1_i   <= 1'b0;
        addr2_i <= 8'h00;
        data2_i <= 8'h00;
        stb2_i  <= 1'b0;
        we2_i   <= 1'b0;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to check grant outputs
    task automatic check_grants(
        input logic exp_gnt0,
        input logic exp_gnt1,
        input logic exp_gnt2,
        input string context
    );
        if (gnt0 !== exp_gnt0) begin
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: gnt0 expected %b, got %b", context, exp_gnt0, gnt0);
        end
        if (gnt1 !== exp_gnt1) begin
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: gnt1 expected %b, got %b", context, exp_gnt1, gnt1);
        end
        if (gnt2 !== exp_gnt2) begin
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: gnt2 expected %b, got %b", context, exp_gnt2, gnt2);
        end
    endtask

    // Task to check that exactly one grant is asserted
    task automatic check_onehot_grants(input string context);
        int sum;
        sum = gnt0 + gnt1 + gnt2;
        if (sum > 1) begin
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: Multiple grants asserted (gnt0=%b, gnt1=%b, gnt2=%b)", context, gnt0, gnt1, gnt2);
        end
    endtask

    // Task to set master inputs
    task automatic set_master_inputs(
        input logic [7:0] a0, d0, a1, d1, a2, d2,
        input logic s0, w0, s1, w1, s2, w2,
        input logic r0, r1, r2
    );
        addr0_i <= a0;
        data0_i <= d0;
        stb0_i  <= s0;
        we0_i   <= w0;
        req0    <= r0;
        addr1_i <= a1;
        data1_i <= d1;
        stb1_i  <= s1;
        we1_i   <= w1;
        req1    <= r1;
        addr2_i <= a2;
        data2_i <= d2;
        stb2_i  <= s2;
        we2_i   <= w2;
        req2    <= r2;
    endtask

    // ========================================================================
    // Test: req0_active_in_req0
    // Description: In REQ_0 state, if req0 is asserted, arbiter transitions to GNT_0.
    // ========================================================================
    task automatic test_req0_active_in_req0();
        string ctx = "req0_active_in_req0";
        $display("Running: %s", ctx);
        apply_reset();
        // After reset, state should be REQ_0, no grants
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_after_reset"});

        // Assert req0
        set_master_inputs(
            8'hAA, 8'hBB, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b1, 1'b0, 1'b0
        );
        @(posedge clk);
        // Should now be in GNT_0
        check_grants(1'b1, 1'b0, 1'b0, {ctx, "_gnt0_asserted"});
        check_onehot_grants(ctx);

        // Deassert req0 to leave grant state
        req0 <= 1'b0;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_gnt0_deasserted"});
    endtask

    // ========================================================================
    // Test: req0_inactive_in_req0
    // Description: In REQ_0 state, if req0 is not asserted, arbiter moves to REQ_1.
    // ========================================================================
    task automatic test_req0_inactive_in_req0();
        string ctx = "req0_inactive_in_req0";
        $display("Running: %s", ctx);
        apply_reset();
        // After reset, state is REQ_0, no grants
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_after_reset"});

        // Keep req0 low, wait one cycle -> should move to REQ_1
        set_master_inputs(
            8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0
        );
        @(posedge clk);
        // Still no grants, state should be REQ_1
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_moved_to_req1"});

        // Now assert req1 to confirm we are in REQ_1
        req1 <= 1'b1;
        @(posedge clk);
        check_grants(1'b0, 1'b1, 1'b0, {ctx, "_gnt1_asserted"});
        check_onehot_grants(ctx);

        // Cleanup
        req1 <= 1'b0;
        @(posedge clk);
    endtask

    // ========================================================================
    // Test: req1_active_in_req1
    // Description: In REQ_1 state, if req1 is asserted, arbiter transitions to GNT_1.
    // ========================================================================
    task automatic test_req1_active_in_req1();
        string ctx = "req1_active_in_req1";
        $display("Running: %s", ctx);
        apply_reset();
        // Move to REQ_1 by keeping req0 low
        set_master_inputs(
            8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0
        );
        @(posedge clk); // REQ_0 -> REQ_1

        // Assert req1
        req1 <= 1'b1;
        @(posedge clk);
        check_grants(1'b0, 1'b1, 1'b0, {ctx, "_gnt1_asserted"});
        check_onehot_grants(ctx);

        // Deassert req1
        req1 <= 1'b0;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_gnt1_deasserted"});
    endtask

    // ========================================================================
    // Test: req1_inactive_in_req1
    // Description: In REQ_1 state, if req1 is not asserted, arbiter moves to REQ_2.
    // ========================================================================
    task automatic test_req1_inactive_in_req1();
        string ctx = "req1_inactive_in_req1";
        $display("Running: %s", ctx);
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
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_moved_to_req2"});

        // Assert req2 to confirm we are in REQ_2
        req2 <= 1'b1;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b1, {ctx, "_gnt2_asserted"});
        check_onehot_grants(ctx);

        // Cleanup
        req2 <= 1'b0;
        @(posedge clk);
    endtask

    // ========================================================================
    // Test: req2_active_in_req2
    // Description: In REQ_2 state, if req2 is asserted, arbiter transitions to GNT_2.
    // ========================================================================
    task automatic test_req2_active_in_req2();
        string ctx = "req2_active_in_req2";
        $display("Running: %s", ctx);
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
        req2 <= 1'b1;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b1, {ctx, "_gnt2_asserted"});
        check_onehot_grants(ctx);

        // Deassert req2
        req2 <= 1'b0;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_gnt2_deasserted"});
    endtask

    // ========================================================================
    // Test: req2_inactive_in_req2
    // Description: In REQ_2 state, if req2 is not asserted, arbiter moves to REQ_0.
    // ========================================================================
    task automatic test_req2_inactive_in_req2();
        string ctx = "req2_inactive_in_req2";
        $display("Running: %s", ctx);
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
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_moved_to_req0"});

        // Assert req0 to confirm we are in REQ_0
        req0 <= 1'b1;
        @(posedge clk);
        check_grants(1'b1, 1'b0, 1'b0, {ctx, "_gnt0_asserted"});
        check_onehot_grants(ctx);

        // Cleanup
        req0 <= 1'b0;
        @(posedge clk);
    endtask

    // ========================================================================
    // Test: all_masters_requesting
    // Description: When all masters request simultaneously, highest priority
    //              (master 0) should be granted first, then master 1, then master 2.
    // ========================================================================
    task automatic test_all_masters_requesting();
        string ctx = "all_masters_requesting";
        $display("Running: %s", ctx);
        apply_reset();

        // Assert all requests
        set_master_inputs(
            8'hA0, 8'hD0, 8'hA1, 8'hD1, 8'hA2, 8'hD2,
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1
        );
        @(posedge clk);
        // Master 0 should be granted (highest priority)
        check_grants(1'b1, 1'b0, 1'b0, {ctx, "_gnt0"});
        check_onehot_grants(ctx);

        // Deassert req0 to release grant
        req0 <= 1'b0;
        @(posedge clk);
        // Now master 1 should be granted
        check_grants(1'b0, 1'b1, 1'b0, {ctx, "_gnt1"});
        check_onehot_grants(ctx);

        // Deassert req1
        req1 <= 1'b0;
        @(posedge clk);
        // Now master 2 should be granted
        check_grants(1'b0, 1'b0, 1'b1, {ctx, "_gnt2"});
        check_onehot_grants(ctx);

        // Deassert req2
        req2 <= 1'b0;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_all_deasserted"});
    endtask

    // ========================================================================
    // Test: no_master_requesting
    // Description: When no master requests, arbiter cycles through REQ states
    //              without asserting any grant.
    // ========================================================================
    task automatic test_no_master_requesting();
        string ctx = "no_master_requesting";
        $display("Running: %s", ctx);
        apply_reset();

        // No requests
        set_master_inputs(
            8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0
        );

        // Cycle through several states, verify no grants ever asserted
        for (int i = 0; i < 10; i++) begin
            @(posedge clk);
            check_grants(1'b0, 1'b0, 1'b0, {ctx, $sformatf("_cycle_%0d", i)});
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

        $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
        $finish;
    end

endmodule
