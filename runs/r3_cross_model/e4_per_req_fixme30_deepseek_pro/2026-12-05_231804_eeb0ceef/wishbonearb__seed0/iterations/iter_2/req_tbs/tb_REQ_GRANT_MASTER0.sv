module tb_REQ_GRANT_MASTER0;

    // DUT signals
    logic        clk;
    logic        rst;
    logic [7:0]  addr0_i, addr1_i, addr2_i;
    logic [7:0]  data0_i, data1_i, data2_i;
    logic        stb0_i, stb1_i, stb2_i;
    logic        we0_i, we1_i, we2_i;
    logic        req0, req1, req2;
    logic        gnt0, gnt1, gnt2;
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

    // Task to drive master0 signals
    task automatic drive_master0(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic       stb,
        input logic       we,
        input logic       req
    );
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= req;
    endtask

    // Task to drive master1 signals
    task automatic drive_master1(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic       stb,
        input logic       we,
        input logic       req
    );
        addr1_i <= addr;
        data1_i <= data;
        stb1_i  <= stb;
        we1_i   <= we;
        req1    <= req;
    endtask

    // Task to drive master2 signals
    task automatic drive_master2(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic       stb,
        input logic       we,
        input logic       req
    );
        addr2_i <= addr;
        data2_i <= data;
        stb2_i  <= stb;
        we2_i   <= we;
        req2    <= req;
    endtask

    // Task to check DUT outputs against expected values
    task automatic check_outputs(
        input logic       exp_gnt0,
        input logic       exp_gnt1,
        input logic       exp_gnt2,
        input logic [7:0] exp_addr,
        input logic [7:0] exp_data,
        input logic       exp_stb,
        input logic       exp_we,
        input string      check_name
    );
        if (gnt0 !== exp_gnt0)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 mismatch. Expected %b, got %b", check_name, exp_gnt0, gnt0);
        if (gnt1 !== exp_gnt1)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt1 mismatch. Expected %b, got %b", check_name, exp_gnt1, gnt1);
        if (gnt2 !== exp_gnt2)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt2 mismatch. Expected %b, got %b", check_name, exp_gnt2, gnt2);
        if (addr_o !== exp_addr)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch. Expected 0x%h, got 0x%h", check_name, exp_addr, addr_o);
        if (data_o !== exp_data)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch. Expected 0x%h, got 0x%h", check_name, exp_data, data_o);
        if (stb_o !== exp_stb)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch. Expected %b, got %b", check_name, exp_stb, stb_o);
        if (we_o !== exp_we)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch. Expected %b, got %b", check_name, exp_we, we_o);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();
        apply_reset();

        // After reset, arbiter should be in REQ_0, no grants asserted
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "post_reset");

        // =============================================
        // Scenario: master0_granted_with_request
        // Description: When master0 requests, it should be granted immediately
        //              and its inputs should be selected.
        // =============================================
        $display("Running: master0_granted_with_request");
        // Drive master0 with known values
        drive_master0(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);
        @(posedge clk);  // DUT samples inputs, transitions to GNT_0
        @(posedge clk);  // DUT updates gnt0 and mux outputs
        // gnt0 should be asserted, outputs should match master0
        check_outputs(1'b1, 1'b0, 1'b0, 8'hAA, 8'h55, 1'b1, 1'b1, "master0_granted_with_request");
        // Release request to move to next scenario cleanly
        drive_master0(8'hAA, 8'h55, 1'b1, 1'b1, 1'b0);
        @(posedge clk);  // DUT samples req0 deassertion
        @(posedge clk);  // DUT transitions to REQ_1, deasserts gnt0
        // Should transition to REQ_1, no grants
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "master0_release_after_grant");

        // =============================================
        // Scenario: grant_acquisition
        // Description: Verify that master0 acquires the grant when it is the
        //              highest priority requester. Even if lower priority
        //              masters are also requesting, master0 should win.
        // =============================================
        $display("Running: grant_acquisition");
        // Reset to known state
        apply_reset();
        // Drive all masters requesting, master0 should win
        drive_master0(8'h11, 8'h22, 1'b1, 1'b0, 1'b1);
        drive_master1(8'h33, 8'h44, 1'b1, 1'b1, 1'b1);
        drive_master2(8'h55, 8'h66, 1'b0, 1'b0, 1'b1);
        @(posedge clk);  // DUT samples requests, transitions to GNT_0
        @(posedge clk);  // DUT updates gnt0 and mux outputs
        check_outputs(1'b1, 1'b0, 1'b0, 8'h11, 8'h22, 1'b1, 1'b0, "grant_acquisition");
        // Release all requests
        drive_master0(8'h11, 8'h22, 1'b1, 1'b0, 1'b0);
        drive_master1(8'h33, 8'h44, 1'b1, 1'b1, 1'b0);
        drive_master2(8'h55, 8'h66, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        @(posedge clk);

        // =============================================
        // Scenario: grant_retention_under_contention
        // Description: Once master0 is granted, it should retain the grant
        //              as long as req0 remains asserted, even if other
        //              masters assert their requests.
        // =============================================
        $display("Running: grant_retention_under_contention");
        apply_reset();
        // Master0 requests and gets grant
        drive_master0(8'h77, 8'h88, 1'b1, 1'b1, 1'b1);
        @(posedge clk);  // DUT samples req0, transitions to GNT_0
        @(posedge clk);  // DUT updates gnt0 and mux outputs
        check_outputs(1'b1, 1'b0, 1'b0, 8'h77, 8'h88, 1'b1, 1'b1, "retention_initial_grant");
        // Now assert requests from master1 and master2 while master0 still holds
        drive_master1(8'h99, 8'hAA, 1'b1, 1'b0, 1'b1);
        drive_master2(8'hBB, 8'hCC, 1'b0, 1'b1, 1'b1);
        @(posedge clk);  // DUT samples new requests, stays in GNT_0
        @(posedge clk);  // DUT updates outputs (still master0)
        // Master0 should still be granted
        check_outputs(1'b1, 1'b0, 1'b0, 8'h77, 8'h88, 1'b1, 1'b1, "retention_under_contention_1");
        // Change master0 inputs while holding, outputs should track
        drive_master0(8'hDD, 8'hEE, 1'b0, 1'b0, 1'b1);
        @(posedge clk);  // DUT samples new master0 inputs
        @(posedge clk);  // DUT updates mux outputs
        check_outputs(1'b1, 1'b0, 1'b0, 8'hDD, 8'hEE, 1'b0, 1'b0, "retention_under_contention_2");
        // Release master0 request
        drive_master0(8'hDD, 8'hEE, 1'b0, 1'b0, 1'b0);
        @(posedge clk);  // DUT samples req0 deassertion
        @(posedge clk);  // DUT transitions to REQ_1, then GNT_1
        // Now master1 should be granted (next in priority)
        check_outputs(1'b0, 1'b1, 1'b0, 8'h99, 8'hAA, 1'b1, 1'b0, "retention_master1_after_master0");
        // Release all
        drive_master1(8'h99, 8'hAA, 1'b1, 1'b0, 1'b0);
        drive_master2(8'hBB, 8'hCC, 1'b0, 1'b1, 1'b0);
        @(posedge clk);
        @(posedge clk);

        // =============================================
        // Scenario: master0_granted_request_released
        // Description: When req0 deasserts, gnt0 should deassert and
        //              arbiter should transition to REQ_1.
        // =============================================
        $display("Running: master0_granted_request_released");
        apply_reset();
        // Master0 requests and gets grant
        drive_master0(8'h10, 8'h20, 1'b1, 1'b1, 1'b1);
        @(posedge clk);  // DUT samples req0, transitions to GNT_0
        @(posedge clk);  // DUT updates gnt0 and mux outputs
        check_outputs(1'b1, 1'b0, 1'b0, 8'h10, 8'h20, 1'b1, 1'b1, "release_initial_grant");
        // Deassert req0
        drive_master0(8'h10, 8'h20, 1'b1, 1'b1, 1'b0);
        @(posedge clk);  // DUT samples req0 deassertion
        @(posedge clk);  // DUT transitions to REQ_1, deasserts gnt0
        // gnt0 should be deasserted, outputs should go to default (0)
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "release_after_deassert");
        // Now master1 should be able to get grant if it requests
        drive_master1(8'h30, 8'h40, 1'b0, 1'b0, 1'b1);
        @(posedge clk);  // DUT samples req1, transitions to GNT_1
        @(posedge clk);  // DUT updates gnt1 and mux outputs
        check_outputs(1'b0, 1'b1, 1'b0, 8'h30, 8'h40, 1'b0, 1'b0, "release_master1_gets_grant");
        // Release master1
        drive_master1(8'h30, 8'h40, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        @(posedge clk);

        // =============================================
        // Scenario: grant_release
        // Description: Verify that after master0 releases the grant,
        //              the arbiter correctly moves to check lower priority
        //              masters and does not re-grant master0 unless it
        //              requests again and is the highest priority.
        // =============================================
        $display("Running: grant_release");
        apply_reset();
        // Master0 requests, gets grant, then releases
        drive_master0(8'hF0, 8'h0F, 1'b1, 1'b0, 1'b1);
        @(posedge clk);  // DUT samples req0, transitions to GNT_0
        @(posedge clk);  // DUT updates gnt0 and mux outputs
        check_outputs(1'b1, 1'b0, 1'b0, 8'hF0, 8'h0F, 1'b1, 1'b0, "release_grant_acquired");
        drive_master0(8'hF0, 8'h0F, 1'b1, 1'b0, 1'b0);
        @(posedge clk);  // DUT samples req0 deassertion
        @(posedge clk);  // DUT transitions to REQ_1, deasserts gnt0
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "release_grant_deasserted");
        // Now master2 requests (master1 is idle), should get grant
        drive_master2(8'hAB, 8'hCD, 1'b1, 1'b1, 1'b1);
        @(posedge clk);  // DUT samples req2, transitions through REQ_1 to REQ_2 to GNT_2
        @(posedge clk);  // DUT updates gnt2 and mux outputs
        check_outputs(1'b0, 1'b0, 1'b1, 8'hAB, 8'hCD, 1'b1, 1'b1, "release_master2_gets_grant");
        // Master0 requests again while master2 is active, should not preempt
        drive_master0(8'h11, 8'h22, 1'b0, 1'b0, 1'b1);
        @(posedge clk);  // DUT samples req0, but stays in GNT_2
        @(posedge clk);  // DUT updates outputs (still master2)
        // Master2 should still hold grant
        check_outputs(1'b0, 1'b0, 1'b1, 8'hAB, 8'hCD, 1'b1, 1'b1, "release_no_preemption");
        // Master2 releases
        drive_master2(8'hAB, 8'hCD, 1'b1, 1'b1, 1'b0);
        @(posedge clk);  // DUT samples req2 deassertion
        @(posedge clk);  // DUT transitions to REQ_0, then GNT_0
        // Now master0 should get grant (it is requesting and highest priority)
        check_outputs(1'b1, 1'b0, 1'b0, 8'h11, 8'h22, 1'b0, 1'b0, "release_master0_regrant");
        // Clean up
        drive_master0(8'h11, 8'h22, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        @(posedge clk);

        // All tests passed
        $display("PASS: [REQ_GRANT_MASTER0]");
        $finish;
    end

endmodule
