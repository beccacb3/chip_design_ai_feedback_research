`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
    // DUT interface
    parameter addr_width = 4;
    parameter data_width = 8;
    parameter depth = 16;
    
    logic clk;
    logic we;
    logic [addr_width-1:0] a;
    logic [addr_width-1:0] dpra;
    logic [data_width-1:0] di;
    logic [data_width-1:0] dpo;
    
    // Testbench local constants
    localparam CLK_PERIOD = 10;
    localparam logic [addr_width-1:0] FIRST_ADDR = 0;
    localparam logic [addr_width-1:0] LAST_ADDR = depth - 1;
    localparam logic [data_width-1:0] ZERO_DATA = 0;
    localparam logic [data_width-1:0] NONZERO_DATA = 8'hA5;
    
    // Expected memory model
    logic [data_width-1:0] expected_mem [depth];
    
    // DUT instantiation
    raminfr #(
        .addr_width(addr_width),
        .data_width(data_width),
        .depth(depth)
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
        forever #(CLK_PERIOD/2) clk = ~clk;
    end
    
    // Task to perform a write operation
    task automatic do_write(
        input logic [addr_width-1:0] addr,
        input logic [data_width-1:0] data
    );
        // Drive stimulus away from clock edge
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        // Wait for write to complete
        @(posedge clk);
        #1;
        // Update expected memory
        expected_mem[addr] = data;
        // Deassert write enable
        @(negedge clk);
        we = 0;
    endtask
    
    // Task to check read value
    task automatic check_read(
        input logic [addr_width-1:0] addr,
        input logic [data_width-1:0] expected_data,
        input string check_name
    );
        // Set read address
        @(negedge clk);
        dpra = addr;
        #1; // Allow combinational read to settle
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Read at addr %0d = %0h, expected %0h", 
                   check_name, addr, dpo, expected_data);
        end
    endtask
    
    // Initialize memory
    task automatic init_memory();
        for (int i = 0; i < depth; i++) begin
            expected_mem[i] = '0;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = '0;
        dpra = '0;
        di = '0;
        init_memory();
        
        // Wait for reset/initialization
        @(negedge clk);
        
        // Test 1: write_first_address
        $display("Testing write_first_address...");
        do_write(FIRST_ADDR, NONZERO_DATA);
        check_read(FIRST_ADDR, NONZERO_DATA, "write_first_address");
        
        // Test 2: write_last_address
        $display("Testing write_last_address...");
        do_write(LAST_ADDR, NONZERO_DATA);
        check_read(LAST_ADDR, NONZERO_DATA, "write_last_address");
        
        // Test 3: write_zero_data
        $display("Testing write_zero_data...");
        do_write(FIRST_ADDR, ZERO_DATA);
        check_read(FIRST_ADDR, ZERO_DATA, "write_zero_data");
        
        // Test 4: write_nonzero_data
        $display("Testing write_nonzero_data...");
        do_write(LAST_ADDR, NONZERO_DATA);
        check_read(LAST_ADDR, NONZERO_DATA, "write_nonzero_data");
        
        // Additional verification: write to multiple addresses
        $display("Testing multiple writes...");
        for (int i = 0; i < depth; i++) begin
            do_write(i[addr_width-1:0], i[data_width-1:0]);
        end
        
        // Verify all writes
        for (int i = 0; i < depth; i++) begin
            check_read(i[addr_width-1:0], i[data_width-1:0], "multiple_writes");
        end
        
        // Test write with we=0 (should not write)
        $display("Testing write disabled...");
        @(negedge clk);
        we = 0;
        a = FIRST_ADDR;
        di = ~expected_mem[FIRST_ADDR];
        @(posedge clk);
        #1;
        check_read(FIRST_ADDR, expected_mem[FIRST_ADDR], "write_disabled");
        
        // All tests passed
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout");
    end

endmodule
