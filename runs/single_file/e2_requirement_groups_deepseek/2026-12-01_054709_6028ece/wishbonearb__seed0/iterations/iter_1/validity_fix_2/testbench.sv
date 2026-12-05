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
logic [2:0] expected_gnt;

// Task to initialize all inputs
task init_inputs();
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
endtask

// Task to apply reset and check reset state while rst is active
task apply_reset_and_check();
    init_inputs();
    rst = 1;
    @(posedge clk);
    #1;
    // Check reset state while rst is still asserted
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Grant signals not deasserted during reset");
    end
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Outputs not zero during reset");
    end
    rst = 0;
    @(posedge clk);
    #1;
endtask

// Task to check grant state for master 0
task check_gnt0_state();
    expected_gnt = 3'b001;
    if ({gnt2, gnt1, gnt0} !== expected_gnt) begin
        $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Incorrect grant signals in GNT_0 state");
    end
    expected_addr = addr0_i;
    expected_data = data0_i;
    expected_stb = stb0_i;
    expected_we = we0_i;
    if (addr_o !== expected_addr || data_o !== expected_data || 
        stb_o !== expected_stb || we_o !== expected_we) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: Incorrect output mux in GNT_0 state");
    end
endtask

// Task to check grant state for master 1
task check_gnt1_state();
    expected_gnt = 3'b010;
    if ({gnt2, gnt1, gnt0} !== expected_gnt) begin
        $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Incorrect grant signals in GNT_1 state");
    end
    expected_addr = addr1_i;
    expected_data = data1_i;
    expected_stb = stb1_i;
    expected_we = we1_i;
    if (addr_o !== expected_addr || data_o !== expected_data || 
        stb_o !== expected_stb || we_o !== expected_we) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: Incorrect output mux in GNT_1 state");
    end
endtask

// Task to check grant state for master 2
task check_gnt2_state();
    expected_gnt = 3'b100;
    if ({gnt2, gnt1, gnt0} !== expected_gnt) begin
        $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Incorrect grant signals in GNT_2 state");
    end
    expected_addr = addr2_i;
    expected_data = data2_i;
    expected_stb = stb2_i;
    expected_we = we2_i;
    if (addr_o !== expected_addr || data_o !== expected_data || 
        stb_o !== expected_stb || we_o !== expected_we) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: Incorrect output mux in GNT_2 state");
    end
endtask

// Task to check request state (no grant)
task check_req_state();
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Grant signals asserted in request state");
    end
endtask

// Task to wait for state transition and grant assertion
task wait_for_grant(input logic [1:0] master);
    // Wait for state transition (first edge)
    @(posedge clk);
    #1;
    // Wait for grant assertion (second edge)
    @(posedge clk);
    #1;
endtask

// Task to wait for grant release
task wait_for_release();
    // Wait for state transition back to request state
    @(posedge clk);
    #1;
    // Wait for grant deassertion
    @(posedge clk);
    #1;
endtask

// Main test sequence
initial begin
    // Test 1: Reset behavior
    apply_reset_and_check();
    $display("[REQ_RESET] PASS: reset_active");
    
    // Test reset with master 0 request
    apply_reset_and_check();
    req0 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    $display("[REQ_RESET] PASS: reset_active_with_master0_request");
    
    // Test reset with master 1 request
    apply_reset_and_check();
    req1 = 1;
    wait_for_grant(2'b01);
    check_gnt1_state();
    $display("[REQ_RESET] PASS: reset_active_with_master1_request");
    
    // Test reset with master 2 request
    apply_reset_and_check();
    req2 = 1;
    wait_for_grant(2'b10);
    check_gnt2_state();
    $display("[REQ_RESET] PASS: reset_active_with_master2_request");
    
    // Test 2: Request state transitions
    // Test req0 active in REQ_0
    apply_reset_and_check();
    req0 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    $display("[REQ_GRANT_MASTER0] PASS: master0_granted_with_request");
    
    // Test req0 inactive in REQ_0
    apply_reset_and_check();
    req0 = 0; req1 = 0; req2 = 0;
    wait_for_grant(2'b00);
    check_req_state();
    $display("[REQ_REQUEST_STATE_TRANSITIONS] PASS: req0_inactive_in_req0");
    
    // Test req1 active in REQ_1
    apply_reset_and_check();
    req0 = 0; req1 = 1; req2 = 0;
    wait_for_grant(2'b01);
    check_gnt1_state();
    $display("[REQ_GRANT_MASTER1] PASS: master1_granted_with_request");
    
    // Test req1 inactive in REQ_1
    apply_reset_and_check();
    req0 = 0; req1 = 0; req2 = 0;
    wait_for_grant(2'b01);
    check_req_state();
    $display("[REQ_REQUEST_STATE_TRANSITIONS] PASS: req1_inactive_in_req1");
    
    // Test req2 active in REQ_2
    apply_reset_and_check();
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    check_gnt2_state();
    $display("[REQ_GRANT_MASTER2] PASS: master2_granted_with_request");
    
    // Test req2 inactive in REQ_2
    apply_reset_and_check();
    req0 = 0; req1 = 0; req2 = 0;
    wait_for_grant(2'b10);
    check_req_state();
    $display("[REQ_REQUEST_STATE_TRANSITIONS] PASS: req2_inactive_in_req2");
    
    // Test all masters requesting
    apply_reset_and_check();
    req0 = 1; req1 = 1; req2 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    $display("[REQ_REQUEST_STATE_TRANSITIONS] PASS: all_masters_requesting");
    
    // Test no master requesting
    apply_reset_and_check();
    req0 = 0; req1 = 0; req2 = 0;
    wait_for_grant(2'b00);
    check_req_state();
    $display("[REQ_REQUEST_STATE_TRANSITIONS] PASS: no_master_requesting");
    
    // Test 3: Grant state behaviors
    // Test master0 grant release
    apply_reset_and_check();
    req0 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    req0 = 0;
    wait_for_release();
    check_req_state();
    $display("[REQ_GRANT_MASTER0] PASS: master0_granted_request_released");
    
    // Test master0 grant retention under contention
    apply_reset_and_check();
    req0 = 1; req1 = 1; req2 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    wait_for_grant(2'b00);
    check_gnt0_state();
    $display("[REQ_GRANT_MASTER0] PASS: grant_retention_under_contention");
    
    // Test master1 grant release
    apply_reset_and_check();
    req0 = 0; req1 = 1; req2 = 0;
    wait_for_grant(2'b01);
    check_gnt1_state();
    req1 = 0;
    wait_for_release();
    check_req_state();
    $display("[REQ_GRANT_MASTER1] PASS: master1_granted_request_released");
    
    // Test master1 grant retention under contention
    apply_reset_and_check();
    req0 = 1; req1 = 1; req2 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    req0 = 0;
    wait_for_grant(2'b01);
    check_gnt1_state();
    wait_for_grant(2'b01);
    check_gnt1_state();
    $display("[REQ_GRANT_MASTER1] PASS: grant_retention_under_contention");
    
    // Test master2 grant release
    apply_reset_and_check();
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    check_gnt2_state();
    req2 = 0;
    wait_for_release();
    check_req_state();
    $display("[REQ_GRANT_MASTER2] PASS: master2_granted_request_released");
    
    // Test master2 grant retention under contention
    apply_reset_and_check();
    req0 = 1; req1 = 1; req2 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    req0 = 0;
    wait_for_grant(2'b01);
    check_gnt1_state();
    req1 = 0;
    wait_for_grant(2'b10);
    check_gnt2_state();
    wait_for_grant(2'b10);
    check_gnt2_state();
    $display("[REQ_GRANT_MASTER2] PASS: grant_retention_under_contention");
    
    // Test 4: Output mux behaviors
    // Test master0 mux with distinct data
    apply_reset_and_check();
    addr0_i = 8'hA5; data0_i = 8'h5A; stb0_i = 1; we0_i = 1;
    req0 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    $display("[REQ_OUTPUT_MUX_MASTER0] PASS: mux_selects_master0_with_strobe");
    
    // Test master0 mux without strobe
    apply_reset_and_check();
    addr0_i = 8'h11; data0_i = 8'h22; stb0_i = 0; we0_i = 0;
    req0 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    $display("[REQ_OUTPUT_MUX_MASTER0] PASS: mux_selects_master0");
    
    // Test master0 write
    apply_reset_and_check();
    addr0_i = 8'h33; data0_i = 8'h44; stb0_i = 1; we0_i = 1;
    req0 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    $display("[REQ_OUTPUT_MUX_MASTER0] PASS: mux_selects_master0_write");
    
    // Test master1 mux with distinct data
    apply_reset_and_check();
    addr1_i = 8'hB5; data1_i = 8'h5B; stb1_i = 1; we1_i = 1;
    req0 = 0; req1 = 1; req2 = 0;
    wait_for_grant(2'b01);
    check_gnt1_state();
    $display("[REQ_OUTPUT_MUX_MASTER1] PASS: mux_selects_master1_with_strobe");
    
    // Test master1 mux without strobe
    apply_reset_and_check();
    addr1_i = 8'h12; data1_i = 8'h34; stb1_i = 0; we1_i = 0;
    req0 = 0; req1 = 1; req2 = 0;
    wait_for_grant(2'b01);
    check_gnt1_state();
    $display("[REQ_OUTPUT_MUX_MASTER1] PASS: mux_selects_master1");
    
    // Test master1 write
    apply_reset_and_check();
    addr1_i = 8'h56; data1_i = 8'h78; stb1_i = 1; we1_i = 1;
    req0 = 0; req1 = 1; req2 = 0;
    wait_for_grant(2'b01);
    check_gnt1_state();
    $display("[REQ_OUTPUT_MUX_MASTER1] PASS: mux_selects_master1_write");
    
    // Test master2 mux with distinct data
    apply_reset_and_check();
    addr2_i = 8'hC5; data2_i = 8'h5C; stb2_i = 1; we2_i = 1;
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    check_gnt2_state();
    $display("[REQ_OUTPUT_MUX_MASTER2] PASS: mux_selects_master2_with_strobe");
    
    // Test master2 mux without strobe
    apply_reset_and_check();
    addr2_i = 8'h9A; data2_i = 8'hBC; stb2_i = 0; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    check_gnt2_state();
    $display("[REQ_OUTPUT_MUX_MASTER2] PASS: mux_selects_master2");
    
    // Test master2 write
    apply_reset_and_check();
    addr2_i = 8'hDE; data2_i = 8'hF0; stb2_i = 1; we2_i = 1;
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    check_gnt2_state();
    $display("[REQ_OUTPUT_MUX_MASTER2] PASS: mux_selects_master2_write");
    
    // Test distinct master data
    apply_reset_and_check();
    addr0_i = 8'h01; data0_i = 8'h02; stb0_i = 1; we0_i = 0;
    addr1_i = 8'h03; data1_i = 8'h04; stb1_i = 1; we1_i = 0;
    addr2_i = 8'h05; data2_i = 8'h06; stb2_i = 1; we2_i = 0;
    req0 = 1; req1 = 1; req2 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    req0 = 0;
    wait_for_grant(2'b01);
    check_gnt1_state();
    req1 = 0;
    wait_for_grant(2'b10);
    check_gnt2_state();
    $display("[REQ_OUTPUT_MUX] PASS: distinct_master_data");
    
    // Test grant acquisition
    apply_reset_and_check();
    req0 = 0; req1 = 0; req2 = 0;
    wait_for_grant(2'b00);
    check_req_state();
    req1 = 1;
    wait_for_grant(2'b01);
    check_gnt1_state();
    $display("[REQ_GRANT_MASTER1] PASS: grant_acquisition");
    
    // Test grant release for master0
    apply_reset_and_check();
    req0 = 1;
    wait_for_grant(2'b00);
    check_gnt0_state();
    req0 = 0;
    wait_for_release();
    check_req_state();
    $display("[REQ_GRANT_MASTER0] PASS: grant_release");
    
    // Test grant release for master1
    apply_reset_and_check();
    req0 = 0; req1 = 1; req2 = 0;
    wait_for_grant(2'b01);
    check_gnt1_state();
    req1 = 0;
    wait_for_release();
    check_req_state();
    $display("[REQ_GRANT_MASTER1] PASS: grant_release");
    
    // Test grant release for master2
    apply_reset_and_check();
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    check_gnt2_state();
    req2 = 0;
    wait_for_release();
    check_req_state();
    $display("[REQ_GRANT_MASTER2] PASS: grant_release");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
