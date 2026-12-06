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
    wishboneArb u_dut (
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

    // Task: apply reset with proper duration and settling time
    task apply_reset();
        rst <= 1'b1;
        repeat (3) @(posedge clk);
        rst <= 1'b0;
        repeat (2) @(posedge clk);
    endtask

    // Task: initialize all inputs to known values
    task init_inputs();
        addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
        addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
        addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
    endtask

    // Task: set master inputs using nonblocking assignments on negedge
    // to avoid race conditions with DUT sampling on posedge.
    task set_master(int m, bit [7:0] addr, bit [7:0] data, bit stb, bit we, bit req);
        case (m)
            0: begin addr0_i <= addr; data0_i <= data; stb0_i <= stb; we0_i <= we; req0 <= req; end
            1: begin addr1_i <= addr; data1_i <= data; stb1_i <= stb; we1_i <= we; req1 <= req; end
            2: begin addr2_i <= addr; data2_i <= data; stb2_i <= stb; we2_i <= we; req2 <= req; end
        endcase
        @(negedge clk);
    endtask

    // Task: check grant outputs
    task check_grants(bit exp_gnt0, exp_gnt1, exp_gnt2, string reason);
        if (gnt0 !== exp_gnt0) $fatal(1, "FAIL [%s]: gnt0 expected %b, got %b", reason, exp_gnt0, gnt0);
        if (gnt1 !== exp_gnt1) $fatal(1, "FAIL [%s]: gnt1 expected %b, got %b", reason, exp_gnt1, gnt1);
        if (gnt2 !== exp_gnt2) $fatal(1, "FAIL [%s]: gnt2 expected %b, got %b", reason, exp_gnt2, gnt2);
    endtask

    // Task: check mux outputs
    task check_mux_outputs(bit [7:0] exp_addr, bit [7:0] exp_data, bit exp_stb, bit exp_we, string reason);
        if (addr_o !== exp_addr) $fatal(1, "FAIL [%s]: addr_o expected %h, got %h", reason, exp_addr, addr_o);
        if (data_o !== exp_data) $fatal(1, "FAIL [%s]: data_o expected %h, got %h", reason, exp_data, data_o);
        if (stb_o  !== exp_stb)  $fatal(1, "FAIL [%s]: stb_o expected %b, got %b", reason, exp_stb, stb_o);
        if (we_o   !== exp_we)   $fatal(1, "FAIL [%s]: we_o expected %b, got %b", reason, exp_we, we_o);
    endtask

    // Task: wait for N clock cycles (posedge to posedge)
    task wait_cycles(int n);
        repeat (n) @(posedge clk);
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    // [REQ_RESET] Test reset behavior
    task test_reset();
        string reason;
        // Scenario: reset_active
        init_inputs();
        apply_reset();
        reason = "REQ_RESET:reset_active";
        check_grants(1'b0, 1'b0, 1'b0, reason);
        // After reset, muxSel should be 0 (master 0), but no grant asserted.
        // The specification does not require outputs to reflect master 0 inputs
        // when no grant is active. We only check grants are deasserted.

        // Scenario: reset_active_with_master0_request
        init_inputs();
        set_master(0, 8'hAA, 8'hBB, 1'b1, 1'b1, 1'b1);
        apply_reset();
        reason = "REQ_RESET:reset_active_with_master0_request";
        check_grants(1'b0, 1'b0, 1'b0, reason);

        // Scenario: reset_active_with_master1_request
        init_inputs();
        set_master(1, 8'hCC, 8'hDD, 1'b1, 1'b1, 1'b1);
        apply_reset();
        reason = "REQ_RESET:reset_active_with_master1_request";
        check_grants(1'b0, 1'b0, 1'b0, reason);

        // Scenario: reset_active_with_master2_request
        init_inputs();
        set_master(2, 8'hEE, 8'hFF, 1'b1, 1'b1, 1'b1);
        apply_reset();
        reason = "REQ_RESET:reset_active_with_master2_request";
        check_grants(1'b0, 1'b0, 1'b0, reason);
    endtask

    // [REQ_REQUEST_STATE_TRANSITIONS] Test request state transitions
    task test_request_state_transitions();
        string reason;
        // Start from known state: reset
        init_inputs();
        apply_reset();
        // After reset, arbiter is in REQ_0 state. Wait one cycle to settle.
        wait_cycles(1);

        // Scenario: req0_active_in_req0
        // Set req0 high, then wait one full cycle for state machine to
        // transition from REQ_0 to GNT_0 and assert gnt0.
        set_master(0, 8'h10, 8'h20, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req0=1, transitions to GNT_0
        @(posedge clk); // gnt0 is now asserted
        reason = "REQ_REQUEST_STATE_TRANSITIONS:req0_active_in_req0";
        check_grants(1'b1, 1'b0, 1'b0, reason);
        // Release req0 to move to REQ_1
        set_master(0, 8'h10, 8'h20, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req0=0, deasserts gnt0, transitions to REQ_1
        @(posedge clk); // gnt0 is now deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req0_release");

        // Scenario: req0_inactive_in_req0 (already in REQ_1 after release)
        // req0 is 0, should stay in REQ_1 or move to REQ_2 if req1 is 0
        // Let's test: no requests, should cycle
        set_master(0, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        set_master(1, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        set_master(2, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // REQ_1 -> REQ_2 (req1=0)
        @(posedge clk); // REQ_2 -> REQ_0 (req2=0)
        @(posedge clk); // REQ_0 -> REQ_1 (req0=0)
        reason = "REQ_REQUEST_STATE_TRANSITIONS:no_master_requesting";
        check_grants(1'b0, 1'b0, 1'b0, reason);

        // Scenario: req1_active_in_req1
        // We are in REQ_1, set req1
        set_master(1, 8'h30, 8'h40, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req1=1, transitions to GNT_1
        @(posedge clk); // gnt1 is now asserted
        reason = "REQ_REQUEST_STATE_TRANSITIONS:req1_active_in_req1";
        check_grants(1'b0, 1'b1, 1'b0, reason);
        // Release req1
        set_master(1, 8'h30, 8'h40, 1'b1, 1'b0, 1'b0);
        @(posedge clk); // DUT samples req1=0, deasserts gnt1, transitions to REQ_2
        @(posedge clk); // gnt1 is now deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req1_release");

        // Scenario: req1_inactive_in_req1
        // Now in REQ_2, set req1=0, should move to REQ_2 then REQ_0
        set_master(1, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // REQ_2 (req2=0) -> REQ_0
        @(posedge clk); // REQ_0 (req0=0) -> REQ_1
        reason = "REQ_REQUEST_STATE_TRANSITIONS:req1_inactive_in_req1";
        check_grants(1'b0, 1'b0, 1'b0, reason);

        // Scenario: req2_active_in_req2
        // We are in REQ_1, move to REQ_2 by having req1=0
        set_master(1, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // REQ_1 -> REQ_2
        set_master(2, 8'h50, 8'h60, 1'b0, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req2=1, transitions to GNT_2
        @(posedge clk); // gnt2 is now asserted
        reason = "REQ_REQUEST_STATE_TRANSITIONS:req2_active_in_req2";
        check_grants(1'b0, 1'b0, 1'b1, reason);
        // Release req2
        set_master(2, 8'h50, 8'h60, 1'b0, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req2=0, deasserts gnt2, transitions to REQ_0
        @(posedge clk); // gnt2 is now deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req2_release");

        // Scenario: req2_inactive_in_req2
        // Now in REQ_0, move to REQ_2 via REQ_1
        set_master(0, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        set_master(1, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        set_master(2, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2
        reason = "REQ_REQUEST_STATE_TRANSITIONS:req2_inactive_in_req2";
        check_grants(1'b0, 1'b0, 1'b0, reason);

        // Scenario: all_masters_requesting
        // Reset and test priority: master 0 should win
        init_inputs();
        apply_reset();
        wait_cycles(1);
        set_master(0, 8'hA0, 8'hB0, 1'b1, 1'b1, 1'b1);
        set_master(1, 8'hA1, 8'hB1, 1'b1, 1'b1, 1'b1);
        set_master(2, 8'hA2, 8'hB2, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req0=1, transitions to GNT_0
        @(posedge clk); // gnt0 is now asserted
        reason = "REQ_REQUEST_STATE_TRANSITIONS:all_masters_requesting";
        check_grants(1'b1, 1'b0, 1'b0, reason);
        check_mux_outputs(8'hA0, 8'hB0, 1'b1, 1'b1, reason);
    endtask

    // [REQ_GRANT_MASTER0] Test master 0 grant behavior
    task test_grant_master0();
        string reason;
        init_inputs();
        apply_reset();
        wait_cycles(1);

        // Scenario: master0_granted_with_request
        set_master(0, 8'h11, 8'h22, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req0=1, transitions to GNT_0
        @(posedge clk); // gnt0 is now asserted
        reason = "REQ_GRANT_MASTER0:master0_granted_with_request";
        check_grants(1'b1, 1'b0, 1'b0, reason);
        check_mux_outputs(8'h11, 8'h22, 1'b1, 1'b1, reason);

        // Scenario: grant_retention_under_contention
        // Keep req0 high, assert req1 and req2
        set_master(1, 8'h33, 8'h44, 1'b1, 1'b0, 1'b1);
        set_master(2, 8'h55, 8'h66, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        reason = "REQ_GRANT_MASTER0:grant_retention_under_contention";
        check_grants(1'b1, 1'b0, 1'b0, reason);
        check_mux_outputs(8'h11, 8'h22, 1'b1, 1'b1, reason);

        // Scenario: master0_granted_request_released
        set_master(0, 8'h11, 8'h22, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req0=0, deasserts gnt0, transitions to REQ_1
        @(posedge clk); // gnt0 is now deasserted
        reason = "REQ_GRANT_MASTER0:master0_granted_request_released";
        check_grants(1'b0, 1'b0, 1'b0, reason);
        // Should transition to REQ_1, and since req1 is high, grant master 1
        @(posedge clk); // DUT samples req1=1, transitions to GNT_1
        @(posedge clk); // gnt1 is now asserted
        check_grants(1'b0, 1'b1, 1'b0, "REQ_GRANT_MASTER0:transition_to_master1");
    endtask

    // [REQ_GRANT_MASTER1] Test master 1 grant behavior
    task test_grant_master1();
        string reason;
        init_inputs();
        apply_reset();
        wait_cycles(1);
        // Move to REQ_1 with no req0
        set_master(0, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // REQ_0 -> REQ_1

        // Scenario: master1_granted_with_request
        set_master(1, 8'h77, 8'h88, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req1=1, transitions to GNT_1
        @(posedge clk); // gnt1 is now asserted
        reason = "REQ_GRANT_MASTER1:master1_granted_with_request";
        check_grants(1'b0, 1'b1, 1'b0, reason);
        check_mux_outputs(8'h77, 8'h88, 1'b1, 1'b0, reason);

        // Scenario: grant_retention_under_contention
        set_master(0, 8'h99, 8'hAA, 1'b1, 1'b1, 1'b1);
        set_master(2, 8'hBB, 8'hCC, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        reason = "REQ_GRANT_MASTER1:grant_retention_under_contention";
        check_grants(1'b0, 1'b1, 1'b0, reason);
        check_mux_outputs(8'h77, 8'h88, 1'b1, 1'b0, reason);

        // Scenario: master1_granted_request_released
        set_master(1, 8'h77, 8'h88, 1'b1, 1'b0, 1'b0);
        @(posedge clk); // DUT samples req1=0, deasserts gnt1, transitions to REQ_2
        @(posedge clk); // gnt1 is now deasserted
        reason = "REQ_GRANT_MASTER1:master1_granted_request_released";
        check_grants(1'b0, 1'b0, 1'b0, reason);
        // Should transition to REQ_2, and since req2 is high, grant master 2
        @(posedge clk); // DUT samples req2=1, transitions to GNT_2
        @(posedge clk); // gnt2 is now asserted
        check_grants(1'b0, 1'b0, 1'b1, "REQ_GRANT_MASTER1:transition_to_master2");
    endtask

    // [REQ_GRANT_MASTER2] Test master 2 grant behavior
    task test_grant_master2();
        string reason;
        init_inputs();
        apply_reset();
        wait_cycles(1);
        // Move to REQ_2: no req0, no req1
        set_master(0, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        set_master(1, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2

        // Scenario: master2_granted_with_request
        set_master(2, 8'hDD, 8'hEE, 1'b0, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req2=1, transitions to GNT_2
        @(posedge clk); // gnt2 is now asserted
        reason = "REQ_GRANT_MASTER2:master2_granted_with_request";
        check_grants(1'b0, 1'b0, 1'b1, reason);
        check_mux_outputs(8'hDD, 8'hEE, 1'b0, 1'b1, reason);

        // Scenario: grant_retention_under_contention
        set_master(0, 8'hFF, 8'h00, 1'b1, 1'b1, 1'b1);
        set_master(1, 8'h11, 8'h22, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        reason = "REQ_GRANT_MASTER2:grant_retention_under_contention";
        check_grants(1'b0, 1'b0, 1'b1, reason);
        check_mux_outputs(8'hDD, 8'hEE, 1'b0, 1'b1, reason);

        // Scenario: master2_granted_request_released
        set_master(2, 8'hDD, 8'hEE, 1'b0, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req2=0, deasserts gnt2, transitions to REQ_0
        @(posedge clk); // gnt2 is now deasserted
        reason = "REQ_GRANT_MASTER2:master2_granted_request_released";
        check_grants(1'b0, 1'b0, 1'b0, reason);
        // Should transition to REQ_0, and since req0 is high, grant master 0
        @(posedge clk); // DUT samples req0=1, transitions to GNT_0
        @(posedge clk); // gnt0 is now asserted
        check_grants(1'b1, 1'b0, 1'b0, "REQ_GRANT_MASTER2:transition_to_master0");
    endtask

    // [REQ_OUTPUT_MUX_MASTER0] Test mux selection for master 0
    task test_mux_master0();
        string reason;
        init_inputs();
        apply_reset();
        wait_cycles(1);

        // Grant master 0
        set_master(0, 8'h12, 8'h34, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req0=1, transitions to GNT_0
        @(posedge clk); // gnt0 is now asserted, mux outputs valid
        reason = "REQ_OUTPUT_MUX_MASTER0:mux_selects_master0";
        check_mux_outputs(8'h12, 8'h34, 1'b1, 1'b1, reason);

        // Change master 0 inputs while granted
        set_master(0, 8'h56, 8'h78, 1'b0, 1'b0, 1'b1);
        @(posedge clk);
        reason = "REQ_OUTPUT_MUX_MASTER0:distinct_master_data";
        check_mux_outputs(8'h56, 8'h78, 1'b0, 1'b0, reason);

        // Release
        set_master(0, 8'h56, 8'h78, 1'b0, 1'b0, 1'b0);
        @(posedge clk);
        @(posedge clk);
    endtask

    // [REQ_OUTPUT_MUX_MASTER1] Test mux selection for master 1
    task test_mux_master1();
        string reason;
        init_inputs();
        apply_reset();
        wait_cycles(1);
        // Move to REQ_1
        set_master(0, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk);

        // Grant master 1
        set_master(1, 8'h9A, 8'hBC, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req1=1, transitions to GNT_1
        @(posedge clk); // gnt1 is now asserted, mux outputs valid
        reason = "REQ_OUTPUT_MUX_MASTER1:mux_selects_master1";
        check_mux_outputs(8'h9A, 8'hBC, 1'b1, 1'b0, reason);

        // Change master 1 inputs while granted
        set_master(1, 8'hDE, 8'hF0, 1'b0, 1'b1, 1'b1);
        @(posedge clk);
        reason = "REQ_OUTPUT_MUX_MASTER1:distinct_master_data";
        check_mux_outputs(8'hDE, 8'hF0, 1'b0, 1'b1, reason);

        // Release
        set_master(1, 8'hDE, 8'hF0, 1'b0, 1'b1, 1'b0);
        @(posedge clk);
        @(posedge clk);
    endtask

    // [REQ_OUTPUT_MUX_MASTER2] Test mux selection for master 2
    task test_mux_master2();
        string reason;
        init_inputs();
        apply_reset();
        wait_cycles(1);
        // Move to REQ_2
        set_master(0, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        set_master(1, 8'h00, 8'h00, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2

        // Grant master 2
        set_master(2, 8'h21, 8'h43, 1'b0, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req2=1, transitions to GNT_2
        @(posedge clk); // gnt2 is now asserted, mux outputs valid
        reason = "REQ_OUTPUT_MUX_MASTER2:mux_selects_master2";
        check_mux_outputs(8'h21, 8'h43, 1'b0, 1'b1, reason);

        // Change master 2 inputs while granted
        set_master(2, 8'h65, 8'h87, 1'b1, 1'b0, 1'b1);
        @(posedge clk);
        reason = "REQ_OUTPUT_MUX_MASTER2:distinct_master_data";
        check_mux_outputs(8'h65, 8'h87, 1'b1, 1'b0, reason);

        // Release
        set_master(2, 8'h65, 8'h87, 1'b1, 1'b0, 1'b0);
        @(posedge clk);
        @(posedge clk);
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        clk = 1'b0;
        init_inputs();

        $display("Starting wishboneArb testbench...");

        // Apply initial power-on reset to clear all X states
        rst <= 1'b1;
        repeat (5) @(posedge clk);
        rst <= 1'b0;
        repeat (2) @(posedge clk);

        // Run all tests
        test_reset();
        test_request_state_transitions();
        test_grant_master0();
        test_grant_master1();
        test_grant_master2();
        test_mux_master0();
        test_mux_master1();
        test_mux_master2();

        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
