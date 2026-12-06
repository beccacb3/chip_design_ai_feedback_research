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

    // Task: apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task: initialize all master inputs to idle
    task automatic init_masters();
        req0   <= 1'b0;
        req1   <= 1'b0;
        req2   <= 1'b0;
        addr0_i <= 8'h00;
        addr1_i <= 8'h00;
        addr2_i <= 8'h00;
        data0_i <= 8'h00;
        data1_i <= 8'h00;
        data2_i <= 8'h00;
        stb0_i  <= 1'b0;
        stb1_i  <= 1'b0;
        stb2_i  <= 1'b0;
        we0_i   <= 1'b0;
        we1_i   <= 1'b0;
        we2_i   <= 1'b0;
    endtask

    // Task: drive master2 signals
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

    // Task: drive master0 signals (for contention tests)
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

    // Task: drive master1 signals (for contention tests)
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

    // Task: check that master2 is granted and outputs match master2 inputs
    task automatic check_master2_granted(
        input logic [7:0] exp_addr,
        input logic [7:0] exp_data,
        input logic       exp_stb,
        input logic       exp_we
    );
        if (gnt2 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=1, got gnt2=%b", gnt2);
        end
        if (gnt0 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt0=0 when master2 granted, got gnt0=%b", gnt0);
        end
        if (gnt1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt1=0 when master2 granted, got gnt1=%b", gnt1);
        end
        if (addr_o !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected addr_o=0x%h, got 0x%h", exp_addr, addr_o);
        end
        if (data_o !== exp_data) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected data_o=0x%h, got 0x%h", exp_data, data_o);
        end
        if (stb_o !== exp_stb) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected stb_o=%b, got %b", exp_stb, stb_o);
        end
        if (we_o !== exp_we) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected we_o=%b, got %b", exp_we, we_o);
        end
    endtask

    // Task: check that no master is granted
    task automatic check_no_grant();
        if (gnt0 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt0=0, got gnt0=%b", gnt0);
        end
        if (gnt1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt1=0, got gnt1=%b", gnt1);
        end
        if (gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=0, got gnt2=%b", gnt2);
        end
    endtask

    // Task: wait for N clock cycles
    task automatic wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();
        apply_reset();

        // After reset, check no grants
        check_no_grant();

        // --------------------------------------------------------
        // Scenario: master2_granted_with_request
        // Description: When in GNT_2 state, the arbiter asserts gnt2,
        // selects master 2's inputs via muxSel, and holds the grant
        // while req2 remains asserted.
        // --------------------------------------------------------
        $display("Test: master2_granted_with_request");

        // Drive master2 with a request
        drive_master2(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);
        @(posedge clk);

        // The arbiter should eventually grant master2.
        // It may take a few cycles to cycle through REQ_0, REQ_1, REQ_2.
        // Wait until gnt2 is asserted or timeout.
        begin
            integer timeout;
            timeout = 0;
            while (gnt2 !== 1'b1 && timeout < 20) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (gnt2 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Timeout waiting for gnt2 assertion");
            end
        end

        // Now check that master2 is granted and outputs match
        check_master2_granted(8'hAA, 8'h55, 1'b1, 1'b1);

        // Hold request for a few cycles and verify grant is maintained
        repeat (3) begin
            @(posedge clk);
            check_master2_granted(8'hAA, 8'h55, 1'b1, 1'b1);
        end

        // Change master2 inputs while request is still asserted
        drive_master2(8'hBB, 8'hCC, 1'b0, 1'b0, 1'b1);
        @(posedge clk);
        check_master2_granted(8'hBB, 8'hCC, 1'b0, 1'b0);

        // Release request to proceed to next test
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);

        // --------------------------------------------------------
        // Scenario: master2_granted_request_released
        // Description: When req2 deasserts, the arbiter deasserts
        // gnt2 and transitions to REQ_0.
        // --------------------------------------------------------
        $display("Test: master2_granted_request_released");

        // First, get master2 granted again
        drive_master2(8'hDD, 8'hEE, 1'b1, 1'b0, 1'b1);
        begin
            integer timeout;
            timeout = 0;
            while (gnt2 !== 1'b1 && timeout < 20) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (gnt2 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Timeout waiting for gnt2 assertion (release test)");
            end
        end

        // Verify granted
        check_master2_granted(8'hDD, 8'hEE, 1'b1, 1'b0);

        // Now deassert req2
        drive_master2(8'hDD, 8'hEE, 1'b1, 1'b0, 1'b0);
        @(posedge clk);

        // After deassertion, gnt2 should be deasserted
        if (gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=0 after req2 deassertion, got gnt2=%b", gnt2);
        end

        // The arbiter should transition to REQ_0.
        // We can verify this by asserting req0 and seeing it gets granted
        // without needing to cycle through REQ_1 and REQ_2 again.
        // But first, let's check that no grants are active.
        check_no_grant();

        // --------------------------------------------------------
        // Scenario: grant_acquisition
        // Description: Verify that master2 can acquire the grant
        // when higher-priority masters are not requesting.
        // --------------------------------------------------------
        $display("Test: grant_acquisition");

        // Ensure all masters are idle
        init_masters();
        @(posedge clk);

        // Request from master2 only
        drive_master2(8'h10, 8'h20, 1'b1, 1'b1, 1'b1);
        begin
            integer timeout;
            timeout = 0;
            while (gnt2 !== 1'b1 && timeout < 20) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (gnt2 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Timeout waiting for gnt2 assertion (acquisition test)");
            end
        end
        check_master2_granted(8'h10, 8'h20, 1'b1, 1'b1);

        // Release
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);

        // --------------------------------------------------------
        // Scenario: grant_retention_under_contention
        // Description: Once master2 is granted, it retains the grant
        // even if higher-priority masters assert requests, as long as
        // req2 remains asserted.
        // --------------------------------------------------------
        $display("Test: grant_retention_under_contention");

        // Get master2 granted
        drive_master2(8'h30, 8'h40, 1'b1, 1'b0, 1'b1);
        begin
            integer timeout;
            timeout = 0;
            while (gnt2 !== 1'b1 && timeout < 20) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (gnt2 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Timeout waiting for gnt2 assertion (retention test)");
            end
        end
        check_master2_granted(8'h30, 8'h40, 1'b1, 1'b0);

        // Now assert higher-priority requests (master0 and master1)
        drive_master0(8'h01, 8'h02, 1'b1, 1'b1, 1'b1);
        drive_master1(8'h03, 8'h04, 1'b1, 1'b1, 1'b1);
        @(posedge clk);

        // Master2 should still be granted
        check_master2_granted(8'h30, 8'h40, 1'b1, 1'b0);

        // Hold for a few more cycles
        repeat (3) begin
            @(posedge clk);
            check_master2_granted(8'h30, 8'h40, 1'b1, 1'b0);
        end

        // Release master2 request
        drive_master2(8'h30, 8'h40, 1'b1, 1'b0, 1'b0);
        @(posedge clk);

        // Now master0 or master1 should be granted (not master2)
        if (gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=0 after release under contention, got gnt2=%b", gnt2);
        end

        // Clean up
        init_masters();
        @(posedge clk);

        // --------------------------------------------------------
        // Scenario: grant_release
        // Description: Verify that after releasing req2, the arbiter
        // deasserts gnt2 and moves to REQ_0, allowing other masters
        // to be serviced.
        // --------------------------------------------------------
        $display("Test: grant_release");

        // Get master2 granted
        drive_master2(8'h50, 8'h60, 1'b0, 1'b1, 1'b1);
        begin
            integer timeout;
            timeout = 0;
            while (gnt2 !== 1'b1 && timeout < 20) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (gnt2 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Timeout waiting for gnt2 assertion (release test)");
            end
        end
        check_master2_granted(8'h50, 8'h60, 1'b0, 1'b1);

        // Release req2
        drive_master2(8'h50, 8'h60, 1'b0, 1'b1, 1'b0);
        @(posedge clk);

        // gnt2 should be deasserted
        if (gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=0 after release, got gnt2=%b", gnt2);
        end

        // Now assert req0 and verify it gets granted (arbiter moved to REQ_0)
        drive_master0(8'h70, 8'h80, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        // Master0 should be granted immediately or within a cycle
        if (gnt0 !== 1'b1) begin
            @(posedge clk);
            if (gnt0 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt0=1 after master2 release (arbiter should be at REQ_0), got gnt0=%b", gnt0);
            end
        end

        // Clean up
        init_masters();
        @(posedge clk);

        // All tests passed
        $display("PASS: [REQ_GRANT_MASTER2]");
        $finish;
    end

endmodule
