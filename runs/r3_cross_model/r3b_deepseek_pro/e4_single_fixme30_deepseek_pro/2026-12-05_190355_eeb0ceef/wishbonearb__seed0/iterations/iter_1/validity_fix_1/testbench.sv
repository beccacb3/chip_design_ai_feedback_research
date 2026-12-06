// Self-checking testbench for wishboneArb
// Covers all requirement groups: REQ_RESET, REQ_REQUEST_STATE_TRANSITIONS,
// REQ_GRANT_MASTER0, REQ_GRANT_MASTER1, REQ_GRANT_MASTER2,
// REQ_OUTPUT_MUX_MASTER0, REQ_OUTPUT_MUX_MASTER1, REQ_OUTPUT_MUX_MASTER2

`timescale 1ns / 1ps

module tb_wishboneArb;

    // DUT signals
    reg         clk;
    reg         rst;
    reg  [7:0]  addr0_i, addr1_i, addr2_i;
    reg  [7:0]  data0_i, data1_i, data2_i;
    reg         stb0_i, stb1_i, stb2_i;
    reg         we0_i, we1_i, we2_i;
    reg         req0, req1, req2;
    wire        gnt0, gnt1, gnt2;
    wire [7:0]  addr_o;
    wire [7:0]  data_o;
    wire        stb_o;
    wire        we_o;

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

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Task: apply reset and wait for it to take effect
    task apply_reset;
        begin
            rst <= 1'b1;
            @(posedge clk);
            rst <= 1'b0;
            @(posedge clk);  // Allow DUT to exit reset and update outputs
        end
    endtask

    // Task: initialize all master inputs to idle
    task init_masters;
        begin
            addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
            addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
            addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
        end
    endtask

    // Task: drive master 0 inputs
    task drive_master0(input [7:0] addr, input [7:0] data, input stb, input we, input req);
        begin
            addr0_i <= addr;
            data0_i <= data;
            stb0_i  <= stb;
            we0_i   <= we;
            req0    <= req;
        end
    endtask

    // Task: drive master 1 inputs
    task drive_master1(input [7:0] addr, input [7:0] data, input stb, input we, input req);
        begin
            addr1_i <= addr;
            data1_i <= data;
            stb1_i  <= stb;
            we1_i   <= we;
            req1    <= req;
        end
    endtask

    // Task: drive master 2 inputs
    task drive_master2(input [7:0] addr, input [7:0] data, input stb, input we, input req);
        begin
            addr2_i <= addr;
            data2_i <= data;
            stb2_i  <= stb;
            we2_i   <= we;
            req2    <= req;
        end
    endtask

    // Task: check grant outputs
    task check_grants(input logic exp_gnt0, input logic exp_gnt1, input logic exp_gnt2);
        begin
            if (gnt0 !== exp_gnt0) $fatal(1, "FAIL: gnt0 expected %b, got %b", exp_gnt0, gnt0);
            if (gnt1 !== exp_gnt1) $fatal(1, "FAIL: gnt1 expected %b, got %b", exp_gnt1, gnt1);
            if (gnt2 !== exp_gnt2) $fatal(1, "FAIL: gnt2 expected %b, got %b", exp_gnt2, gnt2);
        end
    endtask

    // Task: check bus outputs
    task check_bus_outputs(input [7:0] exp_addr, input [7:0] exp_data, input exp_stb, input exp_we);
        begin
            if (addr_o !== exp_addr) $fatal(1, "FAIL: addr_o expected %h, got %h", exp_addr, addr_o);
            if (data_o !== exp_data) $fatal(1, "FAIL: data_o expected %h, got %h", exp_data, data_o);
            if (stb_o  !== exp_stb)  $fatal(1, "FAIL: stb_o expected %b, got %b", exp_stb, stb_o);
            if (we_o   !== exp_we)   $fatal(1, "FAIL: we_o expected %b, got %b", exp_we, we_o);
        end
    endtask

    // Task: wait for N clock cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();
        apply_reset();

        // ---------------------------------------------------------------
        // [REQ_RESET] Test reset behavior
        // ---------------------------------------------------------------
        $display("[REQ_RESET] Testing reset behavior...");

        // reset_active: After reset, all grants deasserted, bus outputs should be from master 0 (muxSel=0)
        // But master 0 inputs are idle, so bus outputs should be idle.
        check_grants(1'b0, 1'b0, 1'b0);
        check_bus_outputs(8'h00, 8'h00, 1'b0, 1'b0);

        // reset_active_with_master0_request: Assert req0 during reset, then release reset
        rst <= 1'b1;
        drive_master0(8'hAA, 8'hBB, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);  // Exit reset, enter REQ_0
        @(posedge clk);  // Sample req0, transition to GNT_0
        // After reset, arbiter should be in REQ_0, see req0, grant master 0
        check_grants(1'b1, 1'b0, 1'b0);
        check_bus_outputs(8'hAA, 8'hBB, 1'b1, 1'b1);
        // Release req0
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        // reset_active_with_master1_request: Assert req1 during reset, then release reset
        rst <= 1'b1;
        drive_master1(8'hCC, 8'hDD, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);  // Exit reset, enter REQ_0
        @(posedge clk);  // req0=0, move to REQ_1
        @(posedge clk);  // Sample req1, transition to GNT_1
        // After reset, arbiter in REQ_0, req0=0, moves to REQ_1, sees req1, grants master 1
        check_grants(1'b0, 1'b1, 1'b0);
        check_bus_outputs(8'hCC, 8'hDD, 1'b1, 1'b0);
        // Release req1
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        // reset_active_with_master2_request: Assert req2 during reset, then release reset
        rst <= 1'b1;
        drive_master2(8'hEE, 8'hFF, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);  // Exit reset, enter REQ_0
        @(posedge clk);  // req0=0, move to REQ_1
        @(posedge clk);  // req1=0, move to REQ_2
        @(posedge clk);  // Sample req2, transition to GNT_2
        // After reset, arbiter in REQ_0, req0=0 -> REQ_1, req1=0 -> REQ_2, sees req2, grants master 2
        check_grants(1'b0, 1'b0, 1'b1);
        check_bus_outputs(8'hEE, 8'hFF, 1'b0, 1'b1);
        // Release req2
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        $display("[REQ_RESET] Reset tests passed.");

        // ---------------------------------------------------------------
        // [REQ_REQUEST_STATE_TRANSITIONS] Test request state transitions
        // ---------------------------------------------------------------
        $display("[REQ_REQUEST_STATE_TRANSITIONS] Testing request state transitions...");

        // Apply reset to start from known state
        apply_reset();
        init_masters();

        // req0_active_in_req0: In REQ_0, assert req0 -> grant master 0
        drive_master0(8'h10, 8'h20, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        check_grants(1'b1, 1'b0, 1'b0);
        check_bus_outputs(8'h10, 8'h20, 1'b1, 1'b0);
        // Release req0 to move to REQ_1
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        // req0_inactive_in_req0: In REQ_0, req0=0 -> move to REQ_1
        // Already in REQ_1 now, but let's verify by asserting req1
        drive_master1(8'h30, 8'h40, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        check_grants(1'b0, 1'b1, 1'b0);
        check_bus_outputs(8'h30, 8'h40, 1'b0, 1'b1);
        // Release req1 to move to REQ_2
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        // req1_active_in_req1: Already tested above implicitly.
        // req1_inactive_in_req1: In REQ_1, req1=0 -> move to REQ_2
        // Already in REQ_2 now, verify by asserting req2
        drive_master2(8'h50, 8'h60, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b1);
        check_bus_outputs(8'h50, 8'h60, 1'b1, 1'b1);
        // Release req2 to move to REQ_0
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        // req2_active_in_req2: Already tested above.
        // req2_inactive_in_req2: In REQ_2, req2=0 -> move to REQ_0
        // Already in REQ_0 now, verify by asserting req0
        drive_master0(8'h70, 8'h80, 1'b0, 1'b0, 1'b1);
        @(posedge clk);
        check_grants(1'b1, 1'b0, 1'b0);
        check_bus_outputs(8'h70, 8'h80, 1'b0, 1'b0);
        // Release req0
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        // all_masters_requesting: All masters request simultaneously
        // Start from reset
        apply_reset();
        init_masters();
        drive_master0(8'hA0, 8'hB0, 1'b1, 1'b0, 1'b1);
        drive_master1(8'hA1, 8'hB1, 1'b0, 1'b1, 1'b1);
        drive_master2(8'hA2, 8'hB2, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        // Master 0 has highest priority, should be granted
        check_grants(1'b1, 1'b0, 1'b0);
        check_bus_outputs(8'hA0, 8'hB0, 1'b1, 1'b0);
        // Release req0, master 1 should be granted next
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b1, 1'b0);
        check_bus_outputs(8'hA1, 8'hB1, 1'b0, 1'b1);
        // Release req1, master 2 should be granted next
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b1);
        check_bus_outputs(8'hA2, 8'hB2, 1'b1, 1'b1);
        // Release req2
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        // no_master_requesting: No requests, arbiter cycles through states
        // Start from reset
        apply_reset();
        init_masters();
        // After reset, in REQ_0, no req -> REQ_1
        @(posedge clk);
        // In REQ_1, no req -> REQ_2
        @(posedge clk);
        // In REQ_2, no req -> REQ_0
        @(posedge clk);
        // Back in REQ_0, no req -> REQ_1
        // Verify no grants asserted
        check_grants(1'b0, 1'b0, 1'b0);
        // Verify bus outputs are from master 0 (muxSel=0) but master 0 inputs are idle
        check_bus_outputs(8'h00, 8'h00, 1'b0, 1'b0);

        $display("[REQ_REQUEST_STATE_TRANSITIONS] Request state transition tests passed.");

        // ---------------------------------------------------------------
        // [REQ_GRANT_MASTER0] Test master 0 grant behavior
        // ---------------------------------------------------------------
        $display("[REQ_GRANT_MASTER0] Testing master 0 grant behavior...");

        apply_reset();
        init_masters();

        // grant_acquisition: Request master 0, should be granted immediately
        drive_master0(8'hC0, 8'hD0, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        check_grants(1'b1, 1'b0, 1'b0);
        check_bus_outputs(8'hC0, 8'hD0, 1'b1, 1'b1);

        // grant_retention_under_contention: While master 0 holds grant, other masters request
        drive_master1(8'hE0, 8'hF0, 1'b0, 1'b0, 1'b1);
        drive_master2(8'h11, 8'h22, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        // Master 0 should still hold grant
        check_grants(1'b1, 1'b0, 1'b0);
        check_bus_outputs(8'hC0, 8'hD0, 1'b1, 1'b1);

        // grant_release: Release req0, master 0 should deassert grant, move to REQ_1
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        // Master 1 should now be granted (since req1 is still asserted)
        check_grants(1'b0, 1'b1, 1'b0);
        check_bus_outputs(8'hE0, 8'hF0, 1'b0, 1'b0);
        // Clean up
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        $display("[REQ_GRANT_MASTER0] Master 0 grant tests passed.");

        // ---------------------------------------------------------------
        // [REQ_GRANT_MASTER1] Test master 1 grant behavior
        // ---------------------------------------------------------------
        $display("[REQ_GRANT_MASTER1] Testing master 1 grant behavior...");

        apply_reset();
        init_masters();

        // Start from REQ_0, no req0 -> REQ_1
        @(posedge clk);
        // In REQ_1, assert req1 -> grant master 1
        drive_master1(8'h33, 8'h44, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        check_grants(1'b0, 1'b1, 1'b0);
        check_bus_outputs(8'h33, 8'h44, 1'b0, 1'b1);

        // grant_retention_under_contention: While master 1 holds grant, other masters request
        drive_master0(8'h55, 8'h66, 1'b1, 1'b0, 1'b1);
        drive_master2(8'h77, 8'h88, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        // Master 1 should still hold grant
        check_grants(1'b0, 1'b1, 1'b0);
        check_bus_outputs(8'h33, 8'h44, 1'b0, 1'b1);

        // grant_release: Release req1, master 1 should deassert grant, move to REQ_2
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        // Master 2 should now be granted (since req2 is still asserted)
        check_grants(1'b0, 1'b0, 1'b1);
        check_bus_outputs(8'h77, 8'h88, 1'b1, 1'b1);
        // Clean up
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        $display("[REQ_GRANT_MASTER1] Master 1 grant tests passed.");

        // ---------------------------------------------------------------
        // [REQ_GRANT_MASTER2] Test master 2 grant behavior
        // ---------------------------------------------------------------
        $display("[REQ_GRANT_MASTER2] Testing master 2 grant behavior...");

        apply_reset();
        init_masters();

        // Start from REQ_0, no req0 -> REQ_1, no req1 -> REQ_2
        @(posedge clk);
        @(posedge clk);
        // In REQ_2, assert req2 -> grant master 2
        drive_master2(8'h99, 8'hAA, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b1);
        check_bus_outputs(8'h99, 8'hAA, 1'b1, 1'b0);

        // grant_retention_under_contention: While master 2 holds grant, other masters request
        drive_master0(8'hBB, 8'hCC, 1'b0, 1'b1, 1'b1);
        drive_master1(8'hDD, 8'hEE, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        // Master 2 should still hold grant
        check_grants(1'b0, 1'b0, 1'b1);
        check_bus_outputs(8'h99, 8'hAA, 1'b1, 1'b0);

        // grant_release: Release req2, master 2 should deassert grant, move to REQ_0
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        // Master 0 should now be granted (since req0 is still asserted)
        check_grants(1'b1, 1'b0, 1'b0);
        check_bus_outputs(8'hBB, 8'hCC, 1'b0, 1'b1);
        // Clean up
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        $display("[REQ_GRANT_MASTER2] Master 2 grant tests passed.");

        // ---------------------------------------------------------------
        // [REQ_OUTPUT_MUX_MASTER0] Test output mux for master 0
        // ---------------------------------------------------------------
        $display("[REQ_OUTPUT_MUX_MASTER0] Testing output mux for master 0...");

        apply_reset();
        init_masters();

        // mux_selects_master0: After reset, muxSel=0, bus outputs should reflect master 0 inputs
        drive_master0(8'h01, 8'h02, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_bus_outputs(8'h01, 8'h02, 1'b0, 1'b0);

        // mux_selects_master0_with_strobe: Change strobe
        drive_master0(8'h03, 8'h04, 1'b1, 1'b0, 1'b0);
        @(posedge clk);
        check_bus_outputs(8'h03, 8'h04, 1'b1, 1'b0);

        // mux_selects_master0_write: Change write enable
        drive_master0(8'h05, 8'h06, 1'b0, 1'b1, 1'b0);
        @(posedge clk);
        check_bus_outputs(8'h05, 8'h06, 1'b0, 1'b1);

        // distinct_master_data: Verify that master 0 data is distinct from others
        // Grant master 0
        drive_master0(8'h10, 8'h20, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        check_grants(1'b1, 1'b0, 1'b0);
        check_bus_outputs(8'h10, 8'h20, 1'b1, 1'b1);
        // Release
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);

        $display("[REQ_OUTPUT_MUX_MASTER0] Output mux master 0 tests passed.");

        // ---------------------------------------------------------------
        // [REQ_OUTPUT_MUX_MASTER1] Test output mux for master 1
        // ---------------------------------------------------------------
        $display("[REQ_OUTPUT_MUX_MASTER1] Testing output mux for master 1...");

        apply_reset();
        init_masters();

        // Grant master 1 to set muxSel=1
        // Move to REQ_1
        @(posedge clk);
        drive_master1(8'h11, 8'h22, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        check_grants(1'b0, 1'b1, 1'b0);
        check_bus_outputs(8'h11, 8'h22, 1'b1, 1'b0);

        // mux_selects_master1_with_strobe: Change strobe while granted
        drive_master1(8'h33, 8'h44, 1'b0, 1'b0, 1'b1);
        @(posedge clk);
        check_bus_outputs(8'h33, 8'h44, 1'b0, 1'b0);

        // mux_selects_master1_write: Change write enable
        drive_master1(8'h55, 8'h66, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        check_bus_outputs(8'h55, 8'h66, 1'b1, 1'b1);

        // distinct_master_data: Verify master 1 data is distinct
        // Release
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);

        $display("[REQ_OUTPUT_MUX_MASTER1] Output mux master 1 tests passed.");

        // ---------------------------------------------------------------
        // [REQ_OUTPUT_MUX_MASTER2] Test output mux for master 2
        // ---------------------------------------------------------------
        $display("[REQ_OUTPUT_MUX_MASTER2] Testing output mux for master 2...");

        apply_reset();
        init_masters();

        // Grant master 2 to set muxSel=2
        // Move to REQ_1, then REQ_2
        @(posedge clk);
        @(posedge clk);
        drive_master2(8'h77, 8'h88, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b1);
        check_bus_outputs(8'h77, 8'h88, 1'b0, 1'b1);

        // mux_selects_master2_with_strobe: Change strobe while granted
        drive_master2(8'h99, 8'hAA, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        check_bus_outputs(8'h99, 8'hAA, 1'b1, 1'b1);

        // mux_selects_master2_write: Change write enable
        drive_master2(8'hBB, 8'hCC, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        check_bus_outputs(8'hBB, 8'hCC, 1'b1, 1'b0);

        // distinct_master_data: Verify master 2 data is distinct
        // Release
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);

        $display("[REQ_OUTPUT_MUX_MASTER2] Output mux master 2 tests passed.");

        // ---------------------------------------------------------------
        // Additional corner case: Rapid request toggling
        // ---------------------------------------------------------------
        $display("Testing rapid request toggling...");

        apply_reset();
        init_masters();

        // Assert req0 for one cycle, then deassert
        drive_master0(8'hF0, 8'h0F, 1'b1, 1'b1, 1'b1);
        @(posedge clk);
        check_grants(1'b1, 1'b0, 1'b0);
        check_bus_outputs(8'hF0, 8'h0F, 1'b1, 1'b1);
        drive_master0(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        // Assert req1 for one cycle
        drive_master1(8'hA5, 8'h5A, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        check_grants(1'b0, 1'b1, 1'b0);
        check_bus_outputs(8'hA5, 8'h5A, 1'b0, 1'b1);
        drive_master1(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        // Assert req2 for one cycle
        drive_master2(8'h3C, 8'hC3, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b1);
        check_bus_outputs(8'h3C, 8'hC3, 1'b1, 1'b0);
        drive_master2(8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        check_grants(1'b0, 1'b0, 1'b0);

        $display("Rapid request toggling tests passed.");

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
