module tb_REQ_WRITE_OPERATION;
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
    
    // Expected memory model
    logic [DATA_WIDTH-1:0] expected_mem [0:DEPTH-1];
    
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
    
    // Task to perform write operation
    task automatic write_data(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] data
    );
        @(negedge clk);
        we = 1;
        a = addr;
        di = data;
        @(posedge clk);
        #1;
        we = 0;
        expected_mem[addr] = data;
    endtask
    
    // Task to check read operation
    task automatic check_read(
        input logic [ADDR_WIDTH-1:0] addr,
        input logic [DATA_WIDTH-1:0] expected_data,
        input string scenario
    );
        dpra = addr;
        #1;
        if (dpo !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Read mismatch at address %0d: expected %0d, got %0d", 
                   scenario, addr, expected_data, dpo);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Initialize expected memory
        for (int i = 0; i < DEPTH; i++) begin
            expected_mem[i] = 0;
        end
        
        // Wait for reset/initialization
        @(negedge clk);
        
        // Test 1: write_first_address
        $display("Testing write_first_address...");
        write_data(0, 8'hA5);
        check_read(0, 8'hA5, "write_first_address");
        
        // Test 2: write_last_address
        $display("Testing write_last_address...");
        write_data(DEPTH-1, 8'h5A);
        check_read(DEPTH-1, 8'h5A, "write_last_address");
        
        // Test 3: write_zero_data
        $display("Testing write_zero_data...");
        write_data(5, 8'h00);
        check_read(5, 8'h00, "write_zero_data");
        
        // Test 4: write_nonzero_data
        $display("Testing write_nonzero_data...");
        write_data(10, 8'hFF);
        check_read(10, 8'hFF, "write_nonzero_data");
        
        // Additional verification: write to multiple addresses and verify
        $display("Testing multiple writes...");
        for (int i = 0; i < DEPTH; i += 4) begin
            write_data(i, i[7:0]);
        end
        
        // Verify all written addresses
        for (int i = 0; i < DEPTH; i += 4) begin
            check_read(i, i[7:0], "multiple_writes");
        end
        
        // Verify that unwritten addresses still have expected values
        check_read(1, 8'h00, "unwritten_address");
        check_read(2, 8'h00, "unwritten_address");
        check_read(3, 8'h00, "unwritten_address");
        
        // Test write with we=0 (should not write)
        $display("Testing write disabled...");
        @(negedge clk);
        we = 0;
        a = 7;
        di = 8'h55;
        @(posedge clk);
        #1;
        check_read(7, 8'h00, "write_disabled");
        
        // Test consecutive writes to same address
        $display("Testing consecutive writes...");
        write_data(3, 8'h11);
        write_data(3, 8'h22);
        write_data(3, 8'h33);
        check_read(3, 8'h33, "consecutive_writes");
        
        // Test write to all addresses
        $display("Testing full memory write...");
        for (int i = 0; i < DEPTH; i++) begin
            write_data(i, 8'hC0 | i[3:0]);
        end
        
        // Verify all addresses
        for (int i = 0; i < DEPTH; i++) begin
            check_read(i, 8'hC0 | i[3:0], "full_memory_write");
        end
        
        // Test simultaneous read and write at different addresses
        $display("Testing simultaneous read/write...");
        @(negedge clk);
        we = 1;
        a = 12;
        di = 8'h77;
        dpra = 0;  // Read from address 0 which should have 8'hC0
        @(posedge clk);
        #1;
        if (dpo !== 8'hC0) begin
            $fatal(1, "FAIL: [REQ_WRITE_OPERATION] simultaneous_read_write: Read mismatch at address 0: expected %0d, got %0d", 
                   8'hC0, dpo);
        end
        we = 0;
        expected_mem[12] = 8'h77;
        
        // Verify the write from simultaneous operation
        check_read(12, 8'h77, "simultaneous_write_verify");
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test timeout");
    end
    
endmodule
