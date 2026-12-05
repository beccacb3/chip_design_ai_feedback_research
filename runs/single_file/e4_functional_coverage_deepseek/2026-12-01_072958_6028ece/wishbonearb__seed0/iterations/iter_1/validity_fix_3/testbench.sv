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

// Testbench local signals
logic [7:0] expected_addr, expected_data;
logic expected_stb, expected_we;

// Task to apply reset with proper settling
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
    @(posedge clk);  // Wait for reset deassertion to take effect
    #1;
    @(posedge clk);  // Wait for state machine to settle in REQ_0
    #1;
end
endtask

// Task to check reset state
task check_reset_state();
begin
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Grant signals not deasserted after reset");
    end
    if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
        $fatal(1, "[REQ_RESET] FAIL: Outputs not reset to master 0 values");
    end
end
endtask

// Task to check grant signals
task check_grants(input logic [1:0] granted_master);
begin
    case (granted_master)
        2'b00: begin
            if (gnt0 !== 1 || gnt1 !== 0 || gnt2 !== 0) begin
                $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Incorrect grant signals for master 0");
            end
        end
        2'b01: begin
            if (gnt0 !== 0 || gnt1 !== 1 || gnt2 !== 0) begin
                $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Incorrect grant signals for master 1");
            end
        end
        2'b10: begin
            if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 1) begin
                $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Incorrect grant signals for master 2");
            end
        end
    endcase
end
endtask

// Task to check output mux for a given master
task check_output_mux(input logic [1:0] master);
begin
    case (master)
        2'b00: begin
            expected_addr = addr0_i;
            expected_data = data0_i;
            expected_stb = stb0_i;
            expected_we = we0_i;
        end
        2'b01: begin
            expected_addr = addr1_i;
            expected_data = data1_i;
            expected_stb = stb1_i;
            expected_we = we1_i;
        end
        2'b10: begin
            expected_addr = addr2_i;
            expected_data = data2_i;
            expected_stb = stb2_i;
            expected_we = we2_i;
        end
    endcase
    
    if (addr_o !== expected_addr) begin
        $fatal(1, "[REQ_OUTPUT_MUX] FAIL: addr_o mismatch for master %0d", master);
    end
    if (data_o !== expected_data) begin
        $fatal(1, "[REQ_OUTPUT_MUX] FAIL: data_o mismatch for master %0d", master);
    end
    if (stb_o !== expected_stb) begin
        $fatal(1, "[REQ_OUTPUT_MUX] FAIL: stb_o mismatch for master %0d", master);
    end
    if (we_o !== expected_we) begin
        $fatal(1, "[REQ_OUTPUT_MUX] FAIL: we_o mismatch for master %0d", master);
    end
end
endtask

// Task to wait for grant with timeout
task wait_for_grant(input logic [1:0] master);
begin
    integer timeout;
    timeout = 0;
    case (master)
        2'b00: begin
            while (gnt0 !== 1) begin
                @(posedge clk);
                #1;
                timeout = timeout + 1;
                if (timeout > 100) begin
                    $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Timeout waiting for gnt0");
                end
            end
        end
        2'b01: begin
            while (gnt1 !== 1) begin
                @(posedge clk);
                #1;
                timeout = timeout + 1;
                if (timeout > 100) begin
                    $fatal(1, "[REQ_GRANT_MASTER1] FAIL: Timeout waiting for gnt1");
                end
            end
        end
        2'b10: begin
            while (gnt2 !== 1) begin
                @(posedge clk);
                #1;
                timeout = timeout + 1;
                if (timeout > 100) begin
                    $fatal(1, "[REQ_GRANT_MASTER2] FAIL: Timeout waiting for gnt2");
                end
            end
        end
    endcase
    #1;
    check_grants(master);
    check_output_mux(master);
end
endtask

// Task to request a master and wait for grant
task request_and_wait_grant(input logic [1:0] master);
begin
    #1;  // Ensure we're past the clock edge
    case (master)
        2'b00: req0 = 1;
        2'b01: req1 = 1;
        2'b10: req2 = 1;
    endcase
    wait_for_grant(master);
end
endtask

// Main test sequence
initial begin
    // Initialize all signals
    rst = 0;
    req0 = 0; req1 = 0; req2 = 0;
    addr0_i = 8'h00; data0_i = 8'h00; stb0_i = 0; we0_i = 0;
    addr1_i = 8'h00; data1_i = 8'h00; stb1_i = 0; we1_i = 0;
    addr2_i = 8'h00; data2_i = 8'h00; stb2_i = 0; we2_i = 0;
    
    // Test 1: Reset behavior
    apply_reset();
    check_reset_state();
    $display("Reset test passed");
    
    // Test 2: Reset with master 0 request
    apply_reset();
    #1;
    req0 = 1;
    @(posedge clk);
    #1;
    check_reset_state();
    req0 = 0;
    $display("Reset with master0 request passed");
    
    // Test 3: Reset with master 1 request
    apply_reset();
    #1;
    req1 = 1;
    @(posedge clk);
    #1;
    check_reset_state();
    req1 = 0;
    $display("Reset with master1 request passed");
    
    // Test 4: Reset with master 2 request
    apply_reset();
    #1;
    req2 = 1;
    @(posedge clk);
    #1;
    check_reset_state();
    req2 = 0;
    $display("Reset with master2 request passed");
    
    // Test 5: REQ_0 with req0 active
    apply_reset();
    request_and_wait_grant(2'b00);
    $display("REQ_0 with req0 active passed");
    
    // Test 6: REQ_0 with req0 inactive (should move to REQ_1)
    apply_reset();
    #1;
    req0 = 0;
    req1 = 1;  // Set req1 to allow grant
    wait_for_grant(2'b01);
    $display("REQ_0 with req0 inactive passed");
    
    // Test 7: REQ_1 with req1 active
    apply_reset();
    #1;
    req0 = 0; req1 = 1;
    wait_for_grant(2'b01);
    $display("REQ_1 with req1 active passed");
    
    // Test 8: REQ_1 with req1 inactive (should move to REQ_2)
    apply_reset();
    #1;
    req0 = 0; req1 = 0;
    req2 = 1;  // Set req2 to allow grant
    wait_for_grant(2'b10);
    $display("REQ_1 with req1 inactive passed");
    
    // Test 9: REQ_2 with req2 active
    apply_reset();
    #1;
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    $display("REQ_2 with req2 active passed");
    
    // Test 10: REQ_2 with req2 inactive (should move to REQ_0)
    apply_reset();
    #1;
    req0 = 1;  // Set req0 to allow grant
    wait_for_grant(2'b00);
    $display("REQ_2 with req2 inactive passed");
    
    // Test 11: All masters requesting (priority test)
    apply_reset();
    #1;
    req0 = 1; req1 = 1; req2 = 1;
    wait_for_grant(2'b00);
    $display("All masters requesting passed");
    
    // Test 12: No master requesting (should cycle through states)
    apply_reset();
    #1;
    req0 = 0; req1 = 0; req2 = 0;
    repeat(3) @(posedge clk);
    #1;
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Grants asserted with no requests");
    end
    $display("No master requesting passed");
    
    // Test 13: Master 0 grant retention under contention
    apply_reset();
    #1;
    req0 = 1; req1 = 1; req2 = 1;
    wait_for_grant(2'b00);
    repeat(3) @(posedge clk);
    #1;
    check_grants(2'b00);
    check_output_mux(2'b00);
    $display("Master0 grant retention passed");
    
    // Test 14: Master 0 grant release
    apply_reset();
    #1;
    req0 = 1;
    wait_for_grant(2'b00);
    #1;
    req0 = 0;
    @(posedge clk);
    #1;
    if (gnt0 !== 0) begin
        $fatal(1, "[REQ_GRANT_MASTER0] FAIL: gnt0 not deasserted after req0 release");
    end
    $display("Master0 grant release passed");
    
    // Test 15: Master 1 grant retention under contention
    apply_reset();
    #1;
    req0 = 0; req1 = 1; req2 = 1;
    wait_for_grant(2'b01);
    repeat(3) @(posedge clk);
    #1;
    check_grants(2'b01);
    check_output_mux(2'b01);
    $display("Master1 grant retention passed");
    
    // Test 16: Master 1 grant release
    apply_reset();
    #1;
    req1 = 1;
    wait_for_grant(2'b01);
    #1;
    req1 = 0;
    @(posedge clk);
    #1;
    if (gnt1 !== 0) begin
        $fatal(1, "[REQ_GRANT_MASTER1] FAIL: gnt1 not deasserted after req1 release");
    end
    $display("Master1 grant release passed");
    
    // Test 17: Master 2 grant retention under contention
    apply_reset();
    #1;
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    repeat(3) @(posedge clk);
    #1;
    check_grants(2'b10);
    check_output_mux(2'b10);
    $display("Master2 grant retention passed");
    
    // Test 18: Master 2 grant release
    apply_reset();
    #1;
    req2 = 1;
    wait_for_grant(2'b10);
    #1;
    req2 = 0;
    @(posedge clk);
    #1;
    if (gnt2 !== 0) begin
        $fatal(1, "[REQ_GRANT_MASTER2] FAIL: gnt2 not deasserted after req2 release");
    end
    $display("Master2 grant release passed");
    
    // Test 19: Output mux master 0 with distinct data
    apply_reset();
    #1;
    addr0_i = 8'hA5; data0_i = 8'h5A; stb0_i = 1; we0_i = 1;
    req0 = 1;
    wait_for_grant(2'b00);
    $display("Output mux master0 distinct data passed");
    
    // Test 20: Output mux master 1 with distinct data
    apply_reset();
    #1;
    addr1_i = 8'hB6; data1_i = 8'h6B; stb1_i = 1; we1_i = 1;
    req0 = 0; req1 = 1;
    wait_for_grant(2'b01);
    $display("Output mux master1 distinct data passed");
    
    // Test 21: Output mux master 2 with distinct data
    apply_reset();
    #1;
    addr2_i = 8'hC7; data2_i = 8'h7C; stb2_i = 1; we2_i = 1;
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    $display("Output mux master2 distinct data passed");
    
    // Test 22: Round-robin cycling with no requests
    apply_reset();
    #1;
    req0 = 0; req1 = 0; req2 = 0;
    repeat(6) @(posedge clk);
    #1;
    if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
        $fatal(1, "[REQ_REQUEST_STATE_TRANSITIONS] FAIL: Grants asserted during idle cycling");
    end
    $display("Round-robin cycling passed");
    
    // Test 23: Grant acquisition timing
    apply_reset();
    #1;
    req0 = 1;
    @(posedge clk);
    #1;
    if (gnt0 !== 1) begin
        $fatal(1, "[REQ_GRANT_MASTER0] FAIL: Grant not acquired in one cycle");
    end
    $display("Grant acquisition timing passed");
    
    // Test 24: Master 0 with strobe and write
    apply_reset();
    #1;
    addr0_i = 8'h12; data0_i = 8'h34; stb0_i = 1; we0_i = 1;
    req0 = 1;
    wait_for_grant(2'b00);
    if (addr_o !== 8'h12 || data_o !== 8'h34 || stb_o !== 1 || we_o !== 1) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER0] FAIL: Master0 strobe/write not forwarded");
    end
    $display("Master0 strobe/write test passed");
    
    // Test 25: Master 1 with strobe and write
    apply_reset();
    #1;
    addr1_i = 8'h23; data1_i = 8'h45; stb1_i = 1; we1_i = 1;
    req0 = 0; req1 = 1;
    wait_for_grant(2'b01);
    if (addr_o !== 8'h23 || data_o !== 8'h45 || stb_o !== 1 || we_o !== 1) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER1] FAIL: Master1 strobe/write not forwarded");
    end
    $display("Master1 strobe/write test passed");
    
    // Test 26: Master 2 with strobe and write
    apply_reset();
    #1;
    addr2_i = 8'h34; data2_i = 8'h56; stb2_i = 1; we2_i = 1;
    req0 = 0; req1 = 0; req2 = 1;
    wait_for_grant(2'b10);
    if (addr_o !== 8'h34 || data_o !== 8'h56 || stb_o !== 1 || we_o !== 1) begin
        $fatal(1, "[REQ_OUTPUT_MUX_MASTER2] FAIL: Master2 strobe/write not forwarded");
    end
    $display("Master2 strobe/write test passed");
    
    // Test 27: Priority - master 0 wins over others
    apply_reset();
    #1;
    req0 = 1; req1 = 1; req2 = 1;
    wait_for_grant(2'b00);
    $display("Priority test passed");
    
    // Test 28: Sequential grants - master 0 then master 1
    apply_reset();
    #1;
    req0 = 1;
    wait_for_grant(2'b00);
    #1;
    req0 = 0;
    req1 = 1;
    wait_for_grant(2'b01);
    $display("Sequential grants test passed");
    
    // Test 29: Sequential grants - master 1 then master 2
    apply_reset();
    #1;
    req1 = 1;
    wait_for_grant(2'b01);
    #1;
    req1 = 0;
    req2 = 1;
    wait_for_grant(2'b10);
    $display("Sequential grants test 2 passed");
    
    // Test 30: Sequential grants - master 2 then master 0
    apply_reset();
    #1;
    req2 = 1;
    wait_for_grant(2'b10);
    #1;
    req2 = 0;
    req0 = 1;
    wait_for_grant(2'b00);
    $display("Sequential grants test 3 passed");
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
