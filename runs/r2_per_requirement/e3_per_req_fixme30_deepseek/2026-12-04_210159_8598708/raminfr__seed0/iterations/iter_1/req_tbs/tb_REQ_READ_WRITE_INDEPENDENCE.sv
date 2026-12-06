`timescale 1ns/1ps

module tb_REQ_READ_WRITE_INDEPENDENCE;
    // Parameters matching DUT defaults
    parameter ADDR_WIDTH = 4;
    parameter DATA_WIDTH = 8;
    parameter DEPTH = 16;
    
    // DUT signals
    logic clk;
    logic we;
    logic [ADDR_WIDTH-1:0] a;
    logic [ADDR_WIDTH-1:0] dpra;
    logic [DATA_WIDTH-1:0] di;
    logic [DATA_WIDTH-1:0] dpo;
    
    // Testbench control
    integer test_count;
    
    // DUT instantiation
    raminfr #(
        .addr_width(ADDR_WIDTH),
        .data_width(DATA_WIDTH),
        .depth(DEPTH)
    ) dut (
        .clk(clk),
        .we(we),
        .a(a),
        .dpra(dpra),
        .di(di),
        .dpo(dpo)
    );
    
    // Clock generation - 10ns period
    initial clk = 0;
    always #5 clk = ~clk;
    
    // Task to perform a write operation
    task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        begin
            @(negedge clk);
            we = 1'b1;
            a = addr;
            di = data;
            @(posedge clk);
            #2; // Increased delay to ensure write completes
            we = 1'b0;
            #1; // Additional settling time
        end
    endtask
    
    // Task to check read output
    task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected, input string scenario);
        begin
            dpra = addr;
            #5; // Increased settling time for combinational read
            if (dpo !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] %s: Read at address %0d = %0h, expected %0h", 
                       scenario, addr, dpo, expected);
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 1'b0;
        a = 0;
        dpra = 0;
        di = 0;
        test_count = 0;
        
        // Wait for reset/initialization
        #20;
        
        // Test Scenario 1: write_first_read_last
        // Write data to multiple addresses, then read them back
        $display("Starting write_first_read_last scenario...");
        
        // Write data to addresses 0-3
        write_mem(4'h0, 8'hA5);
        write_mem(4'h1, 8'h3C);
        write_mem(4'h2, 8'hF0);
        write_mem(4'h3, 8'h0F);
        
        // Read back all written data
        check_read(4'h0, 8'hA5, "write_first_read_last");
        check_read(4'h1, 8'h3C, "write_first_read_last");
        check_read(4'h2, 8'hF0, "write_first_read_last");
        check_read(4'h3, 8'h0F, "write_first_read_last");
        
        // Test Scenario 2: write_last_read_first
        // Read data first (should be previous values), then write new data
        $display("Starting write_last_read_first scenario...");
        
        // Read before write - should see old data
        check_read(4'h0, 8'hA5, "write_last_read_first");
        check_read(4'h1, 8'h3C, "write_last_read_first");
        
        // Write new data
        write_mem(4'h0, 8'h55);
        write_mem(4'h1, 8'hAA);
        
        // Read after write - should see new data
        check_read(4'h0, 8'h55, "write_last_read_first");
        check_read(4'h1, 8'hAA, "write_last_read_first");
        
        // Test simultaneous read/write at different addresses
        $display("Testing simultaneous read/write at different addresses...");
        
        // Setup: Write initial data
        write_mem(4'h5, 8'h11);
        write_mem(4'h6, 8'h22);
        
        // Simultaneous operation: write to addr 5, read from addr 6
        @(negedge clk);
        we = 1'b1;
        a = 4'h5;
        di = 8'h33;
        dpra = 4'h6;
        #5; // Check read before clock edge with settling time
        if (dpo !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Simultaneous: Read before write edge = %0h, expected %0h", 
                   dpo, 8'h22);
        end
        @(posedge clk);
        #2;
        we = 1'b0;
        #1;
        
        // Verify write completed
        check_read(4'h5, 8'h33, "simultaneous_write");
        
        // Test read during write to different address
        // Write to addr 7, read from addr 5 (just written)
        @(negedge clk);
        we = 1'b1;
        a = 4'h7;
        di = 8'h44;
        dpra = 4'h5;
        #5; // Check read before clock edge with settling time
        if (dpo !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read during write: dpo = %0h, expected %0h", 
                   dpo, 8'h33);
        end
        @(posedge clk);
        #2;
        we = 1'b0;
        #1;
        
        // Verify write completed
        check_read(4'h7, 8'h44, "write_during_read");
        
        // Test read independence from we signal
        $display("Testing read independence from write enable...");
        
        // Set we low and verify reads still work
        we = 1'b0;
        check_read(4'h0, 8'h55, "read_with_we_low");
        check_read(4'h1, 8'hAA, "read_with_we_low");
        check_read(4'h2, 8'hF0, "read_with_we_low");
        check_read(4'h3, 8'h0F, "read_with_we_low");
        
        // Test read independence from clock
        $display("Testing read independence from clock...");
        
        // Verify reads work without waiting for clock edges
        dpra = 4'h5;
        #5;
        if (dpo !== 8'h33) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Async read: dpo = %0h, expected %0h", 
                   dpo, 8'h33);
        end
        
        // Change read address without clock edge
        dpra = 4'h6;
        #5;
        if (dpo !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Async read addr change: dpo = %0h, expected %0h", 
                   dpo, 8'h22);
        end
        
        // Test boundary addresses
        $display("Testing boundary addresses...");
        
        // Write to first and last addresses
        write_mem(4'h0, 8'h01);
        write_mem(4'hF, 8'hFE);
        
        // Read boundaries
        check_read(4'h0, 8'h01, "boundary_first");
        check_read(4'hF, 8'hFE, "boundary_last");
        
        // Test all addresses with pattern
        $display("Testing full address range...");
        for (int i = 0; i < DEPTH; i++) begin
            write_mem(i[ADDR_WIDTH-1:0], i[7:0]);
        end
        
        // Read all addresses back
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i[ADDR_WIDTH-1:0], i[7:0], "full_range");
        end
        
        // Test that writes don't affect reads at different addresses
        $display("Testing write/read isolation...");
        
        // Write to addr 2, read from addr 3
        @(negedge clk);
        we = 1'b1;
        a = 4'h2;
        di = 8'h77;
        dpra = 4'h3;
        #5;
        if (dpo !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Write/read isolation: dpo = %0h, expected %0h", 
                   dpo, 8'h03);
        end
        @(posedge clk);
        #2;
        we = 1'b0;
        #1;
        
        // Verify write happened and read address unaffected
        check_read(4'h2, 8'h77, "write_isolation");
        check_read(4'h3, 8'h03, "read_isolation");
        
        // Test rapid consecutive reads
        $display("Testing rapid consecutive reads...");
        for (int i = 0; i < 8; i++) begin
            dpra = i[ADDR_WIDTH-1:0];
            #5; // Increased settling time for each read
            if (dpo !== i[7:0]) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Rapid read %0d: dpo = %0h, expected %0h", 
                       i, dpo, i[7:0]);
            end
        end
        
        // Test write with we low (should not write)
        $display("Testing write disabled with we low...");
        @(negedge clk);
        we = 1'b0;
        a = 4'h0;
        di = 8'hFF;
        @(posedge clk);
        #2;
        
        // Verify no write occurred
        check_read(4'h0, 8'h01, "write_disabled");
        
        // Final verification of all test data
        $display("Final verification...");
        check_read(4'h0, 8'h01, "final_check");
        check_read(4'h1, 8'hAA, "final_check");
        check_read(4'h2, 8'h77, "final_check");
        check_read(4'h3, 8'h03, "final_check");
        check_read(4'h5, 8'h33, "final_check");
        check_read(4'h6, 8'h22, "final_check");
        check_read(4'h7, 8'h44, "final_check");
        check_read(4'hF, 8'hFE, "final_check");
        
        // All tests passed
        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Testbench timeout");
    end

endmodule
