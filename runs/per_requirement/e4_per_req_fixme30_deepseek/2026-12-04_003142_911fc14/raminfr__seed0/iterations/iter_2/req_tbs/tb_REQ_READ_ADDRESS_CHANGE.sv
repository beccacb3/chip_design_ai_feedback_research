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
    
    // Clock generation - single driver
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // Task to write data to memory
    task automatic write_mem(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] data);
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
    endtask
    
    // Task to check read address change behavior
    task automatic check_read_change(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] expected);
        #1; // Small delay for combinational path
        if (dpo !== expected) begin
            $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Read address change mismatch: dpra=%0d expected=%0d got=%0d", 
                   addr, expected, dpo);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Local variables for loop computations
        logic [ADDR_WIDTH-1:0] addr_temp;
        logic [DATA_WIDTH-1:0] data_temp;
        
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Wait for initialization
        @(negedge clk);
        
        // Write test data to all addresses
        for (int i = 0; i < DEPTH; i++) begin
            addr_temp = i[ADDR_WIDTH-1:0];
            data_temp = (i * 3 + 1);
            write_mem(addr_temp, data_temp);
        end
        
        // Test scenario: read_first_clock_low
        // Read address changes while clock is low
        @(negedge clk);
        dpra = 0;
        #1;
        check_read_change(0, 1);
        
        @(negedge clk);
        dpra = 1;
        #1;
        check_read_change(1, 4);
        
        @(negedge clk);
        dpra = 2;
        #1;
        check_read_change(2, 7);
        
        // Test scenario: read_last_clock_low
        // Read address changes just before clock goes high
        @(negedge clk);
        dpra = 3;
        #1;
        check_read_change(3, 10);
        
        @(posedge clk);
        #1;
        // Verify data remains stable after clock edge
        check_read_change(3, 10);
        
        // Test scenario: read_first_clock_high
        // Read address changes while clock is high
        @(posedge clk);
        #1;
        dpra = 4;
        #1;
        check_read_change(4, 13);
        
        #2;
        dpra = 5;
        #1;
        check_read_change(5, 16);
        
        #2;
        dpra = 6;
        #1;
        check_read_change(6, 19);
        
        // Test scenario: read_last_clock_high
        // Read address changes just before clock goes low
        @(posedge clk);
        #1;
        dpra = 7;
        #1;
        check_read_change(7, 22);
        
        @(negedge clk);
        #1;
        // Verify data remains stable after clock edge
        check_read_change(7, 22);
        
        // Test random address changes
        @(negedge clk);
        dpra = 15;
        #1;
        check_read_change(15, 46);
        
        @(negedge clk);
        dpra = 8;
        #1;
        check_read_change(8, 25);
        
        @(negedge clk);
        dpra = 0;
        #1;
        check_read_change(0, 1);
        
        // Test rapid address changes
        @(negedge clk);
        for (int i = 0; i < DEPTH; i++) begin
            addr_temp = i[ADDR_WIDTH-1:0];
            data_temp = (i * 3 + 1);
            dpra = addr_temp;
            #1;
            check_read_change(addr_temp, data_temp);
        end
        
        // Test address change during write operation
        @(negedge clk);
        we = 1;
        a = 0;
        di = 8'hFF;
        dpra = 1;
        #1;
        // Read should still show old data at address 1
        check_read_change(1, 4);
        
        @(posedge clk);
        #1;
        we = 0;
        // After write, address 0 should have new data
        dpra = 0;
        #1;
        check_read_change(0, 8'hFF);
        
        // Test boundary addresses
        @(negedge clk);
        dpra = 0;
        #1;
        check_read_change(0, 8'hFF);
        
        @(negedge clk);
        dpra = DEPTH-1;
        #1;
        check_read_change(DEPTH-1, 46);
        
        // Test all addresses with different data patterns
        @(negedge clk);
        for (int i = 0; i < DEPTH; i++) begin
            addr_temp = i[ADDR_WIDTH-1:0];
            data_temp = (i * 7 + 2);
            write_mem(addr_temp, data_temp);
        end
        
        // Verify all addresses after rewrite
        @(negedge clk);
        for (int i = 0; i < DEPTH; i++) begin
            addr_temp = i[ADDR_WIDTH-1:0];
            data_temp = (i * 7 + 2);
            dpra = addr_temp;
            #1;
            check_read_change(addr_temp, data_temp);
        end
        
        // Test simultaneous read/write at different addresses
        @(negedge clk);
        we = 1;
        a = 5;
        di = 8'hA5;
        dpra = 10;
        #1;
        check_read_change(10, 72); // 10*7+2 = 72
        
        @(posedge clk);
        #1;
        we = 0;
        dpra = 5;
        #1;
        check_read_change(5, 8'hA5);
        
        // Test read address change with no clock activity
        @(negedge clk);
        dpra = 3;
        #1;
        check_read_change(3, 23); // 3*7+2 = 23
        
        // Hold clock high and change address
        #5;
        dpra = 7;
        #1;
        check_read_change(7, 51); // 7*7+2 = 51
        
        #5;
        dpra = 12;
        #1;
        check_read_change(12, 86); // 12*7+2 = 86
        
        // Hold clock low and change address
        #5;
        dpra = 2;
        #1;
        check_read_change(2, 16); // 2*7+2 = 16
        
        #5;
        dpra = 14;
        #1;
        check_read_change(14, 100); // 14*7+2 = 100
        
        // Final comprehensive check
        @(negedge clk);
        for (int i = 0; i < DEPTH; i++) begin
            addr_temp = i[ADDR_WIDTH-1:0];
            data_temp = (i * 7 + 2);
            dpra = addr_temp;
            #1;
            check_read_change(addr_temp, data_temp);
        end
        
        $display("PASS: [REQ_READ_ADDRESS_CHANGE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_READ_ADDRESS_CHANGE] Test timeout");
    end

endmodule
