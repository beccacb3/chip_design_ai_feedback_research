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
int test_count;
logic [7:0] expected_addr, expected_data;
logic expected_stb, expected_we;

// Task to initialize all inputs
task initialize_inputs();
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; data0_i = 0; stb0_i = 0; we0_i = 0;
    addr1_i = 0; data1_i = 0; stb1_i = 0; we1_i = 0;
    addr2_i = 0; data2_i = 0; stb2_i = 0; we2_i = 0;
endtask

// Task to apply reset and wait for state machine to settle
task apply_reset();
    rst = 1;
    initialize_inputs();
    @(posedge clk);
    #1;
    rst = 0;
    // Wait for state machine to enter REQ_0
    @(posedge clk);
    #1;
    // Additional cycle to ensure REQ_0 state is stable
    @(posedge clk);
    #1;
endtask

// Task to check reset state
task check_reset_state();
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Grant signals not deasserted after reset");
    end
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Outputs not zero after reset");
    end
endtask

// Task to check master0 grant
task check_master0_grant();
    if (gnt0 !== 1 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Incorrect grant signals for master0");
    end
    if (addr_o !== addr0_i || data_o !== data0_i || stb_o !== stb0_i || we_o !== we0_i) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: Master0 outputs not forwarded correctly");
    end
endtask

// Task to check master1 grant
task check_master1_grant();
    if (gnt0 !== 0 || gnt1 !== 1 || gnt2 !== 0) begin
        $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Incorrect grant signals for master1");
    end
    if (addr_o !== addr1_i || data_o !== data1_i || stb_o !== stb1_i || we_o !== we1_i) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: Master1 outputs not forwarded correctly");
    end
endtask

// Task to check master2 grant
task check_master2_grant();
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 1) begin
        $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Incorrect grant signals for master2");
    end
    if (addr_o !== addr2_i || data_o !== data2_i || stb_o !== stb2_i || we_o !== we2_i) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: Master2 outputs not forwarded correctly");
    end
endtask

// Task to check no grant is asserted
task check_no_grant();
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Grants asserted with no requests");
    end
endtask

// Test 1: Reset behavior
initial begin
    test_count = 0;
    initialize_inputs();
    apply_reset();
    check_reset_state();
    test_count++;
    $display("Test %0d: Reset passed", test_count);
end

// Test 2: Request state transitions and grants
initial begin
    // Wait for reset test to complete
    #30;
    
    // Test REQ_0 with req0 active
    apply_reset();
    req0 = 1;
    addr0_i = 8'hAA; data0_i = 8'h55; stb0_i = 1; we0_i = 1;
    @(posedge clk);
    #1;
    check_master0_grant();
    test_count++;
    $display("Test %0d: Master0 grant with request passed", test_count);
    
    // Test grant retention
    @(posedge clk);
    #1;
    check_master0_grant();
    test_count++;
    $display("Test %0d: Master0 grant retention passed", test_count);
    
    // Test grant release
    req0 = 0;
    @(posedge clk);
    #1;
    check_no_grant();
    test_count++;
    $display("Test %0d: Master0 grant release passed", test_count);
    
    // Test REQ_1 with req1 active
    req1 = 1;
    addr1_i = 8'hBB; data1_i = 8'h66; stb1_i = 1; we1_i = 0;
    @(posedge clk);
    #1;
    check_master1_grant();
    test_count++;
    $display("Test %0d: Master1 grant with request passed", test_count);
    
    // Test grant retention
    @(posedge clk);
    #1;
    check_master1_grant();
    test_count++;
    $display("Test %0d: Master1 grant retention passed", test_count);
    
    // Test grant release
    req1 = 0;
    @(posedge clk);
    #1;
    check_no_grant();
    test_count++;
    $display("Test %0d: Master1 grant release passed", test_count);
    
    // Test REQ_2 with req2 active
    req2 = 1;
    addr2_i = 8'hCC; data2_i = 8'h77; stb2_i = 0; we2_i = 1;
    @(posedge clk);
    #1;
    check_master2_grant();
    test_count++;
    $display("Test %0d: Master2 grant with request passed", test_count);
    
    // Test grant retention
    @(posedge clk);
    #1;
    check_master2_grant();
    test_count++;
    $display("Test %0d: Master2 grant retention passed", test_count);
    
    // Test grant release
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grant();
    test_count++;
    $display("Test %0d: Master2 grant release passed", test_count);
end

// Test 3: Round-robin transitions
initial begin
    #250;
    
    // Test no request in REQ_0, should move to REQ_1
    apply_reset();
    @(posedge clk);
    #1;
    req1 = 1;
    addr1_i = 8'h11; data1_i = 8'h22; stb1_i = 1; we1_i = 0;
    @(posedge clk);
    #1;
    check_master1_grant();
    test_count++;
    $display("Test %0d: Round-robin REQ_0 to REQ_1 passed", test_count);
    
    // Test no request in REQ_1, should move to REQ_2
    req1 = 0;
    @(posedge clk);
    #1;
    req2 = 1;
    addr2_i = 8'h33; data2_i = 8'h44; stb2_i = 1; we2_i = 1;
    @(posedge clk);
    #1;
    check_master2_grant();
    test_count++;
    $display("Test %0d: Round-robin REQ_1 to REQ_2 passed", test_count);
    
    // Test no request in REQ_2, should move to REQ_0
    req2 = 0;
    @(posedge clk);
    #1;
    req0 = 1;
    addr0_i = 8'h55; data0_i = 8'h66; stb0_i = 0; we0_i = 0;
    @(posedge clk);
    #1;
    check_master0_grant();
    test_count++;
    $display("Test %0d: Round-robin REQ_2 to REQ_0 passed", test_count);
end

// Test 4: All masters requesting (priority)
initial begin
    #400;
    
    apply_reset();
    req0 = 1; req1 = 1; req2 = 1;
    addr0_i = 8'h01; data0_i = 8'h02; stb0_i = 1; we0_i = 1;
    addr1_i = 8'h03; data1_i = 8'h04; stb1_i = 1; we1_i = 0;
    addr2_i = 8'h05; data2_i = 8'h06; stb2_i = 1; we2_i = 1;
    @(posedge clk);
    #1;
    check_master0_grant();
    test_count++;
    $display("Test %0d: Priority master0 passed", test_count);
    
    // Release master0, should go to master1
    req0 = 0;
    @(posedge clk);
    #1;
    check_master1_grant();
    test_count++;
    $display("Test %0d: Priority master1 passed", test_count);
    
    // Release master1, should go to master2
    req1 = 0;
    @(posedge clk);
    #1;
    check_master2_grant();
    test_count++;
    $display("Test %0d: Priority master2 passed", test_count);
end

// Test 5: No master requesting
initial begin
    #550;
    
    apply_reset();
    @(posedge clk);
    #1;
    check_no_grant();
    test_count++;
    $display("Test %0d: No request state passed", test_count);
end

// Test 6: Output mux with distinct data
initial begin
    #700;
    
    apply_reset();
    // Master0 with distinct data
    req0 = 1;
    addr0_i = 8'hA1; data0_i = 8'hB2; stb0_i = 1; we0_i = 1;
    @(posedge clk);
    #1;
    check_master0_grant();
    test_count++;
    $display("Test %0d: Master0 distinct data passed", test_count);
    
    // Master1 with distinct data
    req0 = 0;
    @(posedge clk);
    #1;
    req1 = 1;
    addr1_i = 8'hC3; data1_i = 8'hD4; stb1_i = 0; we1_i = 0;
    @(posedge clk);
    #1;
    check_master1_grant();
    test_count++;
    $display("Test %0d: Master1 distinct data passed", test_count);
    
    // Master2 with distinct data
    req1 = 0;
    @(posedge clk);
    #1;
    req2 = 1;
    addr2_i = 8'hE5; data2_i = 8'hF6; stb2_i = 1; we2_i = 1;
    @(posedge clk);
    #1;
    check_master2_grant();
    test_count++;
    $display("Test %0d: Master2 distinct data passed", test_count);
end

// Test 7: Reset with active requests
initial begin
    #850;
    
    // Reset with master0 request
    rst = 1;
    req0 = 1; req1 = 0; req2 = 0;
    addr0_i = 8'hFF; data0_i = 8'hEE; stb0_i = 1; we0_i = 1;
    @(posedge clk);
    #1;
    rst = 0;
    // Wait for state machine to settle
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    check_reset_state();
    test_count++;
    $display("Test %0d: Reset with master0 request passed", test_count);
    
    // Reset with master1 request
    rst = 1;
    req0 = 0; req1 = 1; req2 = 0;
    addr1_i = 8'hDD; data1_i = 8'hCC; stb1_i = 1; we1_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    // Wait for state machine to settle
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    check_reset_state();
    test_count++;
    $display("Test %0d: Reset with master1 request passed", test_count);
    
    // Reset with master2 request
    rst = 1;
    req0 = 0; req1 = 0; req2 = 1;
    addr2_i = 8'hBB; data2_i = 8'hAA; stb2_i = 1; we2_i = 1;
    @(posedge clk);
    #1;
    rst = 0;
    // Wait for state machine to settle
    @(posedge clk);
    #1;
    @(posedge clk);
    #1;
    check_reset_state();
    test_count++;
    $display("Test %0d: Reset with master2 request passed", test_count);
end

// Test 8: Grant retention under contention
initial begin
    #1000;
    
    apply_reset();
    // Master0 granted, others request
    req0 = 1; req1 = 1; req2 = 1;
    addr0_i = 8'h10; data0_i = 8'h20; stb0_i = 1; we0_i = 1;
    addr1_i = 8'h30; data1_i = 8'h40; stb1_i = 1; we1_i = 0;
    addr2_i = 8'h50; data2_i = 8'h60; stb2_i = 1; we2_i = 1;
    @(posedge clk);
    #1;
    check_master0_grant();
    
    // Hold for multiple cycles
    repeat(3) begin
        @(posedge clk);
        #1;
        check_master0_grant();
    end
    test_count++;
    $display("Test %0d: Master0 grant retention under contention passed", test_count);
    
    // Release master0, check master1 gets grant
    req0 = 0;
    @(posedge clk);
    #1;
    check_master1_grant();
    
    // Hold for multiple cycles
    repeat(3) begin
        @(posedge clk);
        #1;
        check_master1_grant();
    end
    test_count++;
    $display("Test %0d: Master1 grant retention under contention passed", test_count);
    
    // Release master1, check master2 gets grant
    req1 = 0;
    @(posedge clk);
    #1;
    check_master2_grant();
    
    // Hold for multiple cycles
    repeat(3) begin
        @(posedge clk);
        #1;
        check_master2_grant();
    end
    test_count++;
    $display("Test %0d: Master2 grant retention under contention passed", test_count);
end

// Final check
initial begin
    #1200;
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
