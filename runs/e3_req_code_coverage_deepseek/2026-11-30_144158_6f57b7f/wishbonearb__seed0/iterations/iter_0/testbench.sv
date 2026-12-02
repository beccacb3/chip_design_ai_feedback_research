`timescale 1ns/1ps

module tb_wishboneArb;

// DUT signals
logic clk;
logic rst;
logic [7:0] addr0_i, addr1_i, addr2_i;
logic [7:0] data0_i, data1_i, data2_i;
logic stb0_i, stb1_i, stb2_i;
logic we0_i, we1_i, we2_i;
logic req0, req1, req2;
logic gnt0, gnt1, gnt2;
logic [7:0] addr_o, data_o;
logic stb_o, we_o;

// Clock generation
initial clk = 0;
always #5 clk = ~clk;

// DUT instantiation
wishboneArb dut (
    .clk(clk),
    .rst(rst),
    .addr0_i(addr0_i),
    .data0_i(data0_i),
    .stb0_i(stb0_i),
    .we0_i(we0_i),
    .req0(req0),
    .gnt0(gnt0),
    .addr1_i(addr1_i),
    .data1_i(data1_i),
    .stb1_i(stb1_i),
    .we1_i(we1_i),
    .req1(req1),
    .gnt1(gnt1),
    .addr2_i(addr2_i),
    .data2_i(data2_i),
    .stb2_i(stb2_i),
    .we2_i(we2_i),
    .req2(req2),
    .gnt2(gnt2),
    .addr_o(addr_o),
    .data_o(data_o),
    .stb_o(stb_o),
    .we_o(we_o)
);

// Testbench local variables
logic [7:0] expected_addr, expected_data;
logic expected_stb, expected_we;
logic [1:0] expected_muxSel;
logic [2:0] expected_state;

// Task to apply reset
task apply_reset();
begin
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
end
endtask

// Task to check reset state
task check_reset_state();
begin
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: reset_active - grants not deasserted");
    end
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: reset_active - outputs not zero");
    end
end
endtask

// Task to set master inputs
task set_master_inputs(input int master, input [7:0] addr, input [7:0] data, input logic stb, input logic we);
begin
    case (master)
        0: begin addr0_i = addr; data0_i = data; stb0_i = stb; we0_i = we; end
        1: begin addr1_i = addr; data1_i = data; stb1_i = stb; we1_i = we; end
        2: begin addr2_i = addr; data2_i = data; stb2_i = stb; we2_i = we; end
    endcase
end
endtask

// Task to set request signals
task set_requests(input logic r0, input logic r1, input logic r2);
begin
    req0 = r0; req1 = r1; req2 = r2;
end
endtask

// Task to check grant state
task check_grant_state(input int master, input logic expected_gnt);
begin
    case (master)
        0: if (gnt0 !== expected_gnt) $fatal(1, "[REQ_GRANT_MASTER0] FAIL: gnt0 mismatch");
        1: if (gnt1 !== expected_gnt) $fatal(1, "[REQ_GRANT_MASTER1] FAIL: gnt1 mismatch");
        2: if (gnt2 !== expected_gnt) $fatal(1, "[REQ_GRANT_MASTER2] FAIL: gnt2 mismatch");
    endcase
end
endtask

// Task to check output mux
task check_output_mux(input int master);
begin
    case (master)
        0: begin
            expected_addr = addr0_i; expected_data = data0_i;
            expected_stb = stb0_i; expected_we = we0_i;
            if (addr_o !== expected_addr) $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: addr mismatch");
            if (data_o !== expected_data) $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: data mismatch");
            if (stb_o !== expected_stb) $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: stb mismatch");
            if (we_o !== expected_we) $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: we mismatch");
        end
        1: begin
            expected_addr = addr1_i; expected_data = data1_i;
            expected_stb = stb1_i; expected_we = we1_i;
            if (addr_o !== expected_addr) $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: addr mismatch");
            if (data_o !== expected_data) $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: data mismatch");
            if (stb_o !== expected_stb) $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: stb mismatch");
            if (we_o !== expected_we) $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: we mismatch");
        end
        2: begin
            expected_addr = addr2_i; expected_data = data2_i;
            expected_stb = stb2_i; expected_we = we2_i;
            if (addr_o !== expected_addr) $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: addr mismatch");
            if (data_o !== expected_data) $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: data mismatch");
            if (stb_o !== expected_stb) $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: stb mismatch");
            if (we_o !== expected_we) $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: we mismatch");
        end
    endcase
end
endtask

// Task to wait for a clock edge and sample
task wait_clock();
begin
    @(posedge clk);
    #1;
end
endtask

// Test sequence
initial begin
    // Initialize signals
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    
    // Test 1: Reset active
    apply_reset();
    check_reset_state();
    $display("[REQ_RESET] reset_active PASSED");
    
    // Test 2: Reset with master0 request
    apply_reset();
    set_requests(1, 0, 0);
    wait_clock();
    check_reset_state();
    $display("[REQ_RESET] reset_active_with_master0_request PASSED");
    
    // Test 3: Reset with master1 request
    apply_reset();
    set_requests(0, 1, 0);
    wait_clock();
    check_reset_state();
    $display("[REQ_RESET] reset_active_with_master1_request PASSED");
    
    // Test 4: Reset with master2 request
    apply_reset();
    set_requests(0, 0, 1);
    wait_clock();
    check_reset_state();
    $display("[REQ_RESET] reset_active_with_master2_request PASSED");
    
    // Test 5: req0 active in REQ_0
    apply_reset();
    set_requests(1, 0, 0);
    wait_clock();
    if (gnt0 !== 1) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: req0_active_in_req0 - gnt0 not asserted");
    if (gnt1 !== 0 || gnt2 !== 0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: req0_active_in_req0 - other grants asserted");
    $display("[REQ_REQUEST_STATE_TRANSITIONS] req0_active_in_req0 PASSED");
    
    // Test 6: req0 inactive in REQ_0
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock();
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: req0_inactive_in_req0 - grants not deasserted");
    $display("[REQ_REQUEST_STATE_TRANSITIONS] req0_inactive_in_req0 PASSED");
    
    // Test 7: req1 active in REQ_1
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_requests(0, 1, 0);
    wait_clock();
    if (gnt1 !== 1) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: req1_active_in_req1 - gnt1 not asserted");
    if (gnt0 !== 0 || gnt2 !== 0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: req1_active_in_req1 - other grants asserted");
    $display("[REQ_REQUEST_STATE_TRANSITIONS] req1_active_in_req1 PASSED");
    
    // Test 8: req1 inactive in REQ_1
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_requests(0, 0, 0);
    wait_clock();
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: req1_inactive_in_req1 - grants not deasserted");
    $display("[REQ_REQUEST_STATE_TRANSITIONS] req1_inactive_in_req1 PASSED");
    
    // Test 9: req2 active in REQ_2
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_requests(0, 0, 1);
    wait_clock();
    if (gnt2 !== 1) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: req2_active_in_req2 - gnt2 not asserted");
    if (gnt0 !== 0 || gnt1 !== 0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: req2_active_in_req2 - other grants asserted");
    $display("[REQ_REQUEST_STATE_TRANSITIONS] req2_active_in_req2 PASSED");
    
    // Test 10: req2 inactive in REQ_2
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_requests(0, 0, 0);
    wait_clock();
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: req2_inactive_in_req2 - grants not deasserted");
    $display("[REQ_REQUEST_STATE_TRANSITIONS] req2_inactive_in_req2 PASSED");
    
    // Test 11: All masters requesting
    apply_reset();
    set_requests(1, 1, 1);
    wait_clock();
    if (gnt0 !== 1) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: all_masters_requesting - master0 not granted");
    if (gnt1 !== 0 || gnt2 !== 0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: all_masters_requesting - other grants asserted");
    $display("[REQ_REQUEST_STATE_TRANSITIONS] all_masters_requesting PASSED");
    
    // Test 12: No master requesting
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock();
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: no_master_requesting - grants asserted");
    $display("[REQ_REQUEST_STATE_TRANSITIONS] no_master_requesting PASSED");
    
    // Test 13: Master0 granted with request
    apply_reset();
    set_master_inputs(0, 8'hA5, 8'h5A, 1, 1);
    set_requests(1, 0, 0);
    wait_clock();
    check_grant_state(0, 1);
    check_output_mux(0);
    $display("[REQ_GRANT_MASTER0] master0_granted_with_request PASSED");
    
    // Test 14: Master0 grant retention under contention
    apply_reset();
    set_master_inputs(0, 8'hA5, 8'h5A, 1, 1);
    set_requests(1, 1, 1);
    wait_clock();
    check_grant_state(0, 1);
    check_output_mux(0);
    wait_clock();
    check_grant_state(0, 1);
    check_output_mux(0);
    $display("[REQ_GRANT_MASTER0] grant_retention_under_contention PASSED");
    
    // Test 15: Master0 grant release
    apply_reset();
    set_master_inputs(0, 8'hA5, 8'h5A, 1, 1);
    set_requests(1, 0, 0);
    wait_clock();
    check_grant_state(0, 1);
    set_requests(0, 0, 0);
    wait_clock();
    check_grant_state(0, 0);
    // Should be in REQ_1 now
    set_requests(0, 1, 0);
    wait_clock();
    check_grant_state(1, 1);
    $display("[REQ_GRANT_MASTER0] grant_release PASSED");
    
    // Test 16: Master1 granted with request
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_master_inputs(1, 8'hB5, 8'h5B, 1, 0);
    set_requests(0, 1, 0);
    wait_clock();
    check_grant_state(1, 1);
    check_output_mux(1);
    $display("[REQ_GRANT_MASTER1] master1_granted_with_request PASSED");
    
    // Test 17: Master1 grant retention under contention
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_master_inputs(1, 8'hB5, 8'h5B, 1, 0);
    set_requests(1, 1, 1);
    wait_clock();
    check_grant_state(1, 1);
    check_output_mux(1);
    wait_clock();
    check_grant_state(1, 1);
    check_output_mux(1);
    $display("[REQ_GRANT_MASTER1] grant_retention_under_contention PASSED");
    
    // Test 18: Master1 grant release
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_master_inputs(1, 8'hB5, 8'h5B, 1, 0);
    set_requests(0, 1, 0);
    wait_clock();
    check_grant_state(1, 1);
    set_requests(0, 0, 0);
    wait_clock();
    check_grant_state(1, 0);
    // Should be in REQ_2 now
    set_requests(0, 0, 1);
    wait_clock();
    check_grant_state(2, 1);
    $display("[REQ_GRANT_MASTER1] grant_release PASSED");
    
    // Test 19: Master2 granted with request
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_master_inputs(2, 8'hC5, 8'h5C, 1, 1);
    set_requests(0, 0, 1);
    wait_clock();
    check_grant_state(2, 1);
    check_output_mux(2);
    $display("[REQ_GRANT_MASTER2] master2_granted_with_request PASSED");
    
    // Test 20: Master2 grant retention under contention
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_master_inputs(2, 8'hC5, 8'h5C, 1, 1);
    set_requests(1, 1, 1);
    wait_clock();
    check_grant_state(2, 1);
    check_output_mux(2);
    wait_clock();
    check_grant_state(2, 1);
    check_output_mux(2);
    $display("[REQ_GRANT_MASTER2] grant_retention_under_contention PASSED");
    
    // Test 21: Master2 grant release
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_master_inputs(2, 8'hC5, 8'h5C, 1, 1);
    set_requests(0, 0, 1);
    wait_clock();
    check_grant_state(2, 1);
    set_requests(0, 0, 0);
    wait_clock();
    check_grant_state(2, 0);
    // Should be in REQ_0 now
    set_requests(1, 0, 0);
    wait_clock();
    check_grant_state(0, 1);
    $display("[REQ_GRANT_MASTER2] grant_release PASSED");
    
    // Test 22: Output mux master0 with strobe
    apply_reset();
    set_master_inputs(0, 8'h11, 8'h22, 1, 0);
    set_requests(1, 0, 0);
    wait_clock();
    check_output_mux(0);
    $display("[REQ_OUTPUT_MUX_MASTER0] mux_selects_master0_with_strobe PASSED");
    
    // Test 23: Output mux master0 write
    apply_reset();
    set_master_inputs(0, 8'h33, 8'h44, 0, 1);
    set_requests(1, 0, 0);
    wait_clock();
    check_output_mux(0);
    $display("[REQ_OUTPUT_MUX_MASTER0] mux_selects_master0_write PASSED");
    
    // Test 24: Output mux master0 distinct data
    apply_reset();
    set_master_inputs(0, 8'h55, 8'h66, 1, 1);
    set_requests(1, 0, 0);
    wait_clock();
    check_output_mux(0);
    $display("[REQ_OUTPUT_MUX_MASTER0] distinct_master_data PASSED");
    
    // Test 25: Output mux master1 with strobe
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_master_inputs(1, 8'h77, 8'h88, 1, 0);
    set_requests(0, 1, 0);
    wait_clock();
    check_output_mux(1);
    $display("[REQ_OUTPUT_MUX_MASTER1] mux_selects_master1_with_strobe PASSED");
    
    // Test 26: Output mux master1 write
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_master_inputs(1, 8'h99, 8'hAA, 0, 1);
    set_requests(0, 1, 0);
    wait_clock();
    check_output_mux(1);
    $display("[REQ_OUTPUT_MUX_MASTER1] mux_selects_master1_write PASSED");
    
    // Test 27: Output mux master1 distinct data
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_master_inputs(1, 8'hBB, 8'hCC, 1, 1);
    set_requests(0, 1, 0);
    wait_clock();
    check_output_mux(1);
    $display("[REQ_OUTPUT_MUX_MASTER1] distinct_master_data PASSED");
    
    // Test 28: Output mux master2 with strobe
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_master_inputs(2, 8'hDD, 8'hEE, 1, 0);
    set_requests(0, 0, 1);
    wait_clock();
    check_output_mux(2);
    $display("[REQ_OUTPUT_MUX_MASTER2] mux_selects_master2_with_strobe PASSED");
    
    // Test 29: Output mux master2 write
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_master_inputs(2, 8'hFF, 8'h00, 0, 1);
    set_requests(0, 0, 1);
    wait_clock();
    check_output_mux(2);
    $display("[REQ_OUTPUT_MUX_MASTER2] mux_selects_master2_write PASSED");
    
    // Test 30: Output mux master2 distinct data
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_master_inputs(2, 8'h12, 8'h34, 1, 1);
    set_requests(0, 0, 1);
    wait_clock();
    check_output_mux(2);
    $display("[REQ_OUTPUT_MUX_MASTER2] distinct_master_data PASSED");
    
    // Test 31: Grant acquisition for master0
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock();
    set_requests(1, 0, 0);
    wait_clock();
    check_grant_state(0, 1);
    $display("[REQ_GRANT_MASTER0] grant_acquisition PASSED");
    
    // Test 32: Grant acquisition for master1
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_requests(0, 1, 0);
    wait_clock();
    check_grant_state(1, 1);
    $display("[REQ_GRANT_MASTER1] grant_acquisition PASSED");
    
    // Test 33: Grant acquisition for master2
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_requests(0, 0, 1);
    wait_clock();
    check_grant_state(2, 1);
    $display("[REQ_GRANT_MASTER2] grant_acquisition PASSED");
    
    // Test 34: Master0 request released
    apply_reset();
    set_requests(1, 0, 0);
    wait_clock();
    check_grant_state(0, 1);
    set_requests(0, 0, 0);
    wait_clock();
    check_grant_state(0, 0);
    $display("[REQ_GRANT_MASTER0] master0_granted_request_released PASSED");
    
    // Test 35: Master1 request released
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    set_requests(0, 1, 0);
    wait_clock();
    check_grant_state(1, 1);
    set_requests(0, 0, 0);
    wait_clock();
    check_grant_state(1, 0);
    $display("[REQ_GRANT_MASTER1] master1_granted_request_released PASSED");
    
    // Test 36: Master2 request released
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // Move to REQ_1
    wait_clock(); // Move to REQ_2
    set_requests(0, 0, 1);
    wait_clock();
    check_grant_state(2, 1);
    set_requests(0, 0, 0);
    wait_clock();
    check_grant_state(2, 0);
    $display("[REQ_GRANT_MASTER2] master2_granted_request_released PASSED");
    
    // Test 37: Round-robin cycling
    apply_reset();
    set_requests(0, 0, 0);
    wait_clock(); // REQ_1
    wait_clock(); // REQ_2
    wait_clock(); // REQ_0
    set_requests(1, 0, 0);
    wait_clock();
    check_grant_state(0, 1);
    $display("[REQ_REQUEST_STATE_TRANSITIONS] round_robin_cycle PASSED");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
