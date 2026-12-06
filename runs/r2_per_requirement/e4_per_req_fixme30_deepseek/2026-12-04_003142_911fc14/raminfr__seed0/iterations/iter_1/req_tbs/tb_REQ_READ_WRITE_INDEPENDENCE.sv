`timescale 1ns/1ps

module tb_REQ_READ_WRITE_INDEPENDENCE;
    // DUT parameters
    parameter ADDR_WIDTH = 4;
    parameter DATA_WIDTH = 8;
    parameter DEPTH = 16;
    
    // Testbench signals
    reg clk;
    reg we;
    reg [ADDR_WIDTH-1:0] a;
    reg [ADDR_WIDTH-1:0] dpra;
    reg [DATA_WIDTH-1:0] di;
    wire [DATA_WIDTH-1:0] dpo;
    
    // Expected memory model
    reg [DATA_WIDTH-1:0] mem_expected [0:DEPTH-1];
    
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
    
    // Task to initialize memory through legal write operations
    task initialize_memory;
        integer i;
        begin
            for (i = 0; i < DEPTH; i = i + 1) begin
                @(negedge clk);
                we = 1;
                a = i;
                di = i * 3;  // Pattern: 0, 3, 6, 9, ...
                mem_expected[i] = i * 3;
                @(posedge clk);
                #1;
            end
            we = 0;
        end
    endtask
    
    // Task to check read output
    task check_read;
        input [ADDR_WIDTH-1:0] addr;
        input [DATA_WIDTH-1:0] expected;
        begin
            #1;  // Small delay for combinational read to settle
            if (dpo !== expected) begin
                $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address %0d: expected %0d, got %0d", 
                       addr, expected, dpo);
            end
        end
    endtask
    
    // Test scenario: write_first_read_last
    // Write to address A, then read from address B (different from A)
    task test_write_first_read_last;
        reg [ADDR_WIDTH-1:0] write_addr;
        reg [ADDR_WIDTH-1:0] read_addr;
        reg [DATA_WIDTH-1:0] write_data;
        reg [DATA_WIDTH-1:0] read_data;
        begin
            $display("  Testing write_first_read_last scenario");
            
            // Setup addresses
            write_addr = 4'h5;
            read_addr = 4'hA;
            write_data = 8'h55;
            
            // Step 1: Verify initial state of read_addr before write
            @(negedge clk);
            we = 0;
            dpra = read_addr;
            #1;
            check_read(read_addr, mem_expected[read_addr]);
            
            // Step 2: Perform write to write_addr
            @(negedge clk);
            we = 1;
            a = write_addr;
            di = write_data;
            dpra = read_addr;  // Keep read address at different location
            mem_expected[write_addr] = write_data;
            @(posedge clk);
            #1;
            
            // Step 3: After write, read from read_addr (different address)
            we = 0;
            dpra = read_addr;
            #1;
            check_read(read_addr, mem_expected[read_addr]);
            
            // Step 4: Verify write was successful
            dpra = write_addr;
            #1;
            check_read(write_addr, write_data);
            
            $display("  write_first_read_last scenario passed");
        end
    endtask
    
    // Test scenario: write_last_read_first
    // Read from address B, then write to address A (different from B)
    task test_write_last_read_first;
        reg [ADDR_WIDTH-1:0] write_addr;
        reg [ADDR_WIDTH-1:0] read_addr;
        reg [DATA_WIDTH-1:0] write_data;
        reg [DATA_WIDTH-1:0] read_data;
        begin
            $display("  Testing write_last_read_first scenario");
            
            // Setup addresses
            write_addr = 4'h3;
            read_addr = 4'hC;
            write_data = 8'hAA;
            
            // Step 1: Read from read_addr first (before write)
            @(negedge clk);
            we = 0;
            dpra = read_addr;
            #1;
            check_read(read_addr, mem_expected[read_addr]);
            
            // Step 2: Perform write to write_addr
            @(negedge clk);
            we = 1;
            a = write_addr;
            di = write_data;
            dpra = read_addr;  // Keep read address at different location
            mem_expected[write_addr] = write_data;
            @(posedge clk);
            #1;
            
            // Step 3: After write, verify read_addr still has old value
            we = 0;
            dpra = read_addr;
            #1;
            check_read(read_addr, mem_expected[read_addr]);
            
            // Step 4: Verify write was successful
            dpra = write_addr;
            #1;
            check_read(write_addr, write_data);
            
            $display("  write_last_read_first scenario passed");
        end
    endtask
    
    // Test simultaneous read and write at different addresses
    task test_simultaneous_read_write;
        reg [ADDR_WIDTH-1:0] write_addr;
        reg [ADDR_WIDTH-1:0] read_addr;
        reg [DATA_WIDTH-1:0] write_data;
        reg [DATA_WIDTH-1:0] read_data;
        begin
            $display("  Testing simultaneous read and write at different addresses");
            
            // Setup addresses
            write_addr = 4'h7;
            read_addr = 4'h2;
            write_data = 8'h77;
            
            // Perform simultaneous read and write
            @(negedge clk);
            we = 1;
            a = write_addr;
            di = write_data;
            dpra = read_addr;
            mem_expected[write_addr] = write_data;
            
            // Check read output during write operation (before clock edge)
            #1;
            check_read(read_addr, mem_expected[read_addr]);
            
            // Apply clock edge for write
            @(posedge clk);
            #1;
            
            // Verify write completed
            we = 0;
            dpra = write_addr;
            check_read(write_addr, write_data);
            
            // Verify read address still has old value
            dpra = read_addr;
            check_read(read_addr, mem_expected[read_addr]);
            
            $display("  Simultaneous read/write scenario passed");
        end
    endtask
    
    // Test read independence from clock (asynchronous read)
    task test_async_read;
        reg [ADDR_WIDTH-1:0] addr;
        reg [DATA_WIDTH-1:0] data;
        integer i;
        begin
            $display("  Testing asynchronous read behavior");
            
            // Test that read output changes immediately with address change
            addr = 4'h1;
            data = mem_expected[addr];
            dpra = addr;
            #1;
            check_read(addr, data);
            
            // Change address and verify immediate output change
            addr = 4'hE;
            data = mem_expected[addr];
            dpra = addr;
            #1;
            check_read(addr, data);
            
            // Test multiple address changes without clock
            for (i = 0; i < DEPTH; i = i + 1) begin
                dpra = i;
                #1;
                check_read(i, mem_expected[i]);
            end
            
            $display("  Asynchronous read scenario passed");
        end
    endtask
    
    // Test read independence from write enable
    task test_read_independent_of_we;
        reg [ADDR_WIDTH-1:0] addr;
        reg [DATA_WIDTH-1:0] data;
        begin
            $display("  Testing read independence from write enable");
            
            addr = 4'h4;
            data = mem_expected[addr];
            dpra = addr;
            
            // Read with we=0
            we = 0;
            #1;
            check_read(addr, data);
            
            // Read with we=1 (but no write operation)
            we = 1;
            a = 4'hF;  // Different address
            di = 8'hFF;
            #1;
            check_read(addr, data);
            
            // Read with we=1 and write to different address
            @(negedge clk);
            a = 4'hF;
            di = 8'hFF;
            mem_expected[4'hF] = 8'hFF;
            @(posedge clk);
            #1;
            check_read(addr, data);
            
            we = 0;
            $display("  Read independence from write enable scenario passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        integer i;
        
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Initialize expected memory
        for (i = 0; i < DEPTH; i = i + 1) begin
            mem_expected[i] = 0;
        end
        
        $display("Starting REQ_READ_WRITE_INDEPENDENCE tests");
        
        // Initialize memory with known values
        initialize_memory();
        $display("Memory initialized");
        
        // Run test scenarios
        test_write_first_read_last();
        test_write_last_read_first();
        test_simultaneous_read_write();
        test_async_read();
        test_read_independent_of_we();
        
        // All tests passed
        $display("PASS: [REQ_READ_WRITE_INDEPENDENCE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Testbench timeout");
    end

endmodule
