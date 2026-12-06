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
    task automatic apply_reset();
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to initialize all master inputs to idle
    task automatic init_masters();
        addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
        addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
        addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
    endtask

    // Task to drive master 1 signals
    task automatic drive_master1(input logic [7:0] addr, input logic [7:0] data,
                                 input logic stb, input logic we, input logic req);
        addr1_i <= addr;
        data1_i <= data;
        stb1_i  <= stb;
        we1_i   <= we;
        req1    <= req;
    endtask

    // Task to drive master 0 signals
    task automatic drive_master0(input logic [7:0] addr, input logic [7:0] data,
                                 input logic stb, input logic we, input logic req);
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= req;
    endtask

    // Task to drive master 2 signals
    task automatic drive_master2(input logic [7:0] addr, input logic [7:0] data,
                                 input logic stb, input logic we, input logic req);
        addr2_i <= addr;
        data2_i <= data;
        stb2_i  <= stb;
        we2_i   <= we;
        req2    <= req;
    endtask

    // Task to check outputs against expected values
    task automatic check_outputs(input logic [7:0] exp_addr, input logic [7:0] exp_data,
                                 input logic exp_stb, input logic exp_we,
                                 input logic exp_gnt0, input logic exp_gnt1, input logic exp_gnt2);
        if (addr_o !== exp_addr)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] addr_o mismatch. Expected %h, got %h", exp_addr, addr_o);
        if (data_o !== exp_data)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] data_o mismatch. Expected %h, got %h", exp_data, data_o);
        if (stb_o !== exp_stb)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] stb_o mismatch. Expected %b, got %b", exp_stb, stb_o);
        if (we_o !== exp_we)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] we_o mismatch. Expected %b, got %b", exp_we, we_o);
        if (gnt0 !== exp_gnt0)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt0 mismatch. Expected %b, got %b", exp_gnt0, gnt0);
        if (gnt1 !== exp_gnt1)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt1 mismatch. Expected %b, got %b", exp_gnt1, gnt1);
        if (gnt2 !== exp_gnt2)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER1] gnt2 mismatch. Expected %b, got %b", exp_gnt2, gnt2);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Task to wait for master 1 grant acquisition from idle
    // The arbiter starts in REQ_0 after reset. To reach GNT_1:
    //   Cycle 1: REQ_0 (req0=0) -> REQ_1
    //   Cycle 2: REQ_1 (req1=1) -> GNT_1
    // Outputs are valid after the second posedge.
    task automatic wait_grant_master1();
        @(posedge clk);  // Transition REQ_0 -> REQ_1
        @(posedge clk);  // Transition REQ_1 -> GNT_1, muxSel updated
    endtask

    // -------------------------------------------------------------------------
    // Test scenarios
    // -------------------------------------------------------------------------
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();
        apply_reset();

        // After reset, check that no grants are asserted
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // -------------------------------------------------------------
        // Scenario: master1_granted_with_request
        // Description: When master 1 requests and no higher priority master
        //              requests, the arbiter should grant master 1 and select
        //              its inputs.
        // -------------------------------------------------------------
        $display("Running: master1_granted_with_request");
        // Drive master 1 with known values, no other requests
        drive_master1(8'hA1, 8'hD1, 1'b1, 1'b1, 1'b1);
        wait_grant_master1();
        // After two clocks, expect gnt1 asserted and outputs matching master 1
        check_outputs(8'hA1, 8'hD1, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0);
        // Hold for another cycle to confirm retention
        @(posedge clk);
        check_outputs(8'hA1, 8'hD1, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0);

        // -------------------------------------------------------------
        // Scenario: master1_granted_request_released
        // Description: When req1 deasserts, gnt1 should deassert and arbiter
        //              should transition to REQ_2 (no grant).
        // -------------------------------------------------------------
        $display("Running: master1_granted_request_released");
        // Deassert req1
        drive_master1(8'hA1, 8'hD1, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // Wait for DUT to sample deassertion and transition
        // gnt1 should be deasserted, outputs should be idle (all zeros)
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // -------------------------------------------------------------
        // Scenario: grant_acquisition
        // Description: Starting from idle, master 1 requests and gets grant.
        //              Verify the transition from no grant to grant.
        // -------------------------------------------------------------
        $display("Running: grant_acquisition");
        // Ensure idle by cycling through states until back to REQ_0
        // After previous release, arbiter is in REQ_2. Cycle to REQ_0.
        wait_cycles(2); // REQ_2 -> REQ_0 -> REQ_0 (if no requests)
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        // Request from master 1
        drive_master1(8'h5A, 8'hC3, 1'b1, 1'b0, 1'b1);
        wait_grant_master1();
        check_outputs(8'h5A, 8'hC3, 1'b1, 1'b0, 1'b0, 1'b1, 1'b0);
        // Release
        drive_master1(8'h5A, 8'hC3, 1'b1, 1'b0, 1'b0);
        @(posedge clk); // Wait for DUT to sample release
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // -------------------------------------------------------------
        // Scenario: grant_retention_under_contention
        // Description: While master 1 holds the grant, a higher priority
        //              master (master 0) requests. Master 1 should retain
        //              the grant until it releases req1.
        // -------------------------------------------------------------
        $display("Running: grant_retention_under_contention");
        // Cycle back to REQ_0 for clean start
        wait_cycles(2);
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        // Master 1 requests and gets grant
        drive_master1(8'h11, 8'h22, 1'b1, 1'b1, 1'b1);
        wait_grant_master1();
        check_outputs(8'h11, 8'h22, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0);
        // Now master 0 also requests (higher priority)
        drive_master0(8'h33, 8'h44, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // Wait one cycle, master 1 should still hold grant
        // Master 1 should still hold the grant
        check_outputs(8'h11, 8'h22, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0);
        // Master 1 releases
        drive_master1(8'h11, 8'h22, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // Wait for DUT to sample release and transition to REQ_2
        // After release, arbiter goes to REQ_2 (no grant yet for master 0)
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        // Next cycle: REQ_2 (req2=0) -> REQ_0
        @(posedge clk);
        // Next cycle: REQ_0 (req0=1) -> GNT_0
        @(posedge clk);
        // Now master 0 should get the grant
        check_outputs(8'h33, 8'h44, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0);
        // Clean up
        drive_master0(8'h33, 8'h44, 1'b1, 1'b0, 1'b0);
        @(posedge clk); // Wait for release
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // -------------------------------------------------------------
        // Scenario: grant_release
        // Description: Verify that after master 1 releases, the arbiter
        //              correctly moves to REQ_2 and does not grant master 1
        //              again until it re-requests and cycles through.
        // -------------------------------------------------------------
        $display("Running: grant_release");
        // Cycle back to REQ_0 for clean start
        wait_cycles(2);
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        // Master 1 requests and gets grant
        drive_master1(8'h77, 8'h88, 1'b0, 1'b1, 1'b1);
        wait_grant_master1();
        check_outputs(8'h77, 8'h88, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0);
        // Release
        drive_master1(8'h77, 8'h88, 1'b0, 1'b1, 1'b0);
        @(posedge clk); // Wait for release and transition to REQ_2
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        // Now master 2 requests, should get grant (arbiter moved to REQ_2)
        drive_master2(8'h99, 8'hAA, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // REQ_2 (req2=1) -> GNT_2
        check_outputs(8'h99, 8'hAA, 1'b1, 1'b0, 1'b0, 1'b0, 1'b1);
        // Release master 2
        drive_master2(8'h99, 8'hAA, 1'b1, 1'b0, 1'b0);
        @(posedge clk); // Wait for release, transition to REQ_0
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);
        // Master 1 requests again, should get grant after cycling through REQ_0
        // (no req0) -> REQ_1 -> GNT_1
        drive_master1(8'hBB, 8'hCC, 1'b1, 1'b1, 1'b1);
        wait_grant_master1();
        check_outputs(8'hBB, 8'hCC, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0);
        // Release
        drive_master1(8'hBB, 8'hCC, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // Wait for release
        check_outputs(8'h00, 8'h00, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0);

        // All tests passed
        $display("PASS: [REQ_GRANT_MASTER1]");
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
