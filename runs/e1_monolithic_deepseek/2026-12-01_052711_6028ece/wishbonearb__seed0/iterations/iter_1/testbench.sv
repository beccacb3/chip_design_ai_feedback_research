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
logic [7:0] expected_addr, expected_data;
logic expected_stb, expected_we;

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

// Task to check outputs
task check_outputs(input string test_name);
    if (gnt0 + gnt1 + gnt2 > 1) begin
        $fatal(1, "FAIL: %s - Multiple grants asserted", test_name);
    end
    if (gnt0) begin
        if (addr_o !== addr0_i || data_o !== data0_i || stb_o !== stb0_i || we_o !== we0_i) begin
            $fatal(1, "FAIL: %s - Master 0 outputs mismatch", test_name);
        end
    end else if (gnt1) begin
        if (addr_o !== addr1_i || data_o !== data1_i || stb_o !== stb1_i || we_o !== we1_i) begin
            $fatal(1, "FAIL: %s - Master 1 outputs mismatch", test_name);
        end
    end else if (gnt2) begin
        if (addr_o !== addr2_i || data_o !== data2_i || stb_o !== stb2_i || we_o !== we2_i) begin
            $fatal(1, "FAIL: %s - Master 2 outputs mismatch", test_name);
        end
    end else begin
        if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
            $fatal(1, "FAIL: %s - No grant but outputs not zero", test_name);
        end
    end
endtask

// Task to wait for grant
task wait_for_grant(input int master, output logic got_grant);
    int i;
    got_grant = 0;
    for (i = 0; i < 10; i++) begin
        @(posedge clk);
        #1;
        case (master)
            0: if (gnt0) got_grant = 1;
            1: if (gnt1) got_grant = 1;
            2: if (gnt2) got_grant = 1;
        endcase
        if (got_grant) i = 10; // exit loop
    end
endtask

// Test 1: Reset state
initial begin
    apply_reset;
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "FAIL: Reset - grants not deasserted");
    end
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
        $fatal(1, "FAIL: Reset - outputs not zero");
    end
    $display("Test 1 PASS: Reset state");
end

// Test 2: Master 0 priority
initial begin
    #20;
    apply_reset;
    // Request all masters
    req0 = 1; req1 = 1; req2 = 1;
    addr0_i = 8'h10; data0_i = 8'hA0; stb0_i = 1; we0_i = 1;
    addr1_i = 8'h20; data1_i = 8'hB0; stb1_i = 1; we1_i = 0;
    addr2_i = 8'h30; data2_i = 8'hC0; stb2_i = 1; we2_i = 1;
    
    @(posedge clk);
    #1;
    if (!gnt0) $fatal(1, "FAIL: Priority - Master 0 not granted");
    check_outputs("Priority test");
    
    // Release master 0 request
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt0) $fatal(1, "FAIL: Priority - Master 0 grant not released");
    $display("Test 2 PASS: Master 0 priority");
end

// Test 3: Master 1 priority over Master 2
initial begin
    #40;
    apply_reset;
    // Request masters 1 and 2
    req0 = 0; req1 = 1; req2 = 1;
    addr1_i = 8'h21; data1_i = 8'hB1; stb1_i = 1; we1_i = 0;
    addr2_i = 8'h31; data2_i = 8'hC1; stb2_i = 1; we2_i = 1;
    
    @(posedge clk);
    #1;
    if (!gnt1) $fatal(1, "FAIL: Priority - Master 1 not granted over Master 2");
    check_outputs("Priority test 1v2");
    
    // Release master 1
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt1) $fatal(1, "FAIL: Priority - Master 1 grant not released");
    $display("Test 3 PASS: Master 1 priority over Master 2");
end

// Test 4: Master 2 when only request
initial begin
    #60;
    apply_reset;
    // Only master 2 requests
    req0 = 0; req1 = 0; req2 = 1;
    addr2_i = 8'h32; data2_i = 8'hC2; stb2_i = 1; we2_i = 0;
    
    @(posedge clk);
    #1;
    if (!gnt2) $fatal(1, "FAIL: Master 2 - not granted when only request");
    check_outputs("Master 2 only test");
    
    // Release master 2
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt2) $fatal(1, "FAIL: Master 2 - grant not released");
    $display("Test 4 PASS: Master 2 only request");
end

// Test 5: Round-robin cycling
initial begin
    #80;
    apply_reset;
    // Test round-robin: request master 2, then master 1, then master 0
    req0 = 0; req1 = 0; req2 = 1;
    addr2_i = 8'h33; data2_i = 8'hC3; stb2_i = 1; we2_i = 1;
    
    @(posedge clk);
    #1;
    if (!gnt2) $fatal(1, "FAIL: Round-robin - Master 2 not granted first");
    
    // Release master 2, request master 1
    req2 = 0; req1 = 1;
    addr1_i = 8'h22; data1_i = 8'hB2; stb1_i = 1; we1_i = 0;
    @(posedge clk);
    #1;
    if (!gnt1) $fatal(1, "FAIL: Round-robin - Master 1 not granted after Master 2");
    
    // Release master 1, request master 0
    req1 = 0; req0 = 1;
    addr0_i = 8'h11; data0_i = 8'hA1; stb0_i = 1; we0_i = 1;
    @(posedge clk);
    #1;
    if (!gnt0) $fatal(1, "FAIL: Round-robin - Master 0 not granted after Master 1");
    
    $display("Test 5 PASS: Round-robin cycling");
end

// Test 6: Grant held while request active
initial begin
    #100;
    apply_reset;
    // Master 0 requests and holds
    req0 = 1;
    addr0_i = 8'h12; data0_i = 8'hA2; stb0_i = 1; we0_i = 1;
    
    @(posedge clk);
    #1;
    if (!gnt0) $fatal(1, "FAIL: Grant hold - Master 0 not granted");
    
    // Hold for multiple cycles
    repeat (3) begin
        @(posedge clk);
        #1;
        if (!gnt0) $fatal(1, "FAIL: Grant hold - Master 0 grant dropped");
        check_outputs("Grant hold test");
    end
    
    // Release
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt0) $fatal(1, "FAIL: Grant hold - Master 0 grant not released");
    $display("Test 6 PASS: Grant held while request active");
end

// Test 7: No grant when no requests
initial begin
    #120;
    apply_reset;
    // No requests
    req0 = 0; req1 = 0; req2 = 0;
    
    repeat (3) begin
        @(posedge clk);
        #1;
        if (gnt0 || gnt1 || gnt2) $fatal(1, "FAIL: No request - grant asserted");
        check_outputs("No request test");
    end
    $display("Test 7 PASS: No grant when no requests");
end

// Test 8: Data and address propagation
initial begin
    #140;
    apply_reset;
    // Test each master's data propagation
    for (int m = 0; m < 3; m++) begin
        // Set up request for master m
        case (m)
            0: begin
                req0 = 1; req1 = 0; req2 = 0;
                addr0_i = 8'h40 + m; data0_i = 8'hD0 + m; stb0_i = 1; we0_i = 1;
            end
            1: begin
                req0 = 0; req1 = 1; req2 = 0;
                addr1_i = 8'h40 + m; data1_i = 8'hD0 + m; stb1_i = 1; we1_i = 0;
            end
            2: begin
                req0 = 0; req1 = 0; req2 = 1;
                addr2_i = 8'h40 + m; data2_i = 8'hD0 + m; stb2_i = 1; we2_i = 1;
            end
        endcase
        
        @(posedge clk);
        #1;
        case (m)
            0: if (!gnt0) $fatal(1, "FAIL: Data propagation - Master 0 not granted");
            1: if (!gnt1) $fatal(1, "FAIL: Data propagation - Master 1 not granted");
            2: if (!gnt2) $fatal(1, "FAIL: Data propagation - Master 2 not granted");
        endcase
        check_outputs("Data propagation test");
        
        // Release request
        case (m)
            0: req0 = 0;
            1: req1 = 0;
            2: req2 = 0;
        endcase
        @(posedge clk);
        #1;
    end
    $display("Test 8 PASS: Data and address propagation");
end

// Test 9: Write enable propagation
initial begin
    #160;
    apply_reset;
    // Test write enable for each master
    for (int m = 0; m < 3; m++) begin
        case (m)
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
        case (m)
            0: if (!gnt0 || we_o !== 1) $fatal(1, "FAIL: WE propagation - Master 0");
            1: if (!gnt1 || we_o !== 0) $fatal(1, "FAIL: WE propagation - Master 1");
            2: if (!gnt2 || we_o !== 1) $fatal(1, "FAIL: WE propagation - Master 2");
        endcase
        
        // Release
        case (m)
            0: req0 = 0;
            1: req1 = 0;
            2: req2 = 0;
        endcase
        @(posedge clk);
        #1;
    end
    $display("Test 9 PASS: Write enable propagation");
end

// Test 10: Strobe propagation
initial begin
    #180;
    apply_reset;
    // Test strobe for each master
    for (int m = 0; m < 3; m++) begin
        case (m)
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
        case (m)
            0: if (!gnt0 || stb_o !== 1) $fatal(1, "FAIL: STB propagation - Master 0");
            1: if (!gnt1 || stb_o !== 0) $fatal(1, "FAIL: STB propagation - Master 1");
            2: if (!gnt2 || stb_o !== 1) $fatal(1, "FAIL: STB propagation - Master 2");
        endcase
        
        // Release
        case (m)
            0: req0 = 0;
            1: req1 = 0;
            2: req2 = 0;
        endcase
        @(posedge clk);
        #1;
    end
    $display("Test 10 PASS: Strobe propagation");
end

// Test 11: Priority with simultaneous requests
initial begin
    #200;
    apply_reset;
    // All masters request simultaneously
    req0 = 1; req1 = 1; req2 = 1;
    addr0_i = 8'h70; data0_i = 8'hA7; stb0_i = 1; we0_i = 1;
    addr1_i = 8'h71; data1_i = 8'hB7; stb1_i = 1; we1_i = 0;
    addr2_i = 8'h72; data2_i = 8'hC7; stb2_i = 1; we2_i = 1;
    
    @(posedge clk);
    #1;
    if (!gnt0) $fatal(1, "FAIL: Simultaneous - Master 0 not granted");
    check_outputs("Simultaneous test");
    
    // Release master 0, keep others
    req0 = 0;
    @(posedge clk);
    #1;
    if (!gnt1) $fatal(1, "FAIL: Simultaneous - Master 1 not granted after Master 0");
    check_outputs("Simultaneous test after M0");
    
    // Release master 1, keep master 2
    req1 = 0;
    @(posedge clk);
    #1;
    if (!gnt2) $fatal(1, "FAIL: Simultaneous - Master 2 not granted after Master 1");
    check_outputs("Simultaneous test after M1");
    
    $display("Test 11 PASS: Priority with simultaneous requests");
end

// Test 12: Reset during operation
initial begin
    #220;
    apply_reset;
    // Start a transaction
    req0 = 1;
    addr0_i = 8'h80; data0_i = 8'hA8; stb0_i = 1; we0_i = 1;
    @(posedge clk);
    #1;
    if (!gnt0) $fatal(1, "FAIL: Reset during op - Master 0 not granted");
    
    // Apply reset
    rst = 1;
    @(posedge clk);
    #1;
    if (gnt0 || gnt1 || gnt2) $fatal(1, "FAIL: Reset during op - grants not cleared");
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
        $fatal(1, "FAIL: Reset during op - outputs not zero");
    end
    
    // Release reset
    rst = 0;
    @(posedge clk);
    #1;
    $display("Test 12 PASS: Reset during operation");
end

// Final test completion
initial begin
    #240;
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
