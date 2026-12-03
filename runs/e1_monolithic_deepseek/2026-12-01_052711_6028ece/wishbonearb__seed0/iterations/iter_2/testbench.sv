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

// Testbench variables
int error_count = 0;

// Task to apply reset
task apply_reset;
    rst = 1;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 0; addr1_i = 0; addr2_i = 0;
    data0_i = 0; data1_i = 0; data2_i = 0;
    stb0_i = 0; stb1_i = 0; stb2_i = 0;
    we0_i = 0; we1_i = 0; we2_i = 0;
    @(posedge clk);
    #1;
    rst = 0;
    @(posedge clk);
    #1;
endtask

// Task to check outputs for a granted master
task check_granted_outputs(input int master, input string test_name);
    case (master)
        0: begin
            if (addr_o !== addr0_i || data_o !== data0_i || 
                stb_o !== stb0_i || we_o !== we0_i) begin
                $fatal(1, "FAIL: %s - Master 0 outputs mismatch", test_name);
            end
        end
        1: begin
            if (addr_o !== addr1_i || data_o !== data1_i || 
                stb_o !== stb1_i || we_o !== we1_i) begin
                $fatal(1, "FAIL: %s - Master 1 outputs mismatch", test_name);
            end
        end
        2: begin
            if (addr_o !== addr2_i || data_o !== data2_i || 
                stb_o !== stb2_i || we_o !== we2_i) begin
                $fatal(1, "FAIL: %s - Master 2 outputs mismatch", test_name);
            end
        end
    endcase
endtask

// Task to check no grant state
task check_no_grant(input string test_name);
    if (gnt0 || gnt1 || gnt2) begin
        $fatal(1, "FAIL: %s - Grant asserted when none expected", test_name);
    end
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
        $fatal(1, "FAIL: %s - Outputs not zero when no grant", test_name);
    end
endtask

// Task to check single grant
task check_single_grant(input int expected_master, input string test_name);
    int grant_count;
    grant_count = gnt0 + gnt1 + gnt2;
    if (grant_count != 1) begin
        $fatal(1, "FAIL: %s - Expected exactly 1 grant, got %0d", test_name, grant_count);
    end
    case (expected_master)
        0: if (!gnt0) $fatal(1, "FAIL: %s - Master 0 not granted", test_name);
        1: if (!gnt1) $fatal(1, "FAIL: %s - Master 1 not granted", test_name);
        2: if (!gnt2) $fatal(1, "FAIL: %s - Master 2 not granted", test_name);
    endcase
    check_granted_outputs(expected_master, test_name);
endtask

// Task to wait for grant with timeout
task wait_for_grant(input int master, input int timeout_cycles, output logic got_grant);
    int i;
    got_grant = 0;
    for (i = 0; i < timeout_cycles; i++) begin
        @(posedge clk);
        #1;
        case (master)
            0: if (gnt0) got_grant = 1;
            1: if (gnt1) got_grant = 1;
            2: if (gnt2) got_grant = 1;
        endcase
        if (got_grant) break;
    end
endtask

// Main test sequence
initial begin
    logic got_grant;
    int i;
    
    // Test 1: Reset state
    apply_reset;
    check_no_grant("Reset state");
    $display("Test 1 PASS: Reset state");
    
    // Test 2: Master 0 priority with all requests
    apply_reset;
    req0 = 1; req1 = 1; req2 = 1;
    addr0_i = 8'h10; data0_i = 8'hA0; stb0_i = 1; we0_i = 1;
    addr1_i = 8'h20; data1_i = 8'hB0; stb1_i = 1; we1_i = 0;
    addr2_i = 8'h30; data2_i = 8'hC0; stb2_i = 1; we2_i = 1;
    @(posedge clk);
    #1;
    check_single_grant(0, "Priority test");
    
    // Release master 0, check master 1 gets grant
    req0 = 0;
    @(posedge clk);
    #1;
    check_single_grant(1, "Priority after M0 release");
    
    // Release master 1, check master 2 gets grant
    req1 = 0;
    @(posedge clk);
    #1;
    check_single_grant(2, "Priority after M1 release");
    
    // Release all
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grant("All released");
    $display("Test 2 PASS: Priority with simultaneous requests");
    
    // Test 3: Master 1 priority over Master 2
    apply_reset;
    req0 = 0; req1 = 1; req2 = 1;
    addr1_i = 8'h21; data1_i = 8'hB1; stb1_i = 1; we1_i = 0;
    addr2_i = 8'h31; data2_i = 8'hC1; stb2_i = 1; we2_i = 1;
    @(posedge clk);
    #1;
    check_single_grant(1, "Priority 1v2");
    
    // Release master 1, check master 2
    req1 = 0;
    @(posedge clk);
    #1;
    check_single_grant(2, "M2 after M1 release");
    
    // Release all
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grant("All released");
    $display("Test 3 PASS: Master 1 priority over Master 2");
    
    // Test 4: Master 2 when only request
    apply_reset;
    req0 = 0; req1 = 0; req2 = 1;
    addr2_i = 8'h32; data2_i = 8'hC2; stb2_i = 1; we2_i = 0;
    @(posedge clk);
    #1;
    check_single_grant(2, "Master 2 only");
    
    // Release
    req2 = 0;
    @(posedge clk);
    #1;
    check_no_grant("M2 released");
    $display("Test 4 PASS: Master 2 only request");
    
    // Test 5: Round-robin cycling
    apply_reset;
    // Request master 2 first
    req0 = 0; req1 = 0; req2 = 1;
    addr2_i = 8'h33; data2_i = 8'hC3; stb2_i = 1; we2_i = 1;
    @(posedge clk);
    #1;
    check_single_grant(2, "Round-robin M2 first");
    
    // Release M2, request M1
    req2 = 0; req1 = 1;
    addr1_i = 8'h22; data1_i = 8'hB2; stb1_i = 1; we1_i = 0;
    @(posedge clk);
    #1;
    check_single_grant(1, "Round-robin M1 after M2");
    
    // Release M1, request M0
    req1 = 0; req0 = 1;
    addr0_i = 8'h11; data0_i = 8'hA1; stb0_i = 1; we0_i = 1;
    @(posedge clk);
    #1;
    check_single_grant(0, "Round-robin M0 after M1");
    
    // Release all
    req0 = 0;
    @(posedge clk);
    #1;
    check_no_grant("All released");
    $display("Test 5 PASS: Round-robin cycling");
    
    // Test 6: Grant held while request active
    apply_reset;
    req0 = 1;
    addr0_i = 8'h12; data0_i = 8'hA2; stb0_i = 1; we0_i = 1;
    @(posedge clk);
    #1;
    check_single_grant(0, "Grant hold initial");
    
    // Hold for multiple cycles
    for (i = 0; i < 3; i++) begin
        @(posedge clk);
        #1;
        check_single_grant(0, "Grant hold cycle");
    end
    
    // Release
    req0 = 0;
    @(posedge clk);
    #1;
    check_no_grant("Grant released");
    $display("Test 6 PASS: Grant held while request active");
    
    // Test 7: No grant when no requests
    apply_reset;
    req0 = 0; req1 = 0; req2 = 0;
    for (i = 0; i < 3; i++) begin
        @(posedge clk);
        #1;
        check_no_grant("No request");
    end
    $display("Test 7 PASS: No grant when no requests");
    
    // Test 8: Data and address propagation for each master
    apply_reset;
    for (i = 0; i < 3; i++) begin
        case (i)
            0: begin
                req0 = 1; req1 = 0; req2 = 0;
                addr0_i = 8'h40; data0_i = 8'hD0; stb0_i = 1; we0_i = 1;
            end
            1: begin
                req0 = 0; req1 = 1; req2 = 0;
                addr1_i = 8'h41; data1_i = 8'hD1; stb1_i = 1; we1_i = 0;
            end
            2: begin
                req0 = 0; req1 = 0; req2 = 1;
                addr2_i = 8'h42; data2_i = 8'hD2; stb2_i = 1; we2_i = 1;
            end
        endcase
        @(posedge clk);
        #1;
        check_single_grant(i, "Data propagation");
        
        // Release
        case (i)
            0: req0 = 0;
            1: req1 = 0;
            2: req2 = 0;
        endcase
        @(posedge clk);
        #1;
    end
    $display("Test 8 PASS: Data and address propagation");
    
    // Test 9: Write enable propagation
    apply_reset;
    for (i = 0; i < 3; i++) begin
        case (i)
            0: begin
                req0 = 1; req1 = 0; req2 = 0;
                addr0_i = 8'h50; data0_i = 8'hE0; stb0_i = 1; we0_i = 1;
            end
            1: begin
                req0 = 0; req1 = 1; req2 = 0;
                addr1_i = 8'h51; data1_i = 8'hE1; stb1_i = 1; we1_i = 0;
            end
            2: begin
                req0 = 0; req1 = 0; req2 = 1;
                addr2_i = 8'h52; data2_i = 8'hE2; stb2_i = 1; we2_i = 1;
            end
        endcase
        @(posedge clk);
        #1;
        check_single_grant(i, "WE propagation");
        
        // Check WE value
        case (i)
            0: if (we_o !== 1) $fatal(1, "FAIL: WE propagation - Master 0 expected 1");
            1: if (we_o !== 0) $fatal(1, "FAIL: WE propagation - Master 1 expected 0");
            2: if (we_o !== 1) $fatal(1, "FAIL: WE propagation - Master 2 expected 1");
        endcase
        
        // Release
        case (i)
            0: req0 = 0;
            1: req1 = 0;
            2: req2 = 0;
        endcase
        @(posedge clk);
        #1;
    end
    $display("Test 9 PASS: Write enable propagation");
    
    // Test 10: Strobe propagation
    apply_reset;
    for (i = 0; i < 3; i++) begin
        case (i)
            0: begin
                req0 = 1; req1 = 0; req2 = 0;
                addr0_i = 8'h60; data0_i = 8'hF0; stb0_i = 1; we0_i = 1;
            end
            1: begin
                req0 = 0; req1 = 1; req2 = 0;
                addr1_i = 8'h61; data1_i = 8'hF1; stb1_i = 0; we1_i = 0;
            end
            2: begin
                req0 = 0; req1 = 0; req2 = 1;
                addr2_i = 8'h62; data2_i = 8'hF2; stb2_i = 1; we2_i = 1;
            end
        endcase
        @(posedge clk);
        #1;
        check_single_grant(i, "STB propagation");
        
        // Check STB value
        case (i)
            0: if (stb_o !== 1) $fatal(1, "FAIL: STB propagation - Master 0 expected 1");
            1: if (stb_o !== 0) $fatal(1, "FAIL: STB propagation - Master 1 expected 0");
            2: if (stb_o !== 1) $fatal(1, "FAIL: STB propagation - Master 2 expected 1");
        endcase
        
        // Release
        case (i)
            0: req0 = 0;
            1: req1 = 0;
            2: req2 = 0;
        endcase
        @(posedge clk);
        #1;
    end
    $display("Test 10 PASS: Strobe propagation");
    
    // Test 11: Reset during operation
    apply_reset;
    req0 = 1;
    addr0_i = 8'h80; data0_i = 8'hA8; stb0_i = 1; we0_i = 1;
    @(posedge clk);
    #1;
    check_single_grant(0, "Before reset");
    
    // Apply reset
    rst = 1;
    @(posedge clk);
    #1;
    check_no_grant("After reset");
    
    // Release reset
    rst = 0;
    @(posedge clk);
    #1;
    check_no_grant("After reset release");
    $display("Test 11 PASS: Reset during operation");
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
