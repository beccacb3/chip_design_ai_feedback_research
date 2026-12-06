`timescale 1ns/1ps

module tb_REQ_RESET;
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
    
    // Test task to apply reset and check outputs
    task apply_reset_and_check(input string scenario_name);
        // Apply reset
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
        
        // Check reset behavior
        if (gnt0 !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s - gnt0 not deasserted during reset", scenario_name);
        if (gnt1 !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s - gnt1 not deasserted during reset", scenario_name);
        if (gnt2 !== 0)
            $fatal(1, "FAIL: [REQ_RESET] %s - gnt2 not deasserted during reset", scenario_name);
        
        // Check mux selector reset to master 0 (addr_o should reflect master 0 inputs)
        if (addr_o !== addr0_i)
            $fatal(1, "FAIL: [REQ_RESET] %s - addr_o not selecting master 0 during reset", scenario_name);
        if (data_o !== data0_i)
            $fatal(1, "FAIL: [REQ_RESET] %s - data_o not selecting master 0 during reset", scenario_name);
        if (stb_o !== stb0_i)
            $fatal(1, "FAIL: [REQ_RESET] %s - stb_o not selecting master 0 during reset", scenario_name);
        if (we_o !== we0_i)
            $fatal(1, "FAIL: [REQ_RESET] %s - we_o not selecting master 0 during reset", scenario_name);
        
        // Release reset
        rst = 0;
        @(posedge clk);
        @(negedge clk);
    endtask
    
    // Test 1: reset_active - basic reset with no requests
    task test_reset_active();
        // Initialize all inputs
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
        
        apply_reset_and_check("reset_active");
    endtask
    
    // Test 2: reset_active_with_master0_request
    task test_reset_with_master0();
        // Initialize with master 0 requesting
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 1;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
        
        apply_reset_and_check("reset_active_with_master0_request");
        
        // After reset, master 0 should be granted (highest priority)
        if (gnt0 !== 1)
            $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request - gnt0 not asserted after reset");
        if (gnt1 !== 0 || gnt2 !== 0)
            $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master0_request - other grants asserted");
    endtask
    
    // Test 3: reset_active_with_master1_request
    task test_reset_with_master1();
        // Initialize with master 1 requesting
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 1;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 0;
        
        apply_reset_and_check("reset_active_with_master1_request");
        
        // After reset, master 1 should be granted (only requester)
        if (gnt1 !== 1)
            $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request - gnt1 not asserted after reset");
        if (gnt0 !== 0 || gnt2 !== 0)
            $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master1_request - other grants asserted");
    endtask
    
    // Test 4: reset_active_with_master2_request
    task test_reset_with_master2();
        // Initialize with master 2 requesting
        addr0_i = 8'hA0; data0_i = 8'hD0; stb0_i = 1; we0_i = 1; req0 = 0;
        addr1_i = 8'hA1; data1_i = 8'hD1; stb1_i = 1; we1_i = 1; req1 = 0;
        addr2_i = 8'hA2; data2_i = 8'hD2; stb2_i = 1; we2_i = 1; req2 = 1;
        
        apply_reset_and_check("reset_active_with_master2_request");
        
        // After reset, master 2 should be granted (only requester)
        if (gnt2 !== 1)
            $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request - gnt2 not asserted after reset");
        if (gnt0 !== 0 || gnt1 !== 0)
            $fatal(1, "FAIL: [REQ_RESET] reset_active_with_master2_request - other grants asserted");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all signals
        rst = 0;
        addr0_i = 0; data0_i = 0; stb0_i = 0; we0_i = 0; req0 = 0;
        addr1_i = 0; data1_i = 0; stb1_i = 0; we1_i = 0; req1 = 0;
        addr2_i = 0; data2_i = 0; stb2_i = 0; we2_i = 0; req2 = 0;
        
        // Wait for initial reset
        @(negedge clk);
        rst = 1;
        @(posedge clk);
        @(negedge clk);
        rst = 0;
        @(posedge clk);
        @(negedge clk);
        
        // Run all test scenarios
        test_reset_active();
        test_reset_with_master0();
        test_reset_with_master1();
        test_reset_with_master2();
        
        // All tests passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_RESET] Test timeout");
    end

endmodule
