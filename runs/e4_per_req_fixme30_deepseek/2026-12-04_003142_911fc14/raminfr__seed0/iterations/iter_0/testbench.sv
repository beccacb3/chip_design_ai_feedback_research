`timescale 1ns/1ps

// ===== Requirement Group: REQ_READ_WRITE_INDEPENDENCE =====
module tb_REQ_READ_WRITE_INDEPENDENCE;
    reg __req_done = 1'b0;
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
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Read mismatch at address %0d: expected %0d, got %0d", 
                       addr, expected, dpo); end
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
            
            // Write operation
            @(negedge clk);
            we = 1;
            a = write_addr;
            di = write_data;
            dpra = read_addr;  // Set read address to different location
            mem_expected[write_addr] = write_data;
            @(posedge clk);
            #1;
            
            // Verify write happened
            we = 0;
            dpra = write_addr;
            check_read(write_addr, write_data);
            
            // Now read from the other address (should be initialized value)
            dpra = read_addr;
            check_read(read_addr, mem_expected[read_addr]);
            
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
            
            // First, read from read_addr (should be initialized value)
            @(negedge clk);
            we = 0;
            dpra = read_addr;
            a = write_addr;
            di = write_data;
            #1;
            check_read(read_addr, mem_expected[read_addr]);
            
            // Now perform write operation
            @(negedge clk);
            we = 1;
            mem_expected[write_addr] = write_data;
            @(posedge clk);
            #1;
            
            // Verify write happened
            we = 0;
            dpra = write_addr;
            check_read(write_addr, write_data);
            
            // Verify read_addr still has old value
            dpra = read_addr;
            check_read(read_addr, mem_expected[read_addr]);
            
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_WRITE_INDEPENDENCE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_DISABLED =====
module tb_REQ_WRITE_DISABLED;
    reg __req_done = 1'b0;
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
    integer i;
    logic [DATA_WIDTH-1:0] expected_mem [DEPTH];
    logic [DATA_WIDTH-1:0] read_data;
    
    // Clock generation - 10ns period
    initial clk = 0;
    always #5 clk = ~clk;
    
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
    
    // Task to initialize memory through legal writes
    task initialize_memory();
        begin
            // Write known values to all addresses
            for (i = 0; i < DEPTH; i = i + 1) begin
                @(negedge clk);
                we = 1'b1;
                a = i[ADDR_WIDTH-1:0];
                di = i[7:0];  // Use address as data pattern
                expected_mem[i] = i[7:0];
            end
            @(negedge clk);
            we = 1'b0;
        end
    endtask
    
    // Task to check read value
    task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
        begin
            dpra = addr;
            #1;  // Small delay for combinational read
            if (dpo !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Read mismatch at address %0d: expected %0d, got %0d", 
                       addr, expected, dpo); end
            end
        end
    endtask
    
    // Task to perform write attempt with we=0
    task write_disabled(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
        begin
            @(negedge clk);
            we = 1'b0;
            a = addr;
            di = data;
            @(posedge clk);
            #1;  // Wait for write edge to pass
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 1'b0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Initialize expected memory model
        for (i = 0; i < DEPTH; i = i + 1) begin
            expected_mem[i] = 0;
        end
        
        // Initialize memory with known values
        initialize_memory();
        
        // Test scenario: disabled_zero_data
        // Attempt to write zero data with we=0
        write_disabled(4'd0, 8'h00);
        check_read(4'd0, expected_mem[0]);
        
        // Test scenario: disabled_nonzero_data
        // Attempt to write non-zero data with we=0
        write_disabled(4'd5, 8'hA5);
        check_read(4'd5, expected_mem[5]);
        
        // Additional corner cases
        
        // Test all addresses with zero data
        for (i = 0; i < DEPTH; i = i + 1) begin
            write_disabled(i[ADDR_WIDTH-1:0], 8'h00);
            check_read(i[ADDR_WIDTH-1:0], expected_mem[i]);
        end
        
        // Test all addresses with non-zero data
        for (i = 0; i < DEPTH; i = i + 1) begin
            write_disabled(i[ADDR_WIDTH-1:0], 8'hFF);
            check_read(i[ADDR_WIDTH-1:0], expected_mem[i]);
        end
        
        // Test boundary addresses
        write_disabled(4'd0, 8'h55);
        check_read(4'd0, expected_mem[0]);
        
        write_disabled(4'd15, 8'hAA);
        check_read(4'd15, expected_mem[15]);
        
        // Test consecutive disabled writes to same address
        write_disabled(4'd3, 8'h11);
        write_disabled(4'd3, 8'h22);
        write_disabled(4'd3, 8'h33);
        check_read(4'd3, expected_mem[3]);
        
        // Verify memory still contains original data after all disabled writes
        for (i = 0; i < DEPTH; i = i + 1) begin
            check_read(i[ADDR_WIDTH-1:0], expected_mem[i]);
        end
        
        // Final verification - ensure we can still write after disabled writes
        @(negedge clk);
        we = 1'b1;
        a = 4'd7;
        di = 8'h77;
        expected_mem[7] = 8'h77;
        @(negedge clk);
        we = 1'b0;
        check_read(4'd7, 8'h77);
        
        $display("PASS: [REQ_WRITE_DISABLED]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DISABLED] Testbench timeout"); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module raminfr_combined_tb;
    tb_REQ_READ_WRITE_INDEPENDENCE u_REQ_READ_WRITE_INDEPENDENCE();
    tb_REQ_WRITE_DISABLED u_REQ_WRITE_DISABLED();

    initial begin
        wait (u_REQ_READ_WRITE_INDEPENDENCE.__req_done && u_REQ_WRITE_DISABLED.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
