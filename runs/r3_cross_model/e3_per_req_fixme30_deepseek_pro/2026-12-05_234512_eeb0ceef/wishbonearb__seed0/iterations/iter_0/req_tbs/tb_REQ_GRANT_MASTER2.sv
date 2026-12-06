module tb_REQ_GRANT_MASTER2;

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

    // Task to drive master2 signals and check outputs
    task automatic check_master2_granted(
        input [7:0] addr_val,
        input [7:0] data_val,
        input       stb_val,
        input       we_val
    );
        // Drive master2 inputs
        addr2_i <= addr_val;
        data2_i <= data_val;
        stb2_i  <= stb_val;
        we2_i   <= we_val;
        req2    <= 1'b1;

        @(posedge clk);

        // Check grant signal
        if (gnt2 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not asserted when req2 is active");
        end
        // Check other grants are deasserted
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Other grant signals asserted while master2 granted");
        end
        // Check mux outputs reflect master2 inputs
        if (addr_o !== addr_val) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] addr_o mismatch. Expected %h, got %h", addr_val, addr_o);
        end
        if (data_o !== data_val) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] data_o mismatch. Expected %h, got %h", data_val, data_o);
        end
        if (stb_o !== stb_val) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] stb_o mismatch. Expected %b, got %b", stb_val, stb_o);
        end
        if (we_o !== we_val) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] we_o mismatch. Expected %b, got %b", we_val, we_o);
        end
    endtask

    // Task to release master2 request and check transition
    task automatic release_master2_and_check();
        req2 <= 1'b0;
        @(posedge clk);

        // After deassertion, gnt2 should be low
        if (gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not deasserted after req2 deassertion");
        end
        // Check that outputs are not driven by master2 anymore (should be idle or next master)
        // At this point, no other requests are active, so outputs should be zero/idle
        if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 1'b0 || we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs not idle after master2 releases bus");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: master2_granted_with_request
        // Description: When in GNT_2 state, the arbiter asserts gnt2,
        // selects master 2's inputs via muxSel, and holds the grant
        // while req2 remains asserted.
        // ------------------------------------------------------------
        $display("Running: master2_granted_with_request");
        // First, ensure we can reach GNT_2 by requesting only master2
        check_master2_granted(8'hAA, 8'h55, 1'b1, 1'b1);
        // Hold for a few cycles to verify retention
        repeat(3) begin
            @(posedge clk);
            if (gnt2 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 deasserted while req2 still active");
            end
            if (addr_o !== 8'hAA || data_o !== 8'h55 || stb_o !== 1'b1 || we_o !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs changed while master2 holds grant");
            end
        end
        // Release and check
        release_master2_and_check();

        // ------------------------------------------------------------
        // Scenario: master2_granted_request_released
        // Description: When req2 deasserts, the arbiter deasserts gnt2
        // and transitions to REQ_0.
        // ------------------------------------------------------------
        $display("Running: master2_granted_request_released");
        // Already covered by release_master2_and_check above.
        // Additional explicit check: after release, a new request from master0
        // should be granted immediately (proves transition to REQ_0).
        req0 <= 1'b1;
        addr0_i <= 8'h0F;
        data0_i <= 8'hF0;
        stb0_i  <= 1'b1;
        we0_i   <= 1'b0;
        @(posedge clk);
        if (gnt0 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] After master2 release, master0 not granted (REQ_0 transition failed)");
        end
        if (addr_o !== 8'h0F || data_o !== 8'hF0 || stb_o !== 1'b1 || we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master0 outputs not selected after master2 release");
        end
        // Clean up
        req0 <= 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Scenario: grant_acquisition
        // Description: Verify that master2 can acquire the grant when
        // no higher priority masters are requesting.
        // ------------------------------------------------------------
        $display("Running: grant_acquisition");
        // Ensure all requests are off
        init_masters();
        @(posedge clk);
        // Request from master2
        req2 <= 1'b1;
        addr2_i <= 8'h22;
        data2_i <= 8'h33;
        stb2_i  <= 1'b1;
        we2_i   <= 1'b0;
        @(posedge clk);
        if (gnt2 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 failed to acquire grant when no other requests");
        end
        if (addr_o !== 8'h22 || data_o !== 8'h33 || stb_o !== 1'b1 || we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 outputs not selected on grant acquisition");
        end
        // Release
        req2 <= 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Scenario: grant_retention_under_contention
        // Description: While master2 holds the grant, higher priority
        // masters request but master2 retains grant until it releases.
        // ------------------------------------------------------------
        $display("Running: grant_retention_under_contention");
        init_masters();
        @(posedge clk);
        // Master2 acquires grant
        req2 <= 1'b1;
        addr2_i <= 8'h44;
        data2_i <= 8'h55;
        stb2_i  <= 1'b1;
        we2_i   <= 1'b1;
        @(posedge clk);
        if (gnt2 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 failed to acquire grant before contention test");
        end
        // Now assert higher priority requests
        req0 <= 1'b1;
        req1 <= 1'b1;
        addr0_i <= 8'hFF;
        data0_i <= 8'hEE;
        stb0_i  <= 1'b1;
        we0_i   <= 1'b0;
        addr1_i <= 8'hDD;
        data1_i <= 8'hCC;
        stb1_i  <= 1'b1;
        we1_i   <= 1'b0;
        @(posedge clk);
        // Master2 should still hold grant
        if (gnt2 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 lost grant under higher priority contention");
        end
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Higher priority master granted while master2 holds grant");
        end
        // Outputs must still reflect master2
        if (addr_o !== 8'h44 || data_o !== 8'h55 || stb_o !== 1'b1 || we_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs changed under contention while master2 holds grant");
        end
        // Now release master2
        req2 <= 1'b0;
        @(posedge clk);
        if (gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not deasserted after release under contention");
        end
        // After release, highest priority (master0) should be granted next cycle
        @(posedge clk);
        if (gnt0 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master0 not granted after master2 release under contention");
        end
        // Clean up
        req0 <= 1'b0;
        req1 <= 1'b0;
        @(posedge clk);

        // ------------------------------------------------------------
        // Scenario: grant_release
        // Description: Verify that when req2 deasserts, gnt2 deasserts
        // and arbiter moves to REQ_0 (already partially covered, but
        // do a standalone check with no other requests).
        // ------------------------------------------------------------
        $display("Running: grant_release");
        init_masters();
        @(posedge clk);
        // Acquire grant
        req2 <= 1'b1;
        addr2_i <= 8'h77;
        data2_i <= 8'h88;
        stb2_i  <= 1'b0;
        we2_i   <= 1'b0;
        @(posedge clk);
        if (gnt2 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 failed to acquire grant for release test");
        end
        // Release
        req2 <= 1'b0;
        @(posedge clk);
        if (gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] gnt2 not deasserted on release");
        end
        // Check that outputs are idle
        if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 1'b0 || we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Outputs not idle after master2 release");
        end
        // Verify that a subsequent request from master2 can be granted again
        req2 <= 1'b1;
        addr2_i <= 8'h99;
        data2_i <= 8'hAA;
        stb2_i  <= 1'b1;
        we2_i   <= 1'b1;
        @(posedge clk);
        if (gnt2 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 failed to re-acquire grant after release");
        end
        if (addr_o !== 8'h99 || data_o !== 8'hAA || stb_o !== 1'b1 || we_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Master2 outputs incorrect on re-acquisition");
        end
        // Final cleanup
        req2 <= 1'b0;
        @(posedge clk);

        // All tests passed
        $display("PASS: [REQ_GRANT_MASTER2]");
        $finish;
    end

endmodule
