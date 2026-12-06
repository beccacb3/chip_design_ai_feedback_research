`timescale 1ns/1ps

// ===== Requirement Group: REQ_GRANT_MASTER2 =====
module tb_REQ_GRANT_MASTER2;
    reg __req_done = 1'b0;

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

    // Task to drive master 2 signals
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

    // Task to drive master 0 signals (for contention testing)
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

    // Task to drive master 1 signals (for contention testing)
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

    // Task to check that no grants are asserted
    task automatic check_no_grants();
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected no grants, got gnt0=%b gnt1=%b gnt2=%b",
                   gnt0, gnt1, gnt2); end
        end
    endtask

    // Task to check that master 2 is granted and outputs match
    task automatic check_master2_granted(
        input logic [7:0] exp_addr,
        input logic [7:0] exp_data,
        input logic       exp_stb,
        input logic       exp_we
    );
        if (gnt2 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=1, got gnt2=%b", gnt2); end
        end
        if (gnt0 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt0=0 when master2 granted, got gnt0=%b", gnt0); end
        end
        if (gnt1 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt1=0 when master2 granted, got gnt1=%b", gnt1); end
        end
        if (addr_o !== exp_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected addr_o=0x%h, got 0x%h", exp_addr, addr_o); end
        end
        if (data_o !== exp_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected data_o=0x%h, got 0x%h", exp_data, data_o); end
        end
        if (stb_o !== exp_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected stb_o=%b, got %b", exp_stb, stb_o); end
        end
        if (we_o !== exp_we) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected we_o=%b, got %b", exp_we, we_o); end
        end
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles(int n);
        repeat (n) @(posedge clk);
    endtask

    // -------------------------------------------------------------------------
    // Test procedure
    // -------------------------------------------------------------------------
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();
        apply_reset();

        // After reset, no grants should be asserted
        check_no_grants();

        // =====================================================================
        // Scenario: master2_granted_with_request
        // Description: When in GNT_2 state, the arbiter asserts gnt2, selects
        // master 2's inputs via muxSel, and holds the grant while req2 remains
        // asserted.
        // =====================================================================
        $display("Running: master2_granted_with_request");

        // Drive master 2 with a request. Since master 0 and 1 are idle,
        // the arbiter should eventually grant master 2.
        // The arbiter cycles through REQ_0, REQ_1, REQ_2. With req0=0, req1=0,
        // it will reach REQ_2 and grant master 2.
        drive_master2(8'hAA, 8'h55, 1'b1, 1'b1, 1'b1);

        // Wait enough cycles for the arbiter to cycle through states and grant
        // (worst case: REQ_0 -> REQ_1 -> REQ_2 -> GNT_2 = 4 cycles)
        wait_cycles(10);

        // Check that master 2 is granted and outputs match
        check_master2_granted(8'hAA, 8'h55, 1'b1, 1'b1);

        // Change master 2 inputs while req2 remains asserted to verify mux
        // selection updates
        drive_master2(8'hBB, 8'hCC, 1'b0, 1'b0, 1'b1);
        wait_cycles(2);
        check_master2_granted(8'hBB, 8'hCC, 1'b0, 1'b0);

        // Release request to proceed to next scenario
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(5);

        $display("PASS: master2_granted_with_request");

        // =====================================================================
        // Scenario: master2_granted_request_released
        // Description: When req2 deasserts, the arbiter deasserts gnt2 and
        // transitions to REQ_0.
        // =====================================================================
        $display("Running: master2_granted_request_released");

        // First, get into GNT_2 state again
        drive_master2(8'hDD, 8'hEE, 1'b1, 1'b0, 1'b1);
        wait_cycles(10);
        check_master2_granted(8'hDD, 8'hEE, 1'b1, 1'b0);

        // Now deassert req2
        drive_master2(8'hDD, 8'hEE, 1'b1, 1'b0, 1'b0);
        wait_cycles(2);

        // After deassertion, gnt2 should be deasserted
        if (gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=0 after req2 deasserted, got gnt2=%b", gnt2); end
        end

        // The arbiter should transition to REQ_0. Since no requests are active,
        // no grants should be asserted.
        check_no_grants();

        $display("PASS: master2_granted_request_released");

        // =====================================================================
        // Scenario: grant_acquisition
        // Description: Verify that master 2 can acquire the grant when higher
        // priority masters are not requesting.
        // =====================================================================
        $display("Running: grant_acquisition");

        // Ensure all masters idle
        init_masters();
        wait_cycles(5);
        check_no_grants();

        // Request from master 2 only
        drive_master2(8'h10, 8'h20, 1'b1, 1'b1, 1'b1);
        wait_cycles(10);
        check_master2_granted(8'h10, 8'h20, 1'b1, 1'b1);

        // Release
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(5);

        $display("PASS: grant_acquisition");

        // =====================================================================
        // Scenario: grant_retention_under_contention
        // Description: Once master 2 is granted, it retains the grant even if
        // higher priority masters (master 0 or master 1) assert their requests,
        // as long as req2 remains asserted.
        // =====================================================================
        $display("Running: grant_retention_under_contention");

        // Get master 2 granted
        drive_master2(8'h30, 8'h40, 1'b0, 1'b1, 1'b1);
        wait_cycles(10);
        check_master2_granted(8'h30, 8'h40, 1'b0, 1'b1);

        // Now assert requests from master 0 and master 1 while master 2 holds
        drive_master0(8'h50, 8'h60, 1'b1, 1'b0, 1'b1);
        drive_master1(8'h70, 8'h80, 1'b1, 1'b1, 1'b1);
        wait_cycles(5);

        // Master 2 should still be granted, outputs should still reflect master 2
        check_master2_granted(8'h30, 8'h40, 1'b0, 1'b1);

        // Change master 2 inputs to verify mux still follows master 2
        drive_master2(8'h90, 8'hA0, 1'b1, 1'b0, 1'b1);
        wait_cycles(2);
        check_master2_granted(8'h90, 8'hA0, 1'b1, 1'b0);

        // Release master 2 request
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        wait_cycles(5);

        // Now higher priority master should be granted (master 0)
        // We don't check which one specifically for this test, just that master 2 is released
        if (gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=0 after release under contention, got gnt2=%b", gnt2); end
        end

        // Clean up
        init_masters();
        wait_cycles(5);

        $display("PASS: grant_retention_under_contention");

        // =====================================================================
        // Scenario: grant_release
        // Description: Verify that when req2 is deasserted, gnt2 is deasserted
        // and the arbiter moves to REQ_0, allowing other masters to be serviced.
        // =====================================================================
        $display("Running: grant_release");

        // Get master 2 granted
        drive_master2(8'hB0, 8'hC0, 1'b1, 1'b1, 1'b1);
        wait_cycles(10);
        check_master2_granted(8'hB0, 8'hC0, 1'b1, 1'b1);

        // Deassert req2
        drive_master2(8'hB0, 8'hC0, 1'b1, 1'b1, 1'b0);
        wait_cycles(2);

        // gnt2 must be deasserted
        if (gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=0 after grant release, got gnt2=%b", gnt2); end
        end

        // Now assert req0 to verify arbiter can service master 0 (moved to REQ_0)
        drive_master0(8'hD0, 8'hE0, 1'b0, 1'b1, 1'b1);
        wait_cycles(10);

        // Master 0 should be granted
        if (gnt0 !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt0=1 after master2 release and master0 request, got gnt0=%b", gnt0); end
        end
        if (gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GRANT_MASTER2] Expected gnt2=0 when master0 granted, got gnt2=%b", gnt2); end
        end

        // Clean up
        init_masters();
        wait_cycles(5);

        $display("PASS: grant_release");

        // =====================================================================
        // All scenarios passed
        // =====================================================================
        $display("PASS: [REQ_GRANT_MASTER2]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER0 =====
module tb_REQ_OUTPUT_MUX_MASTER0;
    reg __req_done = 1'b0;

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

    // Clock generation: 10 time units period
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
        addr0_i <= 8'h00;
        data0_i <= 8'h00;
        stb0_i  <= 1'b0;
        we0_i   <= 1'b0;
        req0    <= 1'b0;

        addr1_i <= 8'h00;
        data1_i <= 8'h00;
        stb1_i  <= 1'b0;
        we1_i   <= 1'b0;
        req1    <= 1'b0;

        addr2_i <= 8'h00;
        data2_i <= 8'h00;
        stb2_i  <= 1'b0;
        we2_i   <= 1'b0;
        req2    <= 1'b0;
    endtask

    // Task to drive master 0 signals and request
    task automatic drive_master0(
        input [7:0] addr,
        input [7:0] data,
        input        stb,
        input        we
    );
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= 1'b1;
    endtask

    // Task to release master 0 request
    task automatic release_master0;
        req0    <= 1'b0;
        addr0_i <= 8'h00;
        data0_i <= 8'h00;
        stb0_i  <= 1'b0;
        we0_i   <= 1'b0;
    endtask

    // Task to check outputs against expected values
    task automatic check_outputs(
        input [7:0] exp_addr,
        input [7:0] exp_data,
        input        exp_stb,
        input        exp_we,
        input        exp_gnt0,
        input        exp_gnt1,
        input        exp_gnt2,
        input string scenario
    );
        if (addr_o !== exp_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: addr_o mismatch. Expected 0x%02h, got 0x%02h",
                   scenario, exp_addr, addr_o); end
        end
        if (data_o !== exp_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: data_o mismatch. Expected 0x%02h, got 0x%02h",
                   scenario, exp_data, data_o); end
        end
        if (stb_o !== exp_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: stb_o mismatch. Expected %b, got %b",
                   scenario, exp_stb, stb_o); end
        end
        if (we_o !== exp_we) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: we_o mismatch. Expected %b, got %b",
                   scenario, exp_we, we_o); end
        end
        if (gnt0 !== exp_gnt0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt0 mismatch. Expected %b, got %b",
                   scenario, exp_gnt0, gnt0); end
        end
        if (gnt1 !== exp_gnt1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt1 mismatch. Expected %b, got %b",
                   scenario, exp_gnt1, gnt1); end
        end
        if (gnt2 !== exp_gnt2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt2 mismatch. Expected %b, got %b",
                   scenario, exp_gnt2, gnt2); end
        end
    endtask

    // Task to wait for grant and check outputs
    task automatic wait_grant_and_check(
        input [7:0] exp_addr,
        input [7:0] exp_data,
        input        exp_stb,
        input        exp_we,
        input string scenario
    );
        integer timeout;
        logic    granted;
        granted = 1'b0;
        for (timeout = 0; timeout < 20; timeout = timeout + 1) begin
            @(posedge clk);
            if (gnt0 === 1'b1) begin
                granted = 1'b1;
                timeout = 20;  // exit loop
            end
        end
        if (!granted) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt0 not asserted within timeout", scenario); end
        end
        // Check outputs one cycle after grant
        @(posedge clk);
        check_outputs(exp_addr, exp_data, exp_stb, exp_we, 1'b1, 1'b0, 1'b0, scenario);
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();

        // Apply reset
        apply_reset();

        // After reset, check that no grants are asserted
        @(posedge clk);
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] After reset, grants not all zero"); end
        end

        // --------------------------------------------------------
        // Scenario: mux_selects_master0
        // Description: When muxSel selects master 0 (value 2'b00),
        // the arbiter forwards master 0's address, data, strobe,
        // and write-enable signals to the bus outputs.
        // --------------------------------------------------------
        begin
            // Drive master 0 with known values, read operation
            drive_master0(8'hA5, 8'h5A, 1'b1, 1'b0);
            wait_grant_and_check(8'hA5, 8'h5A, 1'b1, 1'b0, "mux_selects_master0");
            release_master0();
            // Wait for grant to deassert
            repeat (5) @(posedge clk);
        end

        // --------------------------------------------------------
        // Scenario: mux_selects_master0_with_strobe
        // Description: Verify that strobe signal is correctly
        // forwarded when master 0 is selected.
        // --------------------------------------------------------
        begin
            // Drive with strobe high
            drive_master0(8'h3C, 8'hC3, 1'b1, 1'b0);
            wait_grant_and_check(8'h3C, 8'hC3, 1'b1, 1'b0, "mux_selects_master0_with_strobe");
            release_master0();
            repeat (5) @(posedge clk);

            // Drive with strobe low
            drive_master0(8'h3C, 8'hC3, 1'b0, 1'b0);
            wait_grant_and_check(8'h3C, 8'hC3, 1'b0, 1'b0, "mux_selects_master0_with_strobe");
            release_master0();
            repeat (5) @(posedge clk);
        end

        // --------------------------------------------------------
        // Scenario: mux_selects_master0_write
        // Description: Verify that write-enable signal is correctly
        // forwarded when master 0 is selected for a write operation.
        // --------------------------------------------------------
        begin
            // Write operation
            drive_master0(8'hFF, 8'hAA, 1'b1, 1'b1);
            wait_grant_and_check(8'hFF, 8'hAA, 1'b1, 1'b1, "mux_selects_master0_write");
            release_master0();
            repeat (5) @(posedge clk);

            // Read operation (we=0) to contrast
            drive_master0(8'hFF, 8'hAA, 1'b1, 1'b0);
            wait_grant_and_check(8'hFF, 8'hAA, 1'b1, 1'b0, "mux_selects_master0_write");
            release_master0();
            repeat (5) @(posedge clk);
        end

        // --------------------------------------------------------
        // Scenario: distinct_master_data
        // Description: Verify that different data/address values
        // from master 0 are correctly forwarded, and that other
        // masters' signals do not interfere.
        // --------------------------------------------------------
        begin
            // Set other masters to different values to ensure no interference
            addr1_i <= 8'h11;
            data1_i <= 8'h22;
            stb1_i  <= 1'b1;
            we1_i   <= 1'b1;
            req1    <= 1'b0;  // Not requesting

            addr2_i <= 8'h33;
            data2_i <= 8'h44;
            stb2_i  <= 1'b1;
            we2_i   <= 1'b1;
            req2    <= 1'b0;  // Not requesting

            // Test with first set of values
            drive_master0(8'hAB, 8'hCD, 1'b1, 1'b0);
            wait_grant_and_check(8'hAB, 8'hCD, 1'b1, 1'b0, "distinct_master_data");
            release_master0();
            repeat (5) @(posedge clk);

            // Test with second set of values
            drive_master0(8'h12, 8'h34, 1'b0, 1'b1);
            wait_grant_and_check(8'h12, 8'h34, 1'b0, 1'b1, "distinct_master_data");
            release_master0();
            repeat (5) @(posedge clk);

            // Test with third set of values
            drive_master0(8'h55, 8'hAA, 1'b1, 1'b1);
            wait_grant_and_check(8'h55, 8'hAA, 1'b1, 1'b1, "distinct_master_data");
            release_master0();
            repeat (5) @(posedge clk);

            // Clean up other masters
            addr1_i <= 8'h00;
            data1_i <= 8'h00;
            stb1_i  <= 1'b0;
            we1_i   <= 1'b0;
            addr2_i <= 8'h00;
            data2_i <= 8'h00;
            stb2_i  <= 1'b0;
            we2_i   <= 1'b0;
        end

        // All checks passed
        $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_OUTPUT_MUX_MASTER1 =====
module tb_REQ_OUTPUT_MUX_MASTER1;
    reg __req_done = 1'b0;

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

    // Task to drive master 1 signals and wait for grant
    task automatic drive_master1_and_wait_grant(
        input [7:0] addr,
        input [7:0] data,
        input       stb,
        input       we
    );
        addr1_i <= addr;
        data1_i <= data;
        stb1_i  <= stb;
        we1_i   <= we;
        req1    <= 1'b1;
        // Wait for gnt1 to be asserted
        @(posedge clk);
        while (!gnt1) begin
            @(posedge clk);
        end
    endtask

    // Task to release master 1 request
    task automatic release_master1();
        req1    <= 1'b0;
        addr1_i <= 8'h00;
        data1_i <= 8'h00;
        stb1_i  <= 1'b0;
        we1_i   <= 1'b0;
        @(posedge clk);
    endtask

    // Task to check outputs against expected master 1 values
    task automatic check_outputs(
        input [7:0] exp_addr,
        input [7:0] exp_data,
        input       exp_stb,
        input       exp_we,
        input string scenario
    );
        if (addr_o !== exp_addr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] %s: addr_o mismatch. Expected %h, got %h",
                   scenario, exp_addr, addr_o); end
        end
        if (data_o !== exp_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] %s: data_o mismatch. Expected %h, got %h",
                   scenario, exp_data, data_o); end
        end
        if (stb_o !== exp_stb) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] %s: stb_o mismatch. Expected %b, got %b",
                   scenario, exp_stb, stb_o); end
        end
        if (we_o !== exp_we) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] %s: we_o mismatch. Expected %b, got %b",
                   scenario, exp_we, we_o); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        init_masters();

        // Apply reset
        apply_reset();

        // Verify reset state: no grants asserted
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] After reset, grant signals not all zero."); end
        end

        // ------------------------------------------------------------
        // Scenario: mux_selects_master1
        // Description: When muxSel selects master 1 (value 2'b01), the arbiter
        // forwards master 1's address, data, strobe, and write-enable signals
        // to the bus outputs.
        // ------------------------------------------------------------
        begin
            // Ensure no other master is requesting
            req0 <= 1'b0;
            req2 <= 1'b0;

            // Drive master 1 with specific values
            drive_master1_and_wait_grant(8'hA5, 8'h5A, 1'b1, 1'b0);

            // Check that gnt1 is asserted and others are not
            if (gnt1 !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] mux_selects_master1: gnt1 not asserted."); end
            end
            if (gnt0 !== 1'b0 || gnt2 !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] mux_selects_master1: other grant signals asserted."); end
            end

            // Check outputs match master 1 inputs
            check_outputs(8'hA5, 8'h5A, 1'b1, 1'b0, "mux_selects_master1");

            // Release master 1
            release_master1();
        end

        // ------------------------------------------------------------
        // Scenario: mux_selects_master1_with_strobe
        // Description: Verify that when master 1 is selected, the strobe
        // signal is correctly forwarded to stb_o.
        // ------------------------------------------------------------
        begin
            req0 <= 1'b0;
            req2 <= 1'b0;

            // Test with strobe high
            drive_master1_and_wait_grant(8'h3C, 8'hC3, 1'b1, 1'b0);
            check_outputs(8'h3C, 8'hC3, 1'b1, 1'b0, "mux_selects_master1_with_strobe_high");
            release_master1();

            // Test with strobe low
            drive_master1_and_wait_grant(8'h55, 8'hAA, 1'b0, 1'b0);
            check_outputs(8'h55, 8'hAA, 1'b0, 1'b0, "mux_selects_master1_with_strobe_low");
            release_master1();
        end

        // ------------------------------------------------------------
        // Scenario: mux_selects_master1_write
        // Description: Verify that when master 1 is selected, the write-enable
        // signal is correctly forwarded to we_o.
        // ------------------------------------------------------------
        begin
            req0 <= 1'b0;
            req2 <= 1'b0;

            // Test with write enable high
            drive_master1_and_wait_grant(8'h11, 8'h22, 1'b1, 1'b1);
            check_outputs(8'h11, 8'h22, 1'b1, 1'b1, "mux_selects_master1_write_high");
            release_master1();

            // Test with write enable low
            drive_master1_and_wait_grant(8'h33, 8'h44, 1'b1, 1'b0);
            check_outputs(8'h33, 8'h44, 1'b1, 1'b0, "mux_selects_master1_write_low");
            release_master1();
        end

        // ------------------------------------------------------------
        // Scenario: distinct_master_data
        // Description: Verify that when master 1 is selected, the outputs
        // reflect master 1's data and not data from other masters.
        // ------------------------------------------------------------
        begin
            // Set all masters to different values
            addr0_i <= 8'h01; data0_i <= 8'h02; stb0_i <= 1'b1; we0_i <= 1'b1;
            addr1_i <= 8'h10; data1_i <= 8'h20; stb1_i <= 1'b0; we1_i <= 1'b0;
            addr2_i <= 8'h30; data2_i <= 8'h40; stb2_i <= 1'b1; we2_i <= 1'b1;

            // Only master 1 requests
            req0 <= 1'b0;
            req1 <= 1'b1;
            req2 <= 1'b0;

            // Wait for grant
            @(posedge clk);
            while (!gnt1) begin
                @(posedge clk);
            end

            // Check that outputs match master 1, not master 0 or 2
            check_outputs(8'h10, 8'h20, 1'b0, 1'b0, "distinct_master_data");

            // Release master 1
            release_master1();
            init_masters();
        end

        // All tests passed
        $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module wishbonearb_combined_tb;
    tb_REQ_GRANT_MASTER2 u_REQ_GRANT_MASTER2();
    tb_REQ_OUTPUT_MUX_MASTER0 u_REQ_OUTPUT_MUX_MASTER0();
    tb_REQ_OUTPUT_MUX_MASTER1 u_REQ_OUTPUT_MUX_MASTER1();

    initial begin
        wait (u_REQ_GRANT_MASTER2.__req_done && u_REQ_OUTPUT_MUX_MASTER0.__req_done && u_REQ_OUTPUT_MUX_MASTER1.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
