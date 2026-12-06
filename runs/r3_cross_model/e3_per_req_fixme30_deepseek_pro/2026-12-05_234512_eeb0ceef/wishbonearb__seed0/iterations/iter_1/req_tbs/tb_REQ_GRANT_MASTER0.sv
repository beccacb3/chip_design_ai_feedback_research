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
        .clk    (clk),
        .rst    (rst),
        .addr0_i(addr0_i),
        .data0_i(data0_i),
        .stb0_i (stb0_i),
        .we0_i  (we0_i),
        .req0   (req0),
        .gnt0   (gnt0),
        .addr1_i(addr1_i),
        .data1_i(data1_i),
        .stb1_i (stb1_i),
        .we1_i  (we1_i),
        .req1   (req1),
        .gnt1   (gnt1),
        .addr2_i(addr2_i),
        .data2_i(data2_i),
        .stb2_i (stb2_i),
        .we2_i  (we2_i),
        .req2   (req2),
        .gnt2   (gnt2),
        .addr_o (addr_o),
        .data_o (data_o),
        .stb_o  (stb_o),
        .we_o   (we_o)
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

    // Task to drive master0 signals on negedge to avoid races
    task automatic drive_master0(input logic [7:0] addr, input logic [7:0] data,
                                 input logic stb, input logic we, input logic req);
        @(negedge clk);
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= req;
    endtask

    // Task to drive master1 signals on negedge to avoid races
    task automatic drive_master1(input logic [7:0] addr, input logic [7:0] data,
                                 input logic stb, input logic we, input logic req);
        @(negedge clk);
        addr1_i <= addr;
        data1_i <= data;
        stb1_i  <= stb;
        we1_i   <= we;
        req1    <= req;
    endtask

    // Task to drive master2 signals on negedge to avoid races
    task automatic drive_master2(input logic [7:0] addr, input logic [7:0] data,
                                 input logic stb, input logic we, input logic req);
        @(negedge clk);
        addr2_i <= addr;
        data2_i <= data;
        stb2_i  <= stb;
        we2_i   <= we;
        req2    <= req;
    endtask

    // Task to check DUT outputs against expected values
    task automatic check_outputs(input logic        exp_gnt0, exp_gnt1, exp_gnt2,
                                 input logic [7:0]  exp_addr,
                                 input logic [7:0]  exp_data,
                                 input logic        exp_stb,
                                 input logic        exp_we,
                                 input string        check_name);
        if (gnt0 !== exp_gnt0)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 mismatch. Expected %b, got %b",
                   check_name, exp_gnt0, gnt0);
        if (gnt1 !== exp_gnt1)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt1 mismatch. Expected %b, got %b",
                   check_name, exp_gnt1, gnt1);
        if (gnt2 !== exp_gnt2)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt2 mismatch. Expected %b, got %b",
                   check_name, exp_gnt2, gnt2);
        if (addr_o !== exp_addr)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch. Expected 0x%h, got 0x%h",
                   check_name, exp_addr, addr_o);
        if (data_o !== exp_data)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch. Expected 0x%h, got 0x%h",
                   check_name, exp_data, data_o);
        if (stb_o !== exp_stb)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch. Expected %b, got %b",
                   check_name, exp_stb, stb_o);
        if (we_o !== exp_we)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch. Expected %b, got %b",
                   check_name, exp_we, we_o);
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // --------------------------------------------------------
    // Test scenarios
    // --------------------------------------------------------
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();
        apply_reset();

        // After reset, all grants should be deasserted
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "post_reset");

        // ====================================================
        // Scenario: master0_granted_with_request
        // Description: When master0 requests, it should be granted
        //              and its inputs should appear on outputs.
        // ====================================================
        $display("Running: master0_granted_with_request");
        // Drive master0 with known values on negedge, then wait for posedge sampling
        drive_master0(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);
        @(posedge clk);  // DUT samples new values
        @(posedge clk);  // Wait for state machine to update
        check_outputs(1'b1, 1'b0, 1'b0, 8'hAA, 8'h55, 1'b1, 1'b1, "master0_granted_with_request");
        // Deassert request to clean up for next test
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // ====================================================
        // Scenario: master0_granted_request_released
        // Description: When req0 deasserts, gnt0 deasserts and
        //              arbiter moves to REQ_1.
        // ====================================================
        $display("Running: master0_granted_request_released");
        // First, get grant for master0
        drive_master0(8'hBB, 8'hCC, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'hBB, 8'hCC, 1'b1, 1'b0, "master0_granted_request_released_granted");
        // Now deassert req0
        drive_master0(8'hBB, 8'hCC, 1'b1, 1'b0, 1'b0);
        @(posedge clk);
        @(posedge clk);
        // gnt0 should deassert, outputs should go to default (all zeros)
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "master0_granted_request_released_released");
        wait_cycles(1);

        // ====================================================
        // Scenario: grant_acquisition
        // Description: From idle, master0 request immediately
        //              results in grant and correct output selection.
        // ====================================================
        $display("Running: grant_acquisition");
        // Ensure idle
        init_masters();
        wait_cycles(2);
        // Request from master0
        drive_master0(8'h11, 8'h22, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h11, 8'h22, 1'b1, 1'b1, "grant_acquisition");
        // Cleanup
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // ====================================================
        // Scenario: grant_retention_under_contention
        // Description: While master0 holds grant, other masters
        //              request but master0 retains grant until
        //              req0 deasserts.
        // ====================================================
        $display("Running: grant_retention_under_contention");
        // Start with master0 request
        drive_master0(8'h33, 8'h44, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h33, 8'h44, 1'b1, 1'b0, "grant_retention_under_contention_granted");
        // Now assert requests from master1 and master2
        drive_master1(8'h55, 8'h66, 1'b1, 1'b1, 1'b1);
        drive_master2(8'h77, 8'h88, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        @(posedge clk);
        // Master0 should still hold grant
        check_outputs(1'b1, 1'b0, 1'b0, 8'h33, 8'h44, 1'b1, 1'b0, "grant_retention_under_contention_held");
        // Deassert master0 request
        drive_master0(8'h33, 8'h44, 1'b1, 1'b0, 1'b0);
        @(posedge clk);
        @(posedge clk);
        // Now master0 should release grant, and arbiter moves to REQ_1
        // Since master1 is requesting, it should be granted next
        check_outputs(1'b0, 1'b1, 1'b0, 8'h55, 8'h66, 1'b1, 1'b1, "grant_retention_under_contention_released_to_master1");
        // Cleanup
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // ====================================================
        // Scenario: grant_release
        // Description: Verify that after master0 releases request,
        //              gnt0 deasserts and outputs return to idle.
        // ====================================================
        $display("Running: grant_release");
        // Get grant for master0
        drive_master0(8'h99, 8'hAA, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h99, 8'hAA, 1'b1, 1'b1, "grant_release_granted");
        // Release request
        drive_master0(8'h99, 8'hAA, 1'b1, 1'b1, 1'b0);
        @(posedge clk);
        @(posedge clk);
        // Check that grant is deasserted and outputs are idle
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "grant_release_released");
        wait_cycles(1);

        // ====================================================
        // Additional corner: master0 request during reset
        // ====================================================
        $display("Running: master0_request_during_reset");
        init_masters();
        apply_reset();
        // During reset, drive master0 request on negedge
        @(negedge clk);
        addr0_i <= 8'hFF;
        data0_i <= 8'hEE;
        stb0_i  <= 1'b1;
        we0_i   <= 1'b1;
        req0    <= 1'b1;
        @(posedge clk);
        // While reset is high, grants should be 0
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0)
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] master0_request_during_reset: grants not zero during reset");
        // Release reset
        rst <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        // Now master0 should be granted
        check_outputs(1'b1, 1'b0, 1'b0, 8'hFF, 8'hEE, 1'b1, 1'b1, "master0_request_during_reset_after_reset");
        // Cleanup
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // ====================================================
        // Additional corner: master0 re-request after release
        // ====================================================
        $display("Running: master0_re_request");
        init_masters();
        wait_cycles(2);
        // Request, grant, release
        drive_master0(8'h12, 8'h34, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h12, 8'h34, 1'b1, 1'b0, "master0_re_request_first_grant");
        drive_master0(8'h12, 8'h34, 1'b1, 1'b0, 1'b0);
        @(posedge clk);
        @(posedge clk);
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "master0_re_request_release");
        // Wait a cycle, then request again
        wait_cycles(1);
        drive_master0(8'h56, 8'h78, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        @(posedge clk);
        check_outputs(1'b1, 1'b0, 1'b0, 8'h56, 8'h78, 1'b0, 1'b1, "master0_re_request_second_grant");
        // Cleanup
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(2);

        // All tests passed
        $display("PASS: [REQ_GRANT_MASTER0]");
        $finish;
    end

endmodule
