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

    // Task to drive master 0 signals on negedge to avoid races
    task automatic drive_master0(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic       stb,
        input logic       we,
        input logic       req
    );
        @(negedge clk);
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= req;
    endtask

    // Task to drive master 1 signals on negedge to avoid races
    task automatic drive_master1(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic       stb,
        input logic       we,
        input logic       req
    );
        @(negedge clk);
        addr1_i <= addr;
        data1_i <= data;
        stb1_i  <= stb;
        we1_i   <= we;
        req1    <= req;
    endtask

    // Task to drive master 2 signals on negedge to avoid races
    task automatic drive_master2(
        input logic [7:0] addr,
        input logic [7:0] data,
        input logic       stb,
        input logic       we,
        input logic       req
    );
        @(negedge clk);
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
        input string      scenario
    );
        if (gnt0 !== exp_gnt0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt0 mismatch. Expected %b, got %b", scenario, exp_gnt0, gnt0);
        end
        if (gnt1 !== exp_gnt1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt1 mismatch. Expected %b, got %b", scenario, exp_gnt1, gnt1);
        end
        if (gnt2 !== exp_gnt2) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: gnt2 mismatch. Expected %b, got %b", scenario, exp_gnt2, gnt2);
        end
        if (addr_o !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: addr_o mismatch. Expected 0x%h, got 0x%h", scenario, exp_addr, addr_o);
        end
        if (data_o !== exp_data) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: data_o mismatch. Expected 0x%h, got 0x%h", scenario, exp_data, data_o);
        end
        if (stb_o !== exp_stb) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: stb_o mismatch. Expected %b, got %b", scenario, exp_stb, stb_o);
        end
        if (we_o !== exp_we) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] %s: we_o mismatch. Expected %b, got %b", scenario, exp_we, we_o);
        end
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

        // After reset, all grants should be deasserted
        check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "after_reset");

        // =============================================
        // Scenario: master0_granted_with_request
        // Description: When in GNT_0 state, the arbiter asserts gnt0, selects master 0's inputs via muxSel,
        //              and holds the grant while req0 remains asserted.
        // =============================================
        begin
            // Drive master 0 with a request (on negedge, sampled on next posedge)
            drive_master0(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);
            @(posedge clk); // DUT samples req0=1 here
            // One cycle later, grant should be asserted
            check_outputs(1'b1, 1'b0, 1'b0, 8'hAA, 8'h55, 1'b1, 1'b1, "master0_granted_with_request");

            // Hold request for a few cycles and verify grant is retained
            repeat (3) begin
                @(posedge clk);
                check_outputs(1'b1, 1'b0, 1'b0, 8'hAA, 8'h55, 1'b1, 1'b1, "master0_granted_with_request_hold");
            end

            // Change master 0 inputs while request is still asserted
            drive_master0(8'hBB, 8'h66, 1'b0, 1'b0, 1'b1);
            @(posedge clk);
            check_outputs(1'b1, 1'b0, 1'b0, 8'hBB, 8'h66, 1'b0, 1'b0, "master0_granted_with_request_input_change");
        end

        // =============================================
        // Scenario: master0_granted_request_released
        // Description: When req0 deasserts, the arbiter deasserts gnt0 and transitions to REQ_1.
        // =============================================
        begin
            // Deassert req0
            drive_master0(8'hBB, 8'h66, 1'b0, 1'b0, 1'b0);
            @(posedge clk); // DUT samples req0=0 here
            // One cycle later, gnt0 should be deasserted, outputs should reflect idle
            check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "master0_granted_request_released");
        end

        // =============================================
        // Scenario: grant_acquisition
        // Description: Verify that master 0 acquires the grant when it is the only requester.
        // =============================================
        begin
            // Ensure all masters are idle
            init_masters();
            wait_cycles(2);

            // Assert req0
            drive_master0(8'hCC, 8'h77, 1'b1, 1'b0, 1'b1);
            @(posedge clk); // DUT samples req0=1
            check_outputs(1'b1, 1'b0, 1'b0, 8'hCC, 8'h77, 1'b1, 1'b0, "grant_acquisition");

            // Release req0
            drive_master0(8'hCC, 8'h77, 1'b1, 1'b0, 1'b0);
            @(posedge clk); // DUT samples req0=0
            check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "grant_acquisition_release");
        end

        // =============================================
        // Scenario: grant_retention_under_contention
        // Description: When master 0 is granted and other masters also request,
        //              master 0 retains the grant as long as req0 is asserted.
        // =============================================
        begin
            // Assert req0
            drive_master0(8'hDD, 8'h88, 1'b1, 1'b1, 1'b1);
            @(posedge clk); // DUT samples req0=1
            check_outputs(1'b1, 1'b0, 1'b0, 8'hDD, 8'h88, 1'b1, 1'b1, "grant_retention_under_contention_m0_granted");

            // While master 0 holds request, assert req1 and req2
            drive_master1(8'h11, 8'h22, 1'b1, 1'b0, 1'b1);
            drive_master2(8'h33, 8'h44, 1'b0, 1'b1, 1'b1);
            @(posedge clk); // DUT samples req1=1, req2=1, but req0 still 1
            // Master 0 should still be granted (highest priority, still requesting)
            check_outputs(1'b1, 1'b0, 1'b0, 8'hDD, 8'h88, 1'b1, 1'b1, "grant_retention_under_contention_m0_holds");

            // Hold for a few more cycles
            repeat (2) begin
                @(posedge clk);
                check_outputs(1'b1, 1'b0, 1'b0, 8'hDD, 8'h88, 1'b1, 1'b1, "grant_retention_under_contention_m0_holds_extra");
            end

            // Release req0, master 1 should then be granted (next priority)
            drive_master0(8'hDD, 8'h88, 1'b1, 1'b1, 1'b0);
            @(posedge clk); // DUT samples req0=0, req1=1, req2=1
            // Now master 1 should be granted
            check_outputs(1'b0, 1'b1, 1'b0, 8'h11, 8'h22, 1'b1, 1'b0, "grant_retention_under_contention_m1_granted");

            // Clean up: release all requests
            init_masters();
            wait_cycles(2);
        end

        // =============================================
        // Scenario: grant_release
        // Description: Verify that when req0 is deasserted, gnt0 is deasserted
        //              and the arbiter moves to the next state (REQ_1).
        // =============================================
        begin
            // Assert req0
            drive_master0(8'hEE, 8'h99, 1'b0, 1'b1, 1'b1);
            @(posedge clk); // DUT samples req0=1
            check_outputs(1'b1, 1'b0, 1'b0, 8'hEE, 8'h99, 1'b0, 1'b1, "grant_release_m0_granted");

            // Deassert req0
            drive_master0(8'hEE, 8'h99, 1'b0, 1'b1, 1'b0);
            @(posedge clk); // DUT samples req0=0
            // gnt0 should be deasserted
            check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "grant_release_m0_released");

            // Now assert req1 to verify arbiter moved to REQ_1 and can grant master 1
            drive_master1(8'hFF, 8'hAA, 1'b1, 1'b0, 1'b1);
            @(posedge clk); // DUT samples req1=1
            check_outputs(1'b0, 1'b1, 1'b0, 8'hFF, 8'hAA, 1'b1, 1'b0, "grant_release_m1_granted_after_m0");

            // Clean up
            init_masters();
            wait_cycles(2);
        end

        // =============================================
        // Additional corner case: Reset during grant
        // =============================================
        begin
            // Assert req0
            drive_master0(8'h10, 8'h20, 1'b1, 1'b1, 1'b1);
            @(posedge clk); // DUT samples req0=1
            check_outputs(1'b1, 1'b0, 1'b0, 8'h10, 8'h20, 1'b1, 1'b1, "reset_during_grant_before");

            // Apply reset
            rst <= 1'b1;
            @(posedge clk);
            // During reset, outputs should be deasserted
            check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "reset_during_grant_asserted");

            rst <= 1'b0;
            @(posedge clk);
            // After reset, outputs should remain deasserted
            check_outputs(1'b0, 1'b0, 1'b0, 8'h00, 8'h00, 1'b0, 1'b0, "reset_during_grant_released");

            // Clean up
            init_masters();
            wait_cycles(2);
        end

        // All tests passed
        $display("PASS: [REQ_GRANT_MASTER0]");
        $finish;
    end

endmodule
