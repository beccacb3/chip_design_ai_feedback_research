`timescale 1ns / 1ps

module tb_wishboneArb;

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
    task apply_reset();
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to initialize all master inputs to default values
    task init_master_inputs();
        addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
        addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
        addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
    endtask

    // Task to set master 0 inputs (applied on negedge to avoid races)
    task set_master0(input [7:0] addr, input [7:0] data, input stb, input we, input req);
        @(negedge clk);
        addr0_i <= addr; data0_i <= data; stb0_i <= stb; we0_i <= we; req0 <= req;
    endtask

    // Task to set master 1 inputs (applied on negedge to avoid races)
    task set_master1(input [7:0] addr, input [7:0] data, input stb, input we, input req);
        @(negedge clk);
        addr1_i <= addr; data1_i <= data; stb1_i <= stb; we1_i <= we; req1 <= req;
    endtask

    // Task to set master 2 inputs (applied on negedge to avoid races)
    task set_master2(input [7:0] addr, input [7:0] data, input stb, input we, input req);
        @(negedge clk);
        addr2_i <= addr; data2_i <= data; stb2_i <= stb; we2_i <= we; req2 <= req;
    endtask

    // Task to check grant outputs
    task check_grants(input logic exp_gnt0, exp_gnt1, exp_gnt2, input string reason);
        if (gnt0 !== exp_gnt0) $fatal(1, "FAIL [%s]: gnt0 expected %b, got %b", reason, exp_gnt0, gnt0);
        if (gnt1 !== exp_gnt1) $fatal(1, "FAIL [%s]: gnt1 expected %b, got %b", reason, exp_gnt1, gnt1);
        if (gnt2 !== exp_gnt2) $fatal(1, "FAIL [%s]: gnt2 expected %b, got %b", reason, exp_gnt2, gnt2);
    endtask

    // Task to check mux outputs
    task check_mux_outputs(input [7:0] exp_addr, input [7:0] exp_data, input exp_stb, input exp_we, input string reason);
        if (addr_o !== exp_addr) $fatal(1, "FAIL [%s]: addr_o expected %h, got %h", reason, exp_addr, addr_o);
        if (data_o !== exp_data) $fatal(1, "FAIL [%s]: data_o expected %h, got %h", reason, exp_data, data_o);
        if (stb_o  !== exp_stb)  $fatal(1, "FAIL [%s]: stb_o expected %b, got %b", reason, exp_stb, stb_o);
        if (we_o   !== exp_we)   $fatal(1, "FAIL [%s]: we_o expected %b, got %b", reason, exp_we, we_o);
    endtask

    // Task to wait for a number of clock cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge clk);
    endtask

    // =========================================================================
    // Test procedures
    // =========================================================================

    initial begin
        clk = 1'b0;
        init_master_inputs();
        apply_reset();

        // ---------------------------------------------------------------
        // [REQ_RESET] Tests
        // ---------------------------------------------------------------
        $display("Running [REQ_RESET] tests...");

        // reset_active
        init_master_inputs();
        apply_reset();
        check_grants(1'b0, 1'b0, 1'b0, "REQ_RESET:reset_active");
        // After reset, muxSel should be 0 (master 0). Check outputs with default master 0 inputs.
        check_mux_outputs(8'h00, 8'h00, 1'b0, 1'b0, "REQ_RESET:reset_active_mux");

        // reset_active_with_master0_request
        init_master_inputs();
        set_master0(8'hAA, 8'hBB, 1'b1, 1'b1, 1'b1);
        apply_reset();
        check_grants(1'b0, 1'b0, 1'b0, "REQ_RESET:reset_active_with_master0_request");
        // After reset, muxSel=0, so master0 inputs are forwarded
        check_mux_outputs(8'hAA, 8'hBB, 1'b1, 1'b1, "REQ_RESET:reset_active_with_master0_request_mux");

        // reset_active_with_master1_request
        init_master_inputs();
        set_master1(8'hCC, 8'hDD, 1'b1, 1'b0, 1'b1);
        apply_reset();
        check_grants(1'b0, 1'b0, 1'b0, "REQ_RESET:reset_active_with_master1_request");
        // After reset, muxSel=0, so master0 inputs (default 0) are forwarded
        check_mux_outputs(8'h00, 8'h00, 1'b0, 1'b0, "REQ_RESET:reset_active_with_master1_request_mux");

        // reset_active_with_master2_request
        init_master_inputs();
        set_master2(8'hEE, 8'hFF, 1'b0, 1'b1, 1'b1);
        apply_reset();
        check_grants(1'b0, 1'b0, 1'b0, "REQ_RESET:reset_active_with_master2_request");
        // After reset, muxSel=0, so master0 inputs (default 0) are forwarded
        check_mux_outputs(8'h00, 8'h00, 1'b0, 1'b0, "REQ_RESET:reset_active_with_master2_request_mux");

        // ---------------------------------------------------------------
        // [REQ_REQUEST_STATE_TRANSITIONS] Tests
        // ---------------------------------------------------------------
        $display("Running [REQ_REQUEST_STATE_TRANSITIONS] tests...");

        // req0_active_in_req0
        init_master_inputs();
        apply_reset();
        set_master0(8'h10, 8'h20, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req0=1, transitions to GNT_0, gnt0 updates after this edge
        @(posedge clk); // Now gnt0 is valid
        check_grants(1'b1, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req0_active_in_req0");
        check_mux_outputs(8'h10, 8'h20, 1'b1, 1'b1, "REQ_REQUEST_STATE_TRANSITIONS:req0_active_in_req0_mux");
        // Release request to move to next state
        set_master0(8'h10, 8'h20, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req0=0, deasserts gnt0, transitions to REQ_1
        @(posedge clk); // gnt0 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req0_active_in_req0_release");

        // req0_inactive_in_req0
        init_master_inputs();
        apply_reset();
        // No request from master 0, should move to REQ_1 after one cycle
        @(posedge clk); // DUT samples req0=0, transitions to REQ_1
        @(posedge clk); // Now in REQ_1
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req0_inactive_in_req0");

        // req1_active_in_req1
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 (no request)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // Now in REQ_1
        set_master1(8'h30, 8'h40, 1'b0, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req1=1, transitions to GNT_1
        @(posedge clk); // gnt1 valid
        check_grants(1'b0, 1'b1, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req1_active_in_req1");
        check_mux_outputs(8'h30, 8'h40, 1'b0, 1'b1, "REQ_REQUEST_STATE_TRANSITIONS:req1_active_in_req1_mux");
        // Release request
        set_master1(8'h30, 8'h40, 1'b0, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req1=0, deasserts gnt1, transitions to REQ_2
        @(posedge clk); // gnt1 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req1_active_in_req1_release");

        // req1_inactive_in_req1
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 (no request)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // In REQ_1, no request
        @(posedge clk); // REQ_1 -> REQ_2
        @(posedge clk); // Now in REQ_2
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req1_inactive_in_req1");

        // req2_active_in_req2
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 and REQ_1 (no requests)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2
        @(posedge clk); // Now in REQ_2
        set_master2(8'h50, 8'h60, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req2=1, transitions to GNT_2
        @(posedge clk); // gnt2 valid
        check_grants(1'b0, 1'b0, 1'b1, "REQ_REQUEST_STATE_TRANSITIONS:req2_active_in_req2");
        check_mux_outputs(8'h50, 8'h60, 1'b1, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req2_active_in_req2_mux");
        // Release request
        set_master2(8'h50, 8'h60, 1'b1, 1'b0, 1'b0);
        @(posedge clk); // DUT samples req2=0, deasserts gnt2, transitions to REQ_0
        @(posedge clk); // gnt2 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req2_active_in_req2_release");

        // req2_inactive_in_req2
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 and REQ_1 (no requests)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2
        @(posedge clk); // In REQ_2, no request
        @(posedge clk); // REQ_2 -> REQ_0
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:req2_inactive_in_req2");

        // all_masters_requesting
        init_master_inputs();
        apply_reset();
        set_master0(8'hA0, 8'hB0, 1'b1, 1'b1, 1'b1);
        set_master1(8'hA1, 8'hB1, 1'b0, 1'b0, 1'b1);
        set_master2(8'hA2, 8'hB2, 1'b1, 1'b0, 1'b1);
        // Master 0 should be granted first (highest priority)
        @(posedge clk); // DUT samples req0=1, enters GNT_0
        @(posedge clk); // gnt0 valid
        check_grants(1'b1, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:all_masters_requesting_m0");
        check_mux_outputs(8'hA0, 8'hB0, 1'b1, 1'b1, "REQ_REQUEST_STATE_TRANSITIONS:all_masters_requesting_m0_mux");
        // Release master 0
        set_master0(8'hA0, 8'hB0, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req0=0, deasserts gnt0, transitions to REQ_1
        @(posedge clk); // In REQ_1, req1=1, enters GNT_1
        @(posedge clk); // gnt1 valid
        check_grants(1'b0, 1'b1, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:all_masters_requesting_m1");
        check_mux_outputs(8'hA1, 8'hB1, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:all_masters_requesting_m1_mux");
        // Release master 1
        set_master1(8'hA1, 8'hB1, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // DUT samples req1=0, deasserts gnt1, transitions to REQ_2
        @(posedge clk); // In REQ_2, req2=1, enters GNT_2
        @(posedge clk); // gnt2 valid
        check_grants(1'b0, 1'b0, 1'b1, "REQ_REQUEST_STATE_TRANSITIONS:all_masters_requesting_m2");
        check_mux_outputs(8'hA2, 8'hB2, 1'b1, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:all_masters_requesting_m2_mux");
        // Release master 2
        set_master2(8'hA2, 8'hB2, 1'b1, 1'b0, 1'b0);
        @(posedge clk); // DUT samples req2=0, deasserts gnt2, transitions to REQ_0
        @(posedge clk); // gnt2 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:all_masters_requesting_done");

        // no_master_requesting
        init_master_inputs();
        apply_reset();
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2
        @(posedge clk); // REQ_2 -> REQ_0
        @(posedge clk); // Back in REQ_0
        check_grants(1'b0, 1'b0, 1'b0, "REQ_REQUEST_STATE_TRANSITIONS:no_master_requesting");

        // ---------------------------------------------------------------
        // [REQ_GRANT_MASTER0] Tests
        // ---------------------------------------------------------------
        $display("Running [REQ_GRANT_MASTER0] tests...");

        // master0_granted_with_request
        init_master_inputs();
        apply_reset();
        set_master0(8'h11, 8'h22, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req0=1, enters GNT_0
        @(posedge clk); // gnt0 valid
        check_grants(1'b1, 1'b0, 1'b0, "REQ_GRANT_MASTER0:master0_granted_with_request");
        check_mux_outputs(8'h11, 8'h22, 1'b1, 1'b1, "REQ_GRANT_MASTER0:master0_granted_with_request_mux");

        // master0_granted_request_released
        set_master0(8'h11, 8'h22, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req0=0, deasserts gnt0, transitions to REQ_1
        @(posedge clk); // gnt0 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_GRANT_MASTER0:master0_granted_request_released");

        // grant_acquisition
        init_master_inputs();
        apply_reset();
        // Start from REQ_0, no request, move to REQ_1
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // In REQ_1, no request, move to REQ_2
        @(posedge clk); // REQ_1 -> REQ_2
        @(posedge clk); // In REQ_2, no request, move to REQ_0
        @(posedge clk); // REQ_2 -> REQ_0
        @(posedge clk); // Now in REQ_0
        set_master0(8'h33, 8'h44, 1'b0, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req0=1, enters GNT_0
        @(posedge clk); // gnt0 valid
        check_grants(1'b1, 1'b0, 1'b0, "REQ_GRANT_MASTER0:grant_acquisition");
        check_mux_outputs(8'h33, 8'h44, 1'b0, 1'b0, "REQ_GRANT_MASTER0:grant_acquisition_mux");

        // grant_retention_under_contention
        // Master 0 holds grant while other masters also request
        set_master1(8'h55, 8'h66, 1'b1, 1'b1, 1'b1);
        set_master2(8'h77, 8'h88, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples, stays in GNT_0 because req0 still 1
        @(posedge clk); // gnt0 still valid
        check_grants(1'b1, 1'b0, 1'b0, "REQ_GRANT_MASTER0:grant_retention_under_contention");
        check_mux_outputs(8'h33, 8'h44, 1'b0, 1'b0, "REQ_GRANT_MASTER0:grant_retention_under_contention_mux");

        // grant_release
        set_master0(8'h33, 8'h44, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // DUT samples req0=0, deasserts gnt0, transitions to REQ_1
        @(posedge clk); // gnt0 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_GRANT_MASTER0:grant_release");

        // ---------------------------------------------------------------
        // [REQ_GRANT_MASTER1] Tests
        // ---------------------------------------------------------------
        $display("Running [REQ_GRANT_MASTER1] tests...");

        // master1_granted_with_request
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 (no request)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // Now in REQ_1
        set_master1(8'h99, 8'hAA, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req1=1, enters GNT_1
        @(posedge clk); // gnt1 valid
        check_grants(1'b0, 1'b1, 1'b0, "REQ_GRANT_MASTER1:master1_granted_with_request");
        check_mux_outputs(8'h99, 8'hAA, 1'b1, 1'b0, "REQ_GRANT_MASTER1:master1_granted_with_request_mux");

        // master1_granted_request_released
        set_master1(8'h99, 8'hAA, 1'b1, 1'b0, 1'b0);
        @(posedge clk); // DUT samples req1=0, deasserts gnt1, transitions to REQ_2
        @(posedge clk); // gnt1 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_GRANT_MASTER1:master1_granted_request_released");

        // grant_acquisition
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 (no request)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // Now in REQ_1
        set_master1(8'hBB, 8'hCC, 1'b0, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req1=1, enters GNT_1
        @(posedge clk); // gnt1 valid
        check_grants(1'b0, 1'b1, 1'b0, "REQ_GRANT_MASTER1:grant_acquisition");
        check_mux_outputs(8'hBB, 8'hCC, 1'b0, 1'b1, "REQ_GRANT_MASTER1:grant_acquisition_mux");

        // grant_retention_under_contention
        set_master0(8'hDD, 8'hEE, 1'b1, 1'b1, 1'b1);
        set_master2(8'hFF, 8'h00, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples, stays in GNT_1 because req1 still 1
        @(posedge clk); // gnt1 still valid
        check_grants(1'b0, 1'b1, 1'b0, "REQ_GRANT_MASTER1:grant_retention_under_contention");
        check_mux_outputs(8'hBB, 8'hCC, 1'b0, 1'b1, "REQ_GRANT_MASTER1:grant_retention_under_contention_mux");

        // grant_release
        set_master1(8'hBB, 8'hCC, 1'b0, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req1=0, deasserts gnt1, transitions to REQ_2
        @(posedge clk); // gnt1 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_GRANT_MASTER1:grant_release");

        // ---------------------------------------------------------------
        // [REQ_GRANT_MASTER2] Tests
        // ---------------------------------------------------------------
        $display("Running [REQ_GRANT_MASTER2] tests...");

        // master2_granted_with_request
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 and REQ_1 (no requests)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2
        @(posedge clk); // Now in REQ_2
        set_master2(8'h12, 8'h34, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples req2=1, enters GNT_2
        @(posedge clk); // gnt2 valid
        check_grants(1'b0, 1'b0, 1'b1, "REQ_GRANT_MASTER2:master2_granted_with_request");
        check_mux_outputs(8'h12, 8'h34, 1'b1, 1'b1, "REQ_GRANT_MASTER2:master2_granted_with_request_mux");

        // master2_granted_request_released
        set_master2(8'h12, 8'h34, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req2=0, deasserts gnt2, transitions to REQ_0
        @(posedge clk); // gnt2 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_GRANT_MASTER2:master2_granted_request_released");

        // grant_acquisition
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 and REQ_1 (no requests)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2
        @(posedge clk); // Now in REQ_2
        set_master2(8'h56, 8'h78, 1'b0, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req2=1, enters GNT_2
        @(posedge clk); // gnt2 valid
        check_grants(1'b0, 1'b0, 1'b1, "REQ_GRANT_MASTER2:grant_acquisition");
        check_mux_outputs(8'h56, 8'h78, 1'b0, 1'b0, "REQ_GRANT_MASTER2:grant_acquisition_mux");

        // grant_retention_under_contention
        set_master0(8'h9A, 8'hBC, 1'b1, 1'b1, 1'b1);
        set_master1(8'hDE, 8'hF0, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples, stays in GNT_2 because req2 still 1
        @(posedge clk); // gnt2 still valid
        check_grants(1'b0, 1'b0, 1'b1, "REQ_GRANT_MASTER2:grant_retention_under_contention");
        check_mux_outputs(8'h56, 8'h78, 1'b0, 1'b0, "REQ_GRANT_MASTER2:grant_retention_under_contention_mux");

        // grant_release
        set_master2(8'h56, 8'h78, 1'b0, 1'b0, 1'b0);
        @(posedge clk); // DUT samples req2=0, deasserts gnt2, transitions to REQ_0
        @(posedge clk); // gnt2 deasserted
        check_grants(1'b0, 1'b0, 1'b0, "REQ_GRANT_MASTER2:grant_release");

        // ---------------------------------------------------------------
        // [REQ_OUTPUT_MUX_MASTER0] Tests
        // ---------------------------------------------------------------
        $display("Running [REQ_OUTPUT_MUX_MASTER0] tests...");

        // mux_selects_master0
        init_master_inputs();
        apply_reset();
        set_master0(8'h01, 8'h02, 1'b0, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req0=1, enters GNT_0
        @(posedge clk); // gnt0 valid, muxSel=0
        check_mux_outputs(8'h01, 8'h02, 1'b0, 1'b0, "REQ_OUTPUT_MUX_MASTER0:mux_selects_master0");

        // mux_selects_master0_with_strobe
        set_master0(8'h03, 8'h04, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples new inputs
        @(posedge clk); // outputs updated
        check_mux_outputs(8'h03, 8'h04, 1'b1, 1'b0, "REQ_OUTPUT_MUX_MASTER0:mux_selects_master0_with_strobe");

        // mux_selects_master0_write
        set_master0(8'h05, 8'h06, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples new inputs
        @(posedge clk); // outputs updated
        check_mux_outputs(8'h05, 8'h06, 1'b1, 1'b1, "REQ_OUTPUT_MUX_MASTER0:mux_selects_master0_write");

        // distinct_master_data
        set_master0(8'hAA, 8'hBB, 1'b1, 1'b0, 1'b1);
        set_master1(8'hCC, 8'hDD, 1'b0, 1'b1, 1'b1);
        set_master2(8'hEE, 8'hFF, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples, stays in GNT_0
        @(posedge clk); // outputs reflect master0
        check_mux_outputs(8'hAA, 8'hBB, 1'b1, 1'b0, "REQ_OUTPUT_MUX_MASTER0:distinct_master_data");
        // Release master 0
        set_master0(8'hAA, 8'hBB, 1'b1, 1'b0, 1'b0);
        @(posedge clk); // DUT samples req0=0, deasserts gnt0
        @(posedge clk); // gnt0 deasserted

        // ---------------------------------------------------------------
        // [REQ_OUTPUT_MUX_MASTER1] Tests
        // ---------------------------------------------------------------
        $display("Running [REQ_OUTPUT_MUX_MASTER1] tests...");

        // mux_selects_master1
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 (no request)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // Now in REQ_1
        set_master1(8'h11, 8'h22, 1'b0, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req1=1, enters GNT_1
        @(posedge clk); // gnt1 valid, muxSel=1
        check_mux_outputs(8'h11, 8'h22, 1'b0, 1'b0, "REQ_OUTPUT_MUX_MASTER1:mux_selects_master1");

        // mux_selects_master1_with_strobe
        set_master1(8'h33, 8'h44, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples new inputs
        @(posedge clk); // outputs updated
        check_mux_outputs(8'h33, 8'h44, 1'b1, 1'b0, "REQ_OUTPUT_MUX_MASTER1:mux_selects_master1_with_strobe");

        // mux_selects_master1_write
        set_master1(8'h55, 8'h66, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples new inputs
        @(posedge clk); // outputs updated
        check_mux_outputs(8'h55, 8'h66, 1'b1, 1'b1, "REQ_OUTPUT_MUX_MASTER1:mux_selects_master1_write");

        // distinct_master_data
        set_master0(8'h77, 8'h88, 1'b1, 1'b0, 1'b1);
        set_master1(8'h99, 8'hAA, 1'b0, 1'b1, 1'b1);
        set_master2(8'hBB, 8'hCC, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples, stays in GNT_1
        @(posedge clk); // outputs reflect master1
        check_mux_outputs(8'h99, 8'hAA, 1'b0, 1'b1, "REQ_OUTPUT_MUX_MASTER1:distinct_master_data");
        // Release master 1
        set_master1(8'h99, 8'hAA, 1'b0, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req1=0, deasserts gnt1
        @(posedge clk); // gnt1 deasserted

        // ---------------------------------------------------------------
        // [REQ_OUTPUT_MUX_MASTER2] Tests
        // ---------------------------------------------------------------
        $display("Running [REQ_OUTPUT_MUX_MASTER2] tests...");

        // mux_selects_master2
        init_master_inputs();
        apply_reset();
        // Move past REQ_0 and REQ_1 (no requests)
        @(posedge clk); // REQ_0 -> REQ_1
        @(posedge clk); // REQ_1 -> REQ_2
        @(posedge clk); // Now in REQ_2
        set_master2(8'hDD, 8'hEE, 1'b0, 1'b0, 1'b1);
        @(posedge clk); // DUT samples req2=1, enters GNT_2
        @(posedge clk); // gnt2 valid, muxSel=2
        check_mux_outputs(8'hDD, 8'hEE, 1'b0, 1'b0, "REQ_OUTPUT_MUX_MASTER2:mux_selects_master2");

        // mux_selects_master2_with_strobe
        set_master2(8'hFF, 8'h00, 1'b1, 1'b0, 1'b1);
        @(posedge clk); // DUT samples new inputs
        @(posedge clk); // outputs updated
        check_mux_outputs(8'hFF, 8'h00, 1'b1, 1'b0, "REQ_OUTPUT_MUX_MASTER2:mux_selects_master2_with_strobe");

        // mux_selects_master2_write
        set_master2(8'hAB, 8'hCD, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples new inputs
        @(posedge clk); // outputs updated
        check_mux_outputs(8'hAB, 8'hCD, 1'b1, 1'b1, "REQ_OUTPUT_MUX_MASTER2:mux_selects_master2_write");

        // distinct_master_data
        set_master0(8'hEF, 8'h12, 1'b1, 1'b0, 1'b1);
        set_master1(8'h34, 8'h56, 1'b0, 1'b1, 1'b1);
        set_master2(8'h78, 8'h9A, 1'b1, 1'b1, 1'b1);
        @(posedge clk); // DUT samples, stays in GNT_2
        @(posedge clk); // outputs reflect master2
        check_mux_outputs(8'h78, 8'h9A, 1'b1, 1'b1, "REQ_OUTPUT_MUX_MASTER2:distinct_master_data");
        // Release master 2
        set_master2(8'h78, 8'h9A, 1'b1, 1'b1, 1'b0);
        @(posedge clk); // DUT samples req2=0, deasserts gnt2
        @(posedge clk); // gnt2 deasserted

        // ---------------------------------------------------------------
        // All tests passed
        // ---------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
