module tb_REQ_READ_ADDRESS_CHANGE;
    // DUT interface
    logic clk;
    logic we;
    logic [3:0] a;
    logic [3:0] dpra;
    logic [7:0] di;
    logic [7:0] dpo;
    
    // Testbench constants
    localparam ADDR_WIDTH = 4;
    localparam DATA_WIDTH = 8;
    localparam DEPTH = 16;
    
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
    
    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to write data
    task automatic write_data(input [3:0] addr, input [7:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
    endtask
    
    // Task to check read output
    task automatic check_read(input [3:0] addr, input [7:0] expected, input string scenario);
        dpra = addr;
        #1; // Allow combinational path to settle
        if (dpo !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] %s: dpra=%0d expected=%0d got=%0d", 
                   scenario, addr, expected, dpo);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Wait for reset/initialization
        @(negedge clk);
        
        // Write test data to all addresses
        for (int i = 0; i < DEPTH; i++) begin
            write_data(i[3:0], i[7:0]);
        end
        
        // Test 1: read_first_clock_low - Read address changes while clock is low
        @(negedge clk);
        dpra = 4'h0;
        #1;
        if (dpo !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: initial read failed");
        end
        
        // Change read address while clock is low
        dpra = 4'h5;
        #1;
        if (dpo !== 8'h05) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: address change to 5 failed");
        end
        
        // Change to another address while still low
        dpra = 4'hA;
        #1;
        if (dpo !== 8'h0A) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_low: address change to A failed");
        end
        
        // Test 2: read_last_clock_low - Read address changes at end of clock low period
        @(negedge clk);
        dpra = 4'h1;
        #1;
        if (dpo !== 8'h01) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: initial read failed");
        end
        
        // Change address just before clock rises
        dpra = 4'hF;
        #3; // Wait until just before posedge
        if (dpo !== 8'h0F) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_low: address change to F failed");
        end
        
        // Test 3: read_first_clock_high - Read address changes while clock is high
        @(posedge clk);
        #1;
        dpra = 4'h2;
        #1;
        if (dpo !== 8'h02) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: address change to 2 failed");
        end
        
        // Change to another address while still high
        dpra = 4'h7;
        #1;
        if (dpo !== 8'h07) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_first_clock_high: address change to 7 failed");
        end
        
        // Test 4: read_last_clock_high - Read address changes at end of clock high period
        @(posedge clk);
        #1;
        dpra = 4'h3;
        #1;
        if (dpo !== 8'h03) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: initial read failed");
        end
        
        // Change address just before clock falls
        dpra = 4'hC;
        #3; // Wait until just before negedge
        if (dpo !== 8'h0C) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read_last_clock_high: address change to C failed");
        end
        
        // Additional corner case: rapid address changes
        @(negedge clk);
        dpra = 4'h4;
        #1;
        if (dpo !== 8'h04) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid changes: first address failed");
        end
        
        dpra = 4'h8;
        #1;
        if (dpo !== 8'h08) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid changes: second address failed");
        end
        
        dpra = 4'h0;
        #1;
        if (dpo !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] rapid changes: third address failed");
        end
        
        // Test with write operation happening simultaneously
        @(negedge clk);
        we = 1;
        a = 4'hB;
        di = 8'hAB;
        dpra = 4'hB;
        @(posedge clk);
        #1;
        we = 0;
        // After write, read should show new data (asynchronous read)
        if (dpo !== 8'hAB) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] write-read same address: expected %0h got %0h", 8'hAB, dpo);
        end
        
        // Verify read of different address during write
        dpra = 4'h6;
        #1;
        if (dpo !== 8'h06) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] read during write: expected %0h got %0h", 8'h06, dpo);
        end
        
        // Final check: verify all addresses still readable
        for (int i = 0; i < DEPTH; i++) begin
            if (i != 4'hB) begin
                check_read(i[3:0], i[7:0], "final verification");
            end
        end
        
        // Check the modified address
        check_read(4'hB, 8'hAB, "final verification modified");
        
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Testbench timeout");
    end

endmodule
