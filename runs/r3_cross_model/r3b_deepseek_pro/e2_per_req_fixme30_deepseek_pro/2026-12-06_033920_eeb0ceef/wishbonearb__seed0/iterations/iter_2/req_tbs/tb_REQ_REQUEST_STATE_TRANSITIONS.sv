module tb_REQ_REQUEST_STATE_TRANSITIONS;

    // DUT signals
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

    // Task to apply reset and wait for state machine to stabilize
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
        repeat (2) @(posedge clk);
        rst <= 1'b0;
        repeat (2) @(posedge clk);
    endtask

    // Task to wait for a specific number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to set master inputs using blocking assignments to avoid
    // NBA scheduling races. Inputs are driven immediately before the
    // next posedge clk so the DUT samples them in the same cycle.
    task automatic set_master(
        input int master_id,
        input logic req_val,
        input logic [7:0] addr_val,
        input logic [7:0] data_val,
        input logic stb_val,
        input logic we_val
    );
        case (master_id)
            0: begin
                req0    = req_val;
                addr0_i = addr_val;
                data0_i = data_val;
                stb0_i  = stb_val;
                we0_i   = we_val;
            end
            1: begin
                req1    = req_val;
                addr1_i = addr_val;
                data1_i = data_val;
                stb1_i  = stb_val;
                we1_i   = we_val;
            end
            2: begin
                req2    = req_val;
                addr2_i = addr_val;
                data2_i = data_val;
                stb2_i  = stb_val;
                we2_i   = we_val;
            end
            default: $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] Invalid master_id in set_master");
        endcase
    endtask

    // Task to check grant outputs
    task automatic check_grants(
        input logic exp_gnt0,
        input logic exp_gnt1,
        input logic exp_gnt2,
        input string scenario
    );
        if (gnt0 !== exp_gnt0)
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: gnt0 expected %b, got %b", scenario, exp_gnt0, gnt0);
        if (gnt1 !== exp_gnt1)
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: gnt1 expected %b, got %b", scenario, exp_gnt1, gnt1);
        if (gnt2 !== exp_gnt2)
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: gnt2 expected %b, got %b", scenario, exp_gnt2, gnt2);
    endtask

    // Task to check bus outputs
    task automatic check_bus_outputs(
        input logic [7:0] exp_addr,
        input logic [7:0] exp_data,
        input logic        exp_stb,
        input logic        exp_we,
        input string scenario
    );
        if (addr_o !== exp_addr)
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: addr_o expected %h, got %h", scenario, exp_addr, addr_o);
        if (data_o !== exp_data)
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: data_o expected %h, got %h", scenario, exp_data, data_o);
        if (stb_o !== exp_stb)
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: stb_o expected %b, got %b", scenario, exp_stb, stb_o);
        if (we_o !== exp_we)
            $fatal(1, "FAIL: [REQ_REQUEST_STATE_TRANSITIONS] %s: we_o expected %b, got %b", scenario, exp_we, we_o);
    endtask

    // Task to check that no grant is asserted
    task automatic check_no_grant(input string scenario);
        check_grants(1'b0, 1'b0, 1'b0, scenario);
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // After reset, arbiter should be in REQ_0, no grants asserted
        check_no_grant("After reset");

        // ------------------------------------------------------------
        // Scenario: req0_active_in_req0
        // ------------------------------------------------------------
        $display("Test: req0_active_in_req0");
        // Assert req0. Blocking assignment ensures req0 is 1 before the
        // next posedge. Wait 2 cycles: one for state machine to sample
        // req0 and transition to GNT_0, one for grant output to register.
        set_master(0, 1'b1, 8'hAA, 8'hBB, 1'b1, 1'b1);
        wait_cycles(2);
        check_grants(1'b1, 1'b0, 1'b0, "req0_active_in_req0");
        check_bus_outputs(8'hAA, 8'hBB, 1'b1, 1'b1, "req0_active_in_req0");
        // Deassert req0 to leave grant state
        set_master(0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
        wait_cycles(2);
        check_no_grant("After req0 deassert");

        // ------------------------------------------------------------
        // Scenario: req0_inactive_in_req0
        // ------------------------------------------------------------
        $display("Test: req0_inactive_in_req0");
        // After req0 deassert, state machine moves to REQ_1, then REQ_2,
        // then REQ_0, then REQ_1. We need to wait for it to reach REQ_1
        // where req1 will be sampled. Since req0=0, req1=0, req2=0,
        // the state machine cycles: REQ_0 -> REQ_1 -> REQ_2 -> REQ_0 -> REQ_1.
        // Wait enough cycles to reach REQ_1, then assert req1.
        wait_cycles(3); // Move through REQ_2, REQ_0, to REQ_1
        set_master(1, 1'b1, 8'h11, 8'h22, 1'b0, 1'b0);
        wait_cycles(2);
        check_grants(1'b0, 1'b1, 1'b0, "req0_inactive_in_req0 -> req1 granted");
        check_bus_outputs(8'h11, 8'h22, 1'b0, 1'b0, "req0_inactive_in_req0");
        set_master(1, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
        wait_cycles(2);

        // ------------------------------------------------------------
        // Scenario: req1_active_in_req1
        // ------------------------------------------------------------
        $display("Test: req1_active_in_req1");
        // After req1 deassert, state moves to REQ_2, then REQ_0, then REQ_1.
        // Wait to reach REQ_1, then assert req1.
        wait_cycles(2); // Move through REQ_2, REQ_0, to REQ_1
        set_master(1, 1'b1, 8'h33, 8'h44, 1'b1, 1'b0);
        wait_cycles(2);
        check_grants(1'b0, 1'b1, 1'b0, "req1_active_in_req1");
        check_bus_outputs(8'h33, 8'h44, 1'b1, 1'b0, "req1_active_in_req1");
        set_master(1, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
        wait_cycles(2);

        // ------------------------------------------------------------
        // Scenario: req1_inactive_in_req1
        // ------------------------------------------------------------
        $display("Test: req1_inactive_in_req1");
        // After req1 deassert, state moves to REQ_2, then REQ_0, then REQ_1.
        // In REQ_1, req1=0, so moves to REQ_2. Wait to reach REQ_2, then assert req2.
        wait_cycles(2); // Move through REQ_2, REQ_0, to REQ_1, then to REQ_2
        set_master(2, 1'b1, 8'h55, 8'h66, 1'b0, 1'b1);
        wait_cycles(2);
        check_grants(1'b0, 1'b0, 1'b1, "req1_inactive_in_req1 -> req2 granted");
        check_bus_outputs(8'h55, 8'h66, 1'b0, 1'b1, "req1_inactive_in_req1");
        set_master(2, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
        wait_cycles(2);

        // ------------------------------------------------------------
        // Scenario: req2_active_in_req2
        // ------------------------------------------------------------
        $display("Test: req2_active_in_req2");
        // After req2 deassert, state moves to REQ_0, then REQ_1, then REQ_2.
        // Wait to reach REQ_2, then assert req2.
        wait_cycles(2); // Move through REQ_0, REQ_1, to REQ_2
        set_master(2, 1'b1, 8'h77, 8'h88, 1'b1, 1'b1);
        wait_cycles(2);
        check_grants(1'b0, 1'b0, 1'b1, "req2_active_in_req2");
        check_bus_outputs(8'h77, 8'h88, 1'b1, 1'b1, "req2_active_in_req2");
        set_master(2, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
        wait_cycles(2);

        // ------------------------------------------------------------
        // Scenario: req2_inactive_in_req2
        // ------------------------------------------------------------
        $display("Test: req2_inactive_in_req2");
        // After req2 deassert, state moves to REQ_0, then REQ_1, then REQ_2.
        // In REQ_2, req2=0, so moves to REQ_0. Wait to reach REQ_0, then assert req0.
        wait_cycles(2); // Move through REQ_0, REQ_1, to REQ_2, then to REQ_0
        set_master(0, 1'b1, 8'h99, 8'hAA, 1'b0, 1'b0);
        wait_cycles(2);
        check_grants(1'b1, 1'b0, 1'b0, "req2_inactive_in_req2 -> req0 granted");
        check_bus_outputs(8'h99, 8'hAA, 1'b0, 1'b0, "req2_inactive_in_req2");
        set_master(0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
        wait_cycles(2);

        // ------------------------------------------------------------
        // Scenario: all_masters_requesting
        // ------------------------------------------------------------
        $display("Test: all_masters_requesting");
        // Apply reset to start from known state
        apply_reset();
        // Assert all requests
        set_master(0, 1'b1, 8'hA0, 8'hB0, 1'b1, 1'b0);
        set_master(1, 1'b1, 8'hA1, 8'hB1, 1'b0, 1'b1);
        set_master(2, 1'b1, 8'hA2, 8'hB2, 1'b1, 1'b1);
        wait_cycles(2);
        // Master 0 has highest priority, should be granted
        check_grants(1'b1, 1'b0, 1'b0, "all_masters_requesting");
        check_bus_outputs(8'hA0, 8'hB0, 1'b1, 1'b0, "all_masters_requesting");
        // Deassert req0, master 1 should get grant next
        set_master(0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
        wait_cycles(2);
        check_grants(1'b0, 1'b1, 1'b0, "all_masters_requesting after req0 deassert");
        check_bus_outputs(8'hA1, 8'hB1, 1'b0, 1'b1, "all_masters_requesting after req0 deassert");
        // Deassert req1, master 2 should get grant next
        set_master(1, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
        wait_cycles(2);
        check_grants(1'b0, 1'b0, 1'b1, "all_masters_requesting after req1 deassert");
        check_bus_outputs(8'hA2, 8'hB2, 1'b1, 1'b1, "all_masters_requesting after req1 deassert");
        // Deassert req2
        set_master(2, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0);
        wait_cycles(2);
        check_no_grant("all_masters_requesting after all deassert");

        // ------------------------------------------------------------
        // Scenario: no_master_requesting
        // ------------------------------------------------------------
        $display("Test: no_master_requesting");
        apply_reset();
        // No requests asserted, cycle through states
        // REQ_0 -> REQ_1 -> REQ_2 -> REQ_0 ...
        // Check that no grant is ever asserted
        for (int i = 0; i < 10; i++) begin
            check_no_grant($sformatf("no_master_requesting cycle %0d", i));
            wait_cycles(1);
        end

        $display("PASS: [REQ_REQUEST_STATE_TRANSITIONS]");
        $finish;
    end

endmodule
