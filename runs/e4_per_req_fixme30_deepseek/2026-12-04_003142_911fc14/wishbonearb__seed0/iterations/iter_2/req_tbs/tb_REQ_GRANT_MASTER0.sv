`timescale 1ns/1ps

module tb_REQ_GRANT_MASTER0;
    // DUT interface signals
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
    
    // Helper task to wait for a clock edge and settle
    task wait_clk();
        @(posedge clk);
        #5; // Allow DUT outputs to settle after clock edge
    endtask
    
    // Helper task to wait for grant assertion with timeout
    task wait_for_grant(input logic grant_signal, input int timeout_cycles);
        int count;
        count = 0;
        while (grant_signal !== 1 && count < timeout_cycles) begin
            wait_clk();
            count++;
        end
        if (grant_signal !== 1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Timeout waiting for grant");
        end
    endtask
    
    // Test control
    initial begin
        // Initialize all inputs
        rst = 1;
        addr0_i = 8'h00;
        data0_i = 8'h00;
        stb0_i = 0;
        we0_i = 0;
        req0 = 0;
        addr1_i = 8'h00;
        data1_i = 8'h00;
        stb1_i = 0;
        we1_i = 0;
        req1 = 0;
        addr2_i = 8'h00;
        data2_i = 8'h00;
        stb2_i = 0;
        we2_i = 0;
        req2 = 0;
        
        // Reset the DUT
        wait_clk();
        rst = 0;
        wait_clk();
        
        // Verify reset state
        check_reset_state();
        
        // Test 1: grant_acquisition - Master 0 requests and gets grant
        test_grant_acquisition();
        
        // Test 2: master0_granted_with_request - Verify outputs while granted
        test_granted_with_request();
        
        // Test 3: grant_retention_under_contention - Master 0 holds grant despite others
        test_grant_retention_under_contention();
        
        // Test 4: master0_granted_request_released - Master 0 releases grant
        test_granted_request_released();
        
        // Test 5: grant_release - Verify transition to REQ_1 after release
        test_grant_release();
        
        $display("PASS: [REQ_GRANT_MASTER0]");
        $finish;
    end
    
    // Task: Check reset state
    task check_reset_state();
        if (gnt0 !== 0 || gnt1 !== 0 || gnt2 !== 0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Reset state - grants not deasserted");
        end
        if (addr_o !== 8'h00 || data_o !== 8'h00 || stb_o !== 0 || we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Reset state - outputs not zero");
        end
    endtask
    
    // Task: Test grant acquisition
    task test_grant_acquisition();
        // Set master 0 request with data
        addr0_i = 8'hA5;
        data0_i = 8'h5A;
        stb0_i = 1;
        we0_i = 1;
        req0 = 1;
        
        // Wait for grant to be asserted (allow time for state transition)
        wait_for_grant(gnt0, 10);
        
        if (gnt0 !== 1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant acquisition - gnt0 not asserted");
        end
        if (gnt1 !== 0 || gnt2 !== 0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant acquisition - other grants asserted");
        end
    endtask
    
    // Task: Test granted with request
    task test_granted_with_request();
        // Verify outputs match master 0
        if (addr_o !== 8'hA5) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Granted with request - addr_o mismatch");
        end
        if (data_o !== 8'h5A) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Granted with request - data_o mismatch");
        end
        if (stb_o !== 1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Granted with request - stb_o mismatch");
        end
        if (we_o !== 1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Granted with request - we_o mismatch");
        end
    endtask
    
    // Task: Test grant retention under contention
    task test_grant_retention_under_contention();
        // Assert requests from other masters
        req1 = 1;
        req2 = 1;
        addr1_i = 8'h11;
        data1_i = 8'h22;
        stb1_i = 1;
        we1_i = 0;
        addr2_i = 8'h33;
        data2_i = 8'h44;
        stb2_i = 1;
        we2_i = 0;
        
        // Wait a few cycles
        repeat (3) wait_clk();
        
        // Master 0 should still hold grant
        if (gnt0 !== 1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant retention - gnt0 lost under contention");
        end
        if (gnt1 !== 0 || gnt2 !== 0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant retention - other grants asserted");
        end
        
        // Outputs should still reflect master 0
        if (addr_o !== 8'hA5 || data_o !== 8'h5A || stb_o !== 1 || we_o !== 1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant retention - outputs changed");
        end
    endtask
    
    // Task: Test grant release
    task test_granted_request_released();
        // Deassert master 0 request
        req0 = 0;
        
        // Wait for grant deassertion
        wait_clk();
        
        if (gnt0 !== 0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant release - gnt0 not deasserted");
        end
    endtask
    
    // Task: Test transition to REQ_1
    task test_grant_release();
        // After master 0 releases, arbiter should check master 1
        // Since req1 is still asserted, master 1 should get grant
        wait_for_grant(gnt1, 10);
        
        if (gnt1 !== 1) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant release - did not transition to REQ_1/GNT_1");
        end
        if (gnt0 !== 0 || gnt2 !== 0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant release - incorrect grant state");
        end
        
        // Verify master 1 outputs are now selected
        if (addr_o !== 8'h11 || data_o !== 8'h22 || stb_o !== 1 || we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_GRANT_MASTER0] Grant release - outputs not switched to master 1");
        end
    endtask
    
endmodule
