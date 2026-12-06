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

    // Internal state tracking
    typedef enum logic [2:0] {
        REQ_0 = 3'b000,
        GNT_0 = 3'b001,
        REQ_1 = 3'b010,
        GNT_1 = 3'b011,
        REQ_2 = 3'b100,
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
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: gnt0 expected %b, got %b",
                   context, exp_gnt0, gnt0);
        end
        if (gnt1 !== exp_gnt1) begin
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: gnt1 expected %b, got %b",
                   context, exp_gnt1, gnt1);
        end
        if (gnt2 !== exp_gnt2) begin
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: gnt2 expected %b, got %b",
                   context, exp_gnt2, gnt2);
        end
    endtask

    // Task to check that exactly one grant is asserted
    task automatic check_one_hot_grants(input string context);
        int count;
        count = gnt0 + gnt1 + gnt2;
        if (count > 1) begin
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: Multiple grants asserted (gnt0=%b, gnt1=%b, gnt2=%b)",
                   context, gnt0, gnt1, gnt2);
        end
    endtask

    // Task to set master inputs
    task automatic set_master_inputs(
        input logic [7:0] a0, d0, a1, d1, a2, d2,
        input logic s0, w0, s1, w1, s2, w2,
        input logic r0, r1, r2
    );
        addr0_i <= a0; data0_i <= d0; stb0_i <= s0; we0_i <= w0; req0 <= r0;
        addr1_i <= a1; data1_i <= d1; stb1_i <= s1; we1_i <= w1; req1 <= r1;
        addr2_i <= a2; data2_i <= d2; stb2_i <= s2; we2_i <= w2; req2 <= r2;
    endtask

    // ========================================================================
    // Test: req0_active_in_req0
    // Description: In REQ_0 state, if req0 is asserted, arbiter transitions
    //              to GNT_0 and asserts gnt0.
    // ========================================================================
    task automatic test_req0_active_in_req0();
        string ctx = "req0_active_in_req0";
        $display("Running test: %s", ctx);

        apply_reset();
        // After reset, DUT should be in REQ_0 state.
        // Assert req0 and check transition to GNT_0.
        set_master_inputs(
            8'hAA, 8'h11, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b1, 1'b0, 1'b0
        );
        @(posedge clk);
        // After one clock, should be in GNT_0
        check_grants(1'b1, 1'b0, 1'b0, ctx);
        check_one_hot_grants(ctx);

        // Deassert req0 to leave GNT_0
        req0 <= 1'b0;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_after_req0_deassert"});
    endtask

    // ========================================================================
    // Test: req0_inactive_in_req0
    // Description: In REQ_0 state, if req0 is not asserted, arbiter moves
    //              to REQ_1 state (no grant asserted).
    // ========================================================================
    task automatic test_req0_inactive_in_req0();
        string ctx = "req0_inactive_in_req0";
        $display("Running test: %s", ctx);

        apply_reset();
        // After reset, DUT is in REQ_0. No request asserted.
        // Should move to REQ_1 in next cycle.
        set_master_inputs(
            8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0
        );
        @(posedge clk);
        // Now in REQ_1, no grants
        check_grants(1'b0, 1'b0, 1'b0, ctx);

        // Verify that asserting req1 now leads to GNT_1 (proves we are in REQ_1)
        req1 <= 1'b1;
        @(posedge clk);
        check_grants(1'b0, 1'b1, 1'b0, {ctx, "_req1_asserted"});
        check_one_hot_grants({ctx, "_req1_asserted"});

        // Cleanup
        req1 <= 1'b0;
        @(posedge clk);
    endtask

    // ========================================================================
    // Test: req1_active_in_req1
    // Description: In REQ_1 state, if req1 is asserted, arbiter transitions
    //              to GNT_1 and asserts gnt1.
    // ========================================================================
    task automatic test_req1_active_in_req1();
        string ctx = "req1_active_in_req1";
        $display("Running test: %s", ctx);

        apply_reset();
        // Move to REQ_1 by leaving req0 deasserted
        set_master_inputs(
            8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0
        );
        @(posedge clk); // REQ_0 -> REQ_1

        // Now in REQ_1, assert req1
        req1 <= 1'b1;
        @(posedge clk);
        check_grants(1'b0, 1'b1, 1'b0, ctx);
        check_one_hot_grants(ctx);

        // Deassert req1
        req1 <= 1'b0;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_after_req1_deassert"});
    endtask

    // ========================================================================
    // Test: req1_inactive_in_req1
    // Description: In REQ_1 state, if req1 is not asserted, arbiter moves
    //              to REQ_2 state (no grant asserted).
    // ========================================================================
    task automatic test_req1_inactive_in_req1();
        string ctx = "req1_inactive_in_req1";
        $display("Running test: %s", ctx);

        apply_reset();
        // Move to REQ_1
        set_master_inputs(
            8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0
        );
        @(posedge clk); // REQ_0 -> REQ_1

        // In REQ_1, no request. Move to REQ_2.
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0, ctx);

        // Verify we are in REQ_2 by asserting req2
        req2 <= 1'b1;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b1, {ctx, "_req2_asserted"});
        check_one_hot_grants({ctx, "_req2_asserted"});

        // Cleanup
        req2 <= 1'b0;
        @(posedge clk);
    endtask

    // ========================================================================
    // Test: req2_active_in_req2
    // Description: In REQ_2 state, if req2 is asserted, arbiter transitions
    //              to GNT_2 and asserts gnt2.
    // ========================================================================
    task automatic test_req2_active_in_req2();
        string ctx = "req2_active_in_req2";
        $display("Running test: %s", ctx);

        apply_reset();
        // Move to REQ_2 (skip REQ_0 and REQ_1 with no requests)
        set_master_inputs(
            8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0
        );
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2

        // Now in REQ_2, assert req2
        req2 <= 1'b1;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b1, ctx);
        check_one_hot_grants(ctx);

        // Deassert req2
        req2 <= 1'b0;
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_after_req2_deassert"});
    endtask

    // ========================================================================
    // Test: req2_inactive_in_req2
    // Description: In REQ_2 state, if req2 is not asserted, arbiter moves
    //              to REQ_0 state (no grant asserted).
    // ========================================================================
    task automatic test_req2_inactive_in_req2();
        string ctx = "req2_inactive_in_req2";
        $display("Running test: %s", ctx);

        apply_reset();
        // Move to REQ_2
        set_master_inputs(
            8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0
        );
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2

        // In REQ_2, no request. Move to REQ_0.
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0, ctx);

        // Verify we are in REQ_0 by asserting req0
        req0 <= 1'b1;
        @(posedge clk);
        check_grants(1'b1, 1'b0, 1'b0, {ctx, "_req0_asserted"});
        check_one_hot_grants({ctx, "_req0_asserted"});

        // Cleanup
        req0 <= 1'b0;
        @(posedge clk);
    endtask

    // ========================================================================
    // Test: all_masters_requesting
    // Description: When all masters request simultaneously, master 0 (highest
    //              priority) should be granted first. After master 0 deasserts,
    //              master 1 should be granted, then master 2.
    // ========================================================================
    task automatic test_all_masters_requesting();
        string ctx = "all_masters_requesting";
        $display("Running test: %s", ctx);

        apply_reset();
        // All masters request
        set_master_inputs(
            8'hAA, 8'h11, 8'hBB, 8'h22, 8'hCC, 8'h33,
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1, 1'b1,
            1'b1, 1'b1, 1'b1
        );
        // After reset, in REQ_0, req0=1 -> GNT_0
        @(posedge clk);
        check_grants(1'b1, 1'b0, 1'b0, {ctx, "_gnt0"});
        check_one_hot_grants({ctx, "_gnt0"});

        // Deassert req0, should move to REQ_1 and then GNT_1
        req0 <= 1'b0;
        @(posedge clk); // GNT_0 -> REQ_1
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_after_gnt0_deassert"});
        @(posedge clk); // REQ_1 -> GNT_1 (req1 still asserted)
        check_grants(1'b0, 1'b1, 1'b0, {ctx, "_gnt1"});
        check_one_hot_grants({ctx, "_gnt1"});

        // Deassert req1, should move to REQ_2 and then GNT_2
        req1 <= 1'b0;
        @(posedge clk); // GNT_1 -> REQ_2
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_after_gnt1_deassert"});
        @(posedge clk); // REQ_2 -> GNT_2 (req2 still asserted)
        check_grants(1'b0, 1'b0, 1'b1, {ctx, "_gnt2"});
        check_one_hot_grants({ctx, "_gnt2"});

        // Deassert req2, should move to REQ_0
        req2 <= 1'b0;
        @(posedge clk); // GNT_2 -> REQ_0
        check_grants(1'b0, 1'b0, 1'b0, {ctx, "_after_gnt2_deassert"});
    endtask

    // ========================================================================
    // Test: no_master_requesting
    // Description: When no master is requesting, the arbiter should cycle
    //              through REQ_0 -> REQ_1 -> REQ_2 -> REQ_0 without asserting
    //              any grants.
    // ========================================================================
    task automatic test_no_master_requesting();
        string ctx = "no_master_requesting";
        $display("Running test: %s", ctx);

        apply_reset();
        // No requests
        set_master_inputs(
            8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0,
            1'b0, 1'b0, 1'b0
        );

        // Cycle through states multiple times
        for (int cycle = 0; cycle < 6; cycle++) begin
            @(posedge clk);
            check_grants(1'b0, 1'b0, 1'b0, {ctx, $sformatf("_cycle_%0d", cycle)});
        end

        // Verify that after cycling, asserting req0 still works (proves state machine is alive)
        req0 <= 1'b1;
        @(posedge clk);
        check_grants(1'b1, 1'b0, 1'b0, {ctx, "_req0_after_cycling"});
        check_one_hot_grants({ctx, "_req0_after_cycling"});

        req0 <= 1'b0;
        @(posedge clk);
    endtask

    // ========================================================================
    // Main test sequence
    // ========================================================================
    initial begin
        clk = 1'b0;
        rst = 1'b0;
        // Initialize all inputs
        addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 1'b0; we0_i = 1'b0; req0 = 1'b0;
        addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 1'b0; we1_i = 1'b0; req1 = 1'b0;
        addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 1'b0; we2_i = 1'b0; req2 = 1'b0;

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
