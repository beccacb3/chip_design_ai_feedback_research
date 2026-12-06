module tb_REQ_GRANT_MASTER1;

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

    // Task to apply reset
    task automatic apply_reset;
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to initialize all master inputs to idle
    task automatic init_masters;
        addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
        addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
        addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
    endtask

    // Task to drive master 1 signals
    task automatic drive_master1(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic       stb,
        input logic       we,
        input logic       request
    );
        addr1_i <= addr;
        data1_i <= data;
        stb1_i  <= stb;
        we1_i   <= we;
        req1    <= request;
    endtask

    // Task to drive master 0 signals
    task automatic drive_master0(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic       stb,
        input logic       we,
        input logic       request
    );
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= request;
    endtask

    // Task to drive master 2 signals
    task automatic drive_master2(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic       stb,
        input logic       we,
        input logic       request
    );
        addr2_i <= addr;
        data2_i <= data;
        stb2_i  <= stb;
        we2_i   <= we;
        req2    <= request;
    endtask

    // Task to check outputs against expected master 1 values
    task automatic check_master1_outputs(
        input logic [7:0] exp_addr,
        input logic [7:0] exp_data,
        input logic       exp_stb,
        input logic       exp_we
    );
        if (gnt1 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 expected 1, got %b", gnt1);
        end
        if (addr_o !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] addr_o expected %h, got %h", exp_addr, addr_o);
        end
        if (data_o !== exp_data) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] data_o expected %h, got %h", exp_data, data_o);
        end
        if (stb_o !== exp_stb) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] stb_o expected %b, got %b", exp_stb, stb_o);
        end
        if (we_o !== exp_we) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] we_o expected %b, got %b", exp_we, we_o);
        end
    endtask

    // Task to check that no master is granted
    task automatic check_no_grant;
        if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt0 expected 0, got %b", gnt0);
        if (gnt1 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 expected 0, got %b", gnt1);
        if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt2 expected 0, got %b", gnt2);
    endtask

    // Task to check that only master 1 is granted
    task automatic check_only_gnt1;
        if (gnt0 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt0 expected 0 during gnt1, got %b", gnt0);
        if (gnt1 !== 1'b1) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 expected 1, got %b", gnt1);
        if (gnt2 !== 1'b0) $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt2 expected 0 during gnt1, got %b", gnt2);
    endtask

    // Task to wait for a signal to become a specific value with timeout
    task automatic wait_for_signal(
        input logic signal,
        input logic expected_value,
        input int    max_cycles
    );
        int cycle_count;
        cycle_count = 0;
        while ((signal !== expected_value) && (cycle_count < max_cycles)) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end
    endtask

    // =====================================================================
    // Main test sequence
    // =====================================================================
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        init_masters();

        // Apply reset
        apply_reset();

        // After reset, check no grants
        check_no_grant();

        // -------------------------------------------------------------
        // Scenario: master1_granted_with_request
        // Description: When in GNT_1 state, the arbiter asserts gnt1,
        // selects master 1's inputs via muxSel, and holds the grant
        // while req1 remains asserted.
        // -------------------------------------------------------------
        $display("Running: master1_granted_with_request");

        // Drive master 1 with a request
        drive_master1(8'hA5, 8'h5A, 1'b1, 1'b1, 1'b1);
        @(posedge clk);

        // After one clock, gnt1 should be asserted and outputs match master 1
        check_only_gnt1();
        check_master1_outputs(8'hA5, 8'h5A, 1'b1, 1'b1);

        // Hold for a few cycles and verify grant is retained
        repeat (3) begin
            @(posedge clk);
            check_only_gnt1();
            check_master1_outputs(8'hA5, 8'h5A, 1'b1, 1'b1);
        end

        // -------------------------------------------------------------
        // Scenario: master1_granted_request_released
        // Description: When req1 deasserts, the arbiter deasserts gnt1
        // and transitions to REQ_2.
        // -------------------------------------------------------------
        $display("Running: master1_granted_request_released");

        // Deassert req1
        drive_master1(8'hA5, 8'h5A, 1'b1, 1'b1, 1'b0);
        @(posedge clk);

        // gnt1 should be deasserted
        if (gnt1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 expected 0 after req1 deassert, got %b", gnt1);
        end

        // Now arbiter should be in REQ_2. If req2 is low, no grant.
        check_no_grant();

        // -------------------------------------------------------------
        // Scenario: grant_acquisition
        // Description: Starting from idle, request from master 1
        // should be granted when arbiter reaches REQ_1 state.
        // -------------------------------------------------------------
        $display("Running: grant_acquisition");

        // Reset again to start from known state
        apply_reset();
        init_masters();
        check_no_grant();

        // Drive req1 high, others low
        drive_master1(8'h42, 8'h24, 1'b0, 1'b0, 1'b1);
        @(posedge clk);

        // Arbiter starts at REQ_0, no req0, moves to REQ_1, sees req1, grants
        // It may take 1 or 2 cycles depending on implementation.
        // Wait up to 3 cycles for gnt1
        wait_for_signal(gnt1, 1'b1, 3);

        check_only_gnt1();
        check_master1_outputs(8'h42, 8'h24, 1'b0, 1'b0);

        // Release req1
        drive_master1(8'h42, 8'h24, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        if (gnt1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 expected 0 after release, got %b", gnt1);
        end

        // -------------------------------------------------------------
        // Scenario: grant_retention_under_contention
        // Description: While master 1 holds the grant, other masters
        // request but should not be granted. Master 1 retains grant
        // as long as req1 is asserted.
        // -------------------------------------------------------------
        $display("Running: grant_retention_under_contention");

        apply_reset();
        init_masters();
        check_no_grant();

        // Master 1 requests
        drive_master1(8'h11, 8'h22, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        // Wait for grant
        wait_for_signal(gnt1, 1'b1, 3);
        check_only_gnt1();
        check_master1_outputs(8'h11, 8'h22, 1'b1, 1'b0);

        // Now assert req0 and req2 while master 1 still holds req1
        drive_master0(8'hFF, 8'hEE, 1'b1, 1'b1, 1'b1);
        drive_master2(8'h33, 8'h44, 1'b0, 1'b1, 1'b1);
        @(posedge clk);

        // Master 1 should still be granted
        check_only_gnt1();
        check_master1_outputs(8'h11, 8'h22, 1'b1, 1'b0);

        // Hold for more cycles
        repeat (2) begin
            @(posedge clk);
            check_only_gnt1();
            check_master1_outputs(8'h11, 8'h22, 1'b1, 1'b0);
        end

        // -------------------------------------------------------------
        // Scenario: grant_release
        // Description: When req1 deasserts, gnt1 deasserts and arbiter
        // moves to next state (REQ_2). If req2 is asserted, it should
        // be granted next.
        // -------------------------------------------------------------
        $display("Running: grant_release");

        // Deassert req1, keep req0 and req2 high
        drive_master1(8'h11, 8'h22, 1'b1, 1'b0, 1'b0);
        @(posedge clk);

        // gnt1 should be deasserted
        if (gnt1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 expected 0 after release, got %b", gnt1);
        end

        // Arbiter should move to REQ_2 and grant master 2 (since req2=1)
        // Wait for gnt2
        wait_for_signal(gnt2, 1'b1, 3);

        if (gnt2 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] Expected gnt2 after master1 release, got %b", gnt2);
        end
        if (gnt0 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt0 should be 0 when gnt2 is active, got %b", gnt0);
        end
        if (gnt1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 should be 0 when gnt2 is active, got %b", gnt1);
        end

        // Clean up
        init_masters();
        @(posedge clk);

        // All tests passed
        $display("PASS: [REQ_GRANT_MASTER1]");
        $finish;
    end

endmodule
