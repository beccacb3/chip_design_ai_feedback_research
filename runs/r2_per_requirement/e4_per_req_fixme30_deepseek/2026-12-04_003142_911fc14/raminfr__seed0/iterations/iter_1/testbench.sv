`timescale 1ns/1ps

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s: Read mismatch at address %0d: expected %0d, got %0d", 
                   scenario, addr, expected_data, dpo); end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        we = 0;
        a = 0;
        dpra = 0;
        di = 0;
        
        // Wait for initial settling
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
        
        // Test write with we=0 (should not write)
        $display("Testing write disabled...");
        // First write a known value to address 7
        write_data(7, 8'hAA);
        // Now attempt write with we=0
        @(negedge clk);
        we = 0;
        a = 7;
        di = 8'h55;
        @(posedge clk);
        #1;
        check_read(7, 8'hAA, "write_disabled");
        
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] simultaneous_read_write: Read mismatch at address 0: expected %0d, got %0d", 
                   8'hC0, dpo); end
        end
        we = 0;
        expected_mem[12] = 8'h77;
        
        // Verify the write from simultaneous operation
        check_read(12, 8'h77, "simultaneous_write_verify");
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Test timeout"); end
    end
    
endmodule

// ===== Requirement Group: REQ_READ_OPERATION =====
module tb_REQ_READ_OPERATION;
    reg __req_done = 1'b0;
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
  
  // Shadow memory to track expected values
  logic [DATA_WIDTH-1:0] shadow_mem [DEPTH];
  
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
  
  // Task to write data to memory and update shadow
  task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
    begin
      @(negedge clk);
      we = 1;
      a = addr;
      di = data;
      @(posedge clk);
      #1;
      we = 0;
      shadow_mem[addr] = data;
    end
  endtask
  
  // Task to check read output against shadow memory
  task check_read(input [ADDR_WIDTH-1:0] addr, input string scenario);
    logic [DATA_WIDTH-1:0] expected;
    begin
      expected = shadow_mem[addr];
      dpra = addr;
      #1; // Allow combinational read to settle
      if (dpo !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] %s: dpo = %0h, expected %0h at address %0h", 
               scenario, dpo, expected, addr); end
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize signals
    we = 0;
    a = 0;
    dpra = 0;
    di = 0;
    
    // Initialize shadow memory
    for (int i = 0; i < DEPTH; i++) begin
      shadow_mem[i] = 8'h00;
    end
    
    // Wait for initialization
    @(negedge clk);
    
    // Test 1: read_first_address
    write_mem(4'h0, 8'hA5);
    check_read(4'h0, "read_first_address");
    
    // Test 2: read_last_address
    write_mem(4'hF, 8'h3C);
    check_read(4'hF, "read_last_address");
    
    // Test 3: read_zero_data
    write_mem(4'h5, 8'h00);
    check_read(4'h5, "read_zero_data");
    
    // Test 4: read_nonzero_data
    write_mem(4'h7, 8'hFF);
    check_read(4'h7, "read_nonzero_data");
    
    // Additional verification: continuous availability
    write_mem(4'h3, 8'h55);
    check_read(4'h3, "continuous_read_1");
    check_read(4'h3, "continuous_read_2");
    check_read(4'h3, "continuous_read_3");
    
    // Verify read is independent of write enable
    we = 0;
    dpra = 4'h3;
    #1;
    if (dpo !== shadow_mem[4'h3]) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] read independent of we: dpo = %0h, expected %0h", dpo, shadow_mem[4'h3]); end
    end
    
    // Verify read is asynchronous (no clock edge needed)
    dpra = 4'h0;
    #1;
    if (dpo !== shadow_mem[4'h0]) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] asynchronous read: dpo = %0h, expected %0h", dpo, shadow_mem[4'h0]); end
    end
    
    // Verify read from different addresses simultaneously
    @(negedge clk);
    we = 1;
    a = 4'h2;
    di = 8'h11;
    dpra = 4'h0;
    @(posedge clk);
    #1;
    we = 0;
    shadow_mem[4'h2] = 8'h11;
    if (dpo !== shadow_mem[4'h0]) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] simultaneous read/write: dpo = %0h, expected %0h", dpo, shadow_mem[4'h0]); end
    end
    
    // Verify the write to address 2 was successful
    check_read(4'h2, "write_during_read");
    
    // Test all addresses with different data patterns
    for (int i = 0; i < DEPTH; i++) begin
      write_mem(i[ADDR_WIDTH-1:0], i[7:0]);
    end
    
    // Read back all addresses
    for (int i = 0; i < DEPTH; i++) begin
      check_read(i[ADDR_WIDTH-1:0], $sformatf("address_%0d", i));
    end
    
    // Test boundary conditions
    write_mem(4'h0, 8'h01);
    write_mem(4'hF, 8'hFE);
    check_read(4'h0, "boundary_addr_0");
    check_read(4'hF, "boundary_addr_15");
    
    // Test data width boundaries
    write_mem(4'h1, 8'h00);
    check_read(4'h1, "data_min");
    write_mem(4'h2, 8'hFF);
    check_read(4'h2, "data_max");
    
    // Test random address access
    write_mem(4'hA, 8'h5A);
    check_read(4'hA, "random_addr");
    
    // Final check: ensure all previous data still readable
    check_read(4'h0, "final_check_addr_0");
    check_read(4'hF, "final_check_addr_15");
    check_read(4'h5, "final_check_addr_5");
    check_read(4'h7, "final_check_addr_7");
    
    $display("PASS: [REQ_READ_OPERATION]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #1000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_OPERATION] Test timeout"); end
  end
  
endmodule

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
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();
    tb_REQ_READ_OPERATION u_REQ_READ_OPERATION();
    tb_REQ_READ_WRITE_INDEPENDENCE u_REQ_READ_WRITE_INDEPENDENCE();
    tb_REQ_WRITE_DISABLED u_REQ_WRITE_DISABLED();

    initial begin
        wait (u_REQ_WRITE_OPERATION.__req_done && u_REQ_READ_OPERATION.__req_done && u_REQ_READ_WRITE_INDEPENDENCE.__req_done && u_REQ_WRITE_DISABLED.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
