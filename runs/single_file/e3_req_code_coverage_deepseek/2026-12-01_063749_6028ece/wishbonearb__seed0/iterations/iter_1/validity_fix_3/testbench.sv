`timescale 1ns/1ps

module tb_wishboneArb;

// DUT interface signals
logic clk;
logic rst;
logic [7:0] addr0_i, addr1_i, addr2_i;
logic [7:0] data0_i, data1_i, data2_i;
logic stb0_i, stb1_i, stb2_i;
logic we0_i, we1_i, we2_i;
logic req0, req1, req2;
logic gnt0, gnt1, gnt2;
logic [7:0] addr_o;
logic [7:0] data_o;
logic stb_o;
logic we_o;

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

// Clock generation
initial clk = 0;
always #5 clk = ~clk;

// Test control
int test_count = 0;

// Task to apply reset
task apply_reset;
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    @(negedge clk);
    @(negedge clk);
    rst = 0;
    @(negedge clk);
endtask

// Task to check reset state
task check_reset_state;
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Grant signals not deasserted after reset");
    end
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Outputs not zero after reset");
    end
endtask

// Task to wait for a specific grant
task wait_for_grant;
    input [1:0] master;
    integer i;
    logic found;
    found = 0;
    for (i = 0; i < 10; i = i + 1) begin
        @(negedge clk);
        if ((master == 0 && gnt0) || (master == 1 && gnt1) || (master == 2 && gnt2)) begin
            found = 1;
            i = 10; // exit loop
        end
    end
    if (!found) begin
        $fatal(1, "FAIL: Timeout waiting for grant to master %0d", master);
    end
endtask

// Task to check output mux for master 0
task check_mux_master0;
    if (addr_o !== addr0_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: addr_o mismatch");
    if (data_o !== data0_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: data_o mismatch");
    if (stb_o !== stb0_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: stb_o mismatch");
    if (we_o !== we0_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: we_o mismatch");
endtask

// Task to check output mux for master 1
task check_mux_master1;
    if (addr_o !== addr1_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: addr_o mismatch");
    if (data_o !== data1_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: data_o mismatch");
    if (stb_o !== stb1_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: stb_o mismatch");
    if (we_o !== we1_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: we_o mismatch");
endtask

// Task to check output mux for master 2
task check_mux_master2;
    if (addr_o !== addr2_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: addr_o mismatch");
    if (data_o !== data2_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: data_o mismatch");
    if (stb_o !== stb2_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: stb_o mismatch");
    if (we_o !== we2_i) $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: we_o mismatch");
endtask

// Main test sequence
initial begin
    // Initialize all signals
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    
    // Test 1: Reset behavior [REQ_RESET]
    apply_reset;
    check_reset_state;
    test_count++;
    $display("Test %0d: Reset behavior passed", test_count);
    
    // Test 2: Reset with master0 request [REQ_RESET]
    apply_reset;
    req0 = 1;
    @(negedge clk);
    check_reset_state;
    req0 = 0;
    test_count++;
    $display("Test %0d: Reset with master0 request passed", test_count);
    
    // Test 3: Reset with master1 request [REQ_RESET]
    apply_reset;
    req1 = 1;
    @(negedge clk);
    check_reset_state;
    req1 = 0;
    test_count++;
    $display("Test %0d: Reset with master1 request passed", test_count);
    
    // Test 4: Reset with master2 request [REQ_RESET]
    apply_reset;
    req2 = 1;
    @(negedge clk);
    check_reset_state;
    req2 = 0;
    test_count++;
    $display("Test %0d: Reset with master2 request passed", test_count);
    
    // Test 5: req0 active in REQ_0 [REQ_REQUEST_STATE_TRANSITIONS]
    apply_reset;
    req0 = 1;
    @(negedge clk);
    wait_for_grant(0);
    if (!gnt0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: gnt0 not asserted");
    req0 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: req0 active in REQ_0 passed", test_count);
    
    // Test 6: req0 inactive in REQ_0 [REQ_REQUEST_STATE_TRANSITIONS]
    apply_reset;
    req0 = 0; req1 = 1;
    @(negedge clk);
    wait_for_grant(1);
    if (!gnt1) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Should move to REQ_1");
    req1 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: req0 inactive in REQ_0 passed", test_count);
    
    // Test 7: req1 active in REQ_1 [REQ_REQUEST_STATE_TRANSITIONS]
    apply_reset;
    req0 = 0; req1 = 1;
    @(negedge clk);
    wait_for_grant(1);
    if (!gnt1) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: gnt1 not asserted");
    req1 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: req1 active in REQ_1 passed", test_count);
    
    // Test 8: req1 inactive in REQ_1 [REQ_REQUEST_STATE_TRANSITIONS]
    apply_reset;
    req0 = 0; req1 = 0; req2 = 1;
    @(negedge clk);
    wait_for_grant(2);
    if (!gnt2) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Should move to REQ_2");
    req2 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: req1 inactive in REQ_1 passed", test_count);
    
    // Test 9: req2 active in REQ_2 [REQ_REQUEST_STATE_TRANSITIONS]
    apply_reset;
    req0 = 0; req1 = 0; req2 = 1;
    @(negedge clk);
    wait_for_grant(2);
    if (!gnt2) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: gnt2 not asserted");
    req2 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: req2 active in REQ_2 passed", test_count);
    
    // Test 10: req2 inactive in REQ_2 [REQ_REQUEST_STATE_TRANSITIONS]
    // Drive through REQ_0 and REQ_1 with no requests to reach REQ_2
    apply_reset;
    // After reset, arbiter is in REQ_0
    // Cycle through REQ_0 -> REQ_1 -> REQ_2 with no requests
    repeat (3) @(negedge clk);
    // Now in REQ_2, assert req0 to verify wrap-around to REQ_0
    req0 = 1;
    @(negedge clk);
    wait_for_grant(0);
    if (!gnt0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Should wrap to REQ_0");
    req0 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: req2 inactive in REQ_2 passed", test_count);
    
    // Test 11: All masters requesting [REQ_REQUEST_STATE_TRANSITIONS]
    apply_reset;
    req0 = 1; req1 = 1; req2 = 1;
    @(negedge clk);
    wait_for_grant(0);
    if (!gnt0) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master0 should get priority");
    req0 = 0;
    @(negedge clk);
    wait_for_grant(1);
    if (!gnt1) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master1 should get next");
    req1 = 0;
    @(negedge clk);
    wait_for_grant(2);
    if (!gnt2) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Master2 should get next");
    req2 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: All masters requesting passed", test_count);
    
    // Test 12: No master requesting [REQ_REQUEST_STATE_TRANSITIONS]
    apply_reset;
    req0 = 0; req1 = 0; req2 = 0;
    repeat (3) @(negedge clk);
    if (gnt0 || gnt1 || gnt2) $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: No grant should be asserted");
    test_count++;
    $display("Test %0d: No master requesting passed", test_count);
    
    // Test 13: Master0 grant with request [REQ_GRANT_MASTER0]
    apply_reset;
    addr0_i = 8'hA5; data0_i = 8'h5A; stb0_i = 1; we0_i = 1;
    req0 = 1;
    @(negedge clk);
    wait_for_grant(0);
    check_mux_master0;
    if (!gnt0) $fatal(1, "[REQ_GRANT_MASTER0] FAIL: gnt0 not asserted");
    req0 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Master0 grant with request passed", test_count);
    
    // Test 14: Master0 grant request released [REQ_GRANT_MASTER0]
    apply_reset;
    req0 = 1;
    @(negedge clk);
    wait_for_grant(0);
    req0 = 0;
    @(negedge clk);
    if (gnt0) $fatal(1, "[REQ_GRANT_MASTER0] FAIL: gnt0 should be deasserted");
    test_count++;
    $display("Test %0d: Master0 grant request released passed", test_count);
    
    // Test 15: Master0 grant retention under contention [REQ_GRANT_MASTER0]
    apply_reset;
    req0 = 1; req1 = 1; req2 = 1;
    @(negedge clk);
    wait_for_grant(0);
    repeat (3) @(negedge clk);
    if (!gnt0) $fatal(1, "[REQ_GRANT_MASTER0] FAIL: gnt0 should be held");
    if (gnt1 || gnt2) $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Other grants should not be asserted");
    req0 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Master0 grant retention under contention passed", test_count);
    
    // Test 16: Master1 grant with request [REQ_GRANT_MASTER1]
    apply_reset;
    addr1_i = 8'hB6; data1_i = 8'h6B; stb1_i = 1; we1_i = 1;
    req0 = 0; req1 = 1;
    @(negedge clk);
    wait_for_grant(1);
    check_mux_master1;
    if (!gnt1) $fatal(1, "[REQ_GRANT_MASTER1] FAIL: gnt1 not asserted");
    req1 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Master1 grant with request passed", test_count);
    
    // Test 17: Master1 grant request released [REQ_GRANT_MASTER1]
    apply_reset;
    req0 = 0; req1 = 1;
    @(negedge clk);
    wait_for_grant(1);
    req1 = 0;
    @(negedge clk);
    if (gnt1) $fatal(1, "[REQ_GRANT_MASTER1] FAIL: gnt1 should be deasserted");
    test_count++;
    $display("Test %0d: Master1 grant request released passed", test_count);
    
    // Test 18: Master1 grant retention under contention [REQ_GRANT_MASTER1]
    apply_reset;
    req0 = 0; req1 = 1; req2 = 1;
    @(negedge clk);
    wait_for_grant(1);
    repeat (3) @(negedge clk);
    if (!gnt1) $fatal(1, "[REQ_GRANT_MASTER1] FAIL: gnt1 should be held");
    if (gnt0 || gnt2) $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Other grants should not be asserted");
    req1 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Master1 grant retention under contention passed", test_count);
    
    // Test 19: Master2 grant with request [REQ_GRANT_MASTER2]
    apply_reset;
    addr2_i = 8'hC7; data2_i = 8'h7C; stb2_i = 1; we2_i = 1;
    req0 = 0; req1 = 0; req2 = 1;
    @(negedge clk);
    wait_for_grant(2);
    check_mux_master2;
    if (!gnt2) $fatal(1, "[REQ_GRANT_MASTER2] FAIL: gnt2 not asserted");
    req2 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Master2 grant with request passed", test_count);
    
    // Test 20: Master2 grant request released [REQ_GRANT_MASTER2]
    apply_reset;
    req0 = 0; req1 = 0; req2 = 1;
    @(negedge clk);
    wait_for_grant(2);
    req2 = 0;
    @(negedge clk);
    if (gnt2) $fatal(1, "[REQ_GRANT_MASTER2] FAIL: gnt2 should be deasserted");
    test_count++;
    $display("Test %0d: Master2 grant request released passed", test_count);
    
    // Test 21: Master2 grant retention under contention [REQ_GRANT_MASTER2]
    apply_reset;
    req0 = 1; req1 = 1; req2 = 1;
    @(negedge clk);
    wait_for_grant(0);
    req0 = 0;
    @(negedge clk);
    wait_for_grant(1);
    req1 = 0;
    @(negedge clk);
    wait_for_grant(2);
    repeat (3) @(negedge clk);
    if (!gnt2) $fatal(1, "[REQ_GRANT_MASTER2] FAIL: gnt2 should be held");
    if (gnt0 || gnt1) $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Other grants should not be asserted");
    req2 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Master2 grant retention under contention passed", test_count);
    
    // Test 22: Mux selects master0 with strobe [REQ_OUTPUT_MUX_MASTER0]
    apply_reset;
    addr0_i = 8'h11; data0_i = 8'h22; stb0_i = 1; we0_i = 0;
    req0 = 1;
    @(negedge clk);
    wait_for_grant(0);
    check_mux_master0;
    req0 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Mux selects master0 with strobe passed", test_count);
    
    // Test 23: Mux selects master0 write [REQ_OUTPUT_MUX_MASTER0]
    apply_reset;
    addr0_i = 8'h33; data0_i = 8'h44; stb0_i = 0; we0_i = 1;
    req0 = 1;
    @(negedge clk);
    wait_for_grant(0);
    check_mux_master0;
    req0 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Mux selects master0 write passed", test_count);
    
    // Test 24: Mux selects master1 with strobe [REQ_OUTPUT_MUX_MASTER1]
    apply_reset;
    addr1_i = 8'h55; data1_i = 8'h66; stb1_i = 1; we1_i = 0;
    req0 = 0; req1 = 1;
    @(negedge clk);
    wait_for_grant(1);
    check_mux_master1;
    req1 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Mux selects master1 with strobe passed", test_count);
    
    // Test 25: Mux selects master1 write [REQ_OUTPUT_MUX_MASTER1]
    apply_reset;
    addr1_i = 8'h77; data1_i = 8'h88; stb1_i = 0; we1_i = 1;
    req0 = 0; req1 = 1;
    @(negedge clk);
    wait_for_grant(1);
    check_mux_master1;
    req1 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Mux selects master1 write passed", test_count);
    
    // Test 26: Mux selects master2 with strobe [REQ_OUTPUT_MUX_MASTER2]
    apply_reset;
    addr2_i = 8'h99; data2_i = 8'hAA; stb2_i = 1; we2_i = 0;
    req0 = 0; req1 = 0; req2 = 1;
    @(negedge clk);
    wait_for_grant(2);
    check_mux_master2;
    req2 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Mux selects master2 with strobe passed", test_count);
    
    // Test 27: Mux selects master2 write [REQ_OUTPUT_MUX_MASTER2]
    apply_reset;
    addr2_i = 8'hBB; data2_i = 8'hCC; stb2_i = 0; we2_i = 1;
    req0 = 0; req1 = 0; req2 = 1;
    @(negedge clk);
    wait_for_grant(2);
    check_mux_master2;
    req2 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Mux selects master2 write passed", test_count);
    
    // Test 28: Distinct master data [REQ_OUTPUT_MUX_MASTER0]
    apply_reset;
    addr0_i = 8'h01; data0_i = 8'h02; stb0_i = 1; we0_i = 1;
    addr1_i = 8'h03; data1_i = 8'h04; stb1_i = 1; we1_i = 1;
    addr2_i = 8'h05; data2_i = 8'h06; stb2_i = 1; we2_i = 1;
    req0 = 1;
    @(negedge clk);
    wait_for_grant(0);
    check_mux_master0;
    req0 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Distinct master data (master0) passed", test_count);
    
    // Test 29: Distinct master data [REQ_OUTPUT_MUX_MASTER1]
    apply_reset;
    addr0_i = 8'h01; data0_i = 8'h02; stb0_i = 1; we0_i = 1;
    addr1_i = 8'h03; data1_i = 8'h04; stb1_i = 1; we1_i = 1;
    addr2_i = 8'h05; data2_i = 8'h06; stb2_i = 1; we2_i = 1;
    req0 = 0; req1 = 1;
    @(negedge clk);
    wait_for_grant(1);
    check_mux_master1;
    req1 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Distinct master data (master1) passed", test_count);
    
    // Test 30: Distinct master data [REQ_OUTPUT_MUX_MASTER2]
    apply_reset;
    addr0_i = 8'h01; data0_i = 8'h02; stb0_i = 1; we0_i = 1;
    addr1_i = 8'h03; data1_i = 8'h04; stb1_i = 1; we1_i = 1;
    addr2_i = 8'h05; data2_i = 8'h06; stb2_i = 1; we2_i = 1;
    req0 = 0; req1 = 0; req2 = 1;
    @(negedge clk);
    wait_for_grant(2);
    check_mux_master2;
    req2 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Distinct master data (master2) passed", test_count);
    
    // Test 31: Grant acquisition timing [REQ_GRANT_MASTER0]
    apply_reset;
    req0 = 1;
    @(negedge clk);
    if (!gnt0) $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Grant should be acquired in one cycle");
    req0 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Grant acquisition (master0) passed", test_count);
    
    // Test 32: Grant release timing [REQ_GRANT_MASTER0]
    apply_reset;
    req0 = 1;
    @(negedge clk);
    req0 = 0;
    @(negedge clk);
    if (gnt0) $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Grant should be released in one cycle");
    test_count++;
    $display("Test %0d: Grant release (master0) passed", test_count);
    
    // Test 33: Grant acquisition timing [REQ_GRANT_MASTER1]
    apply_reset;
    req0 = 0; req1 = 1;
    @(negedge clk);
    if (!gnt1) $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Grant should be acquired in one cycle");
    req1 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Grant acquisition (master1) passed", test_count);
    
    // Test 34: Grant release timing [REQ_GRANT_MASTER1]
    apply_reset;
    req0 = 0; req1 = 1;
    @(negedge clk);
    req1 = 0;
    @(negedge clk);
    if (gnt1) $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Grant should be released in one cycle");
    test_count++;
    $display("Test %0d: Grant release (master1) passed", test_count);
    
    // Test 35: Grant acquisition timing [REQ_GRANT_MASTER2]
    apply_reset;
    req0 = 0; req1 = 0; req2 = 1;
    @(negedge clk);
    if (!gnt2) $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Grant should be acquired in one cycle");
    req2 = 0;
    @(negedge clk);
    test_count++;
    $display("Test %0d: Grant acquisition (master2) passed", test_count);
    
    // Test 36: Grant release timing [REQ_GRANT_MASTER2]
    apply_reset;
    req0 = 0; req1 = 0; req2 = 1;
    @(negedge clk);
    req2 = 0;
    @(negedge clk);
    if (gnt2) $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Grant should be released in one cycle");
    test_count++;
    $display("Test %0d: Grant release (master2) passed", test_count);
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
