`timescale 1ns/1ps

module tb_raminfr;

// Parameters matching DUT defaults
parameter ADDR_WIDTH = 4;
parameter DATA_WIDTH = 8;
parameter DEPTH = 16;

// Testbench signals
logic clk;
logic we;
logic [ADDR_WIDTH-1:0] a;
logic [ADDR_WIDTH-1:0] dpra;
logic [DATA_WIDTH-1:0] di;
logic [DATA_WIDTH-1:0] dpo;

// Expected memory model
logic [DATA_WIDTH-1:0] expected_mem [DEPTH];

// Clock generation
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

// Task to perform write
task write_mem(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] data);
    @(negedge clk);
    we = 1;
    a = addr;
    di = data;
    @(posedge clk);
    #1;
    we = 0;
    expected_mem[addr] = data;
endtask

// Task to check read
task check_read(input [ADDR_WIDTH-1:0] addr, input [DATA_WIDTH-1:0] expected);
    dpra = addr;
    #1;
    if (dpo !== expected) begin
        $fatal(1, "FAIL: Read mismatch at address %0d: expected %0d, got %0d", 
               addr, expected, dpo);
    end
endtask

// Task to initialize memory
task init_memory();
    for (int i = 0; i < DEPTH; i++) begin
        expected_mem[i] = '0;
        write_mem(i, '0);
    end
endtask

// Main test sequence
initial begin
    // Initialize signals
    we = 0;
    a = '0;
    dpra = '0;
    di = '0;
    
    // Initialize expected memory
    for (int i = 0; i < DEPTH; i++) begin
        expected_mem[i] = '0;
    end
    
    // Wait for reset/initialization
    @(negedge clk);
    
    // Test 1: Write and read all addresses with different data patterns
    $display("Test 1: Write and read all addresses");
    for (int i = 0; i < DEPTH; i++) begin
        write_mem(i, i[7:0]);
    end
    
    // Read back all addresses
    for (int i = 0; i < DEPTH; i++) begin
        check_read(i, i[7:0]);
    end
    
    // Test 2: Write with different data patterns
    $display("Test 2: Write with different data patterns");
    for (int i = 0; i < DEPTH; i++) begin
        write_mem(i, ~i[7:0]);
    end
    
    // Read back and verify
    for (int i = 0; i < DEPTH; i++) begin
        check_read(i, ~i[7:0]);
    end
    
    // Test 3: Simultaneous read and write at different addresses
    $display("Test 3: Simultaneous read and write at different addresses");
    // Write to address 0, read from address 1
    @(negedge clk);
    we = 1;
    a = 0;
    di = 8'hAA;
    dpra = 1;
    @(posedge clk);
    #1;
    we = 0;
    expected_mem[0] = 8'hAA;
    if (dpo !== expected_mem[1]) begin
        $fatal(1, "FAIL: Simultaneous read/write mismatch: expected %0d, got %0d", 
               expected_mem[1], dpo);
    end
    
    // Test 4: Write enable low - no write should occur
    $display("Test 4: Write enable low - no write");
    @(negedge clk);
    we = 0;
    a = 0;
    di = 8'h55;
    @(posedge clk);
    #1;
    check_read(0, 8'hAA); // Should still be AA
    
    // Test 5: Write to same address multiple times
    $display("Test 5: Write to same address multiple times");
    write_mem(5, 8'h11);
    write_mem(5, 8'h22);
    write_mem(5, 8'h33);
    check_read(5, 8'h33);
    
    // Test 6: Boundary addresses (0 and DEPTH-1)
    $display("Test 6: Boundary addresses");
    write_mem(0, 8'hFF);
    write_mem(DEPTH-1, 8'h00);
    check_read(0, 8'hFF);
    check_read(DEPTH-1, 8'h00);
    
    // Test 7: Random data patterns
    $display("Test 7: Random data patterns");
    for (int i = 0; i < 10; i++) begin
        int rand_addr;
        logic [DATA_WIDTH-1:0] rand_data;
        rand_addr = $urandom_range(0, DEPTH-1);
        rand_data = $urandom;
        write_mem(rand_addr, rand_data);
        check_read(rand_addr, rand_data);
    end
    
    // Test 8: Verify all memory contents after random writes
    $display("Test 8: Verify all memory contents");
    for (int i = 0; i < DEPTH; i++) begin
        check_read(i, expected_mem[i]);
    end
    
    // Test 9: Asynchronous read behavior
    $display("Test 9: Asynchronous read behavior");
    // Write known data
    write_mem(3, 8'hA5);
    // Change read address without clock edge
    dpra = 3;
    #1;
    if (dpo !== 8'hA5) begin
        $fatal(1, "FAIL: Asynchronous read mismatch: expected %0d, got %0d", 8'hA5, dpo);
    end
    
    // Test 10: Write with all ones and all zeros
    $display("Test 10: Write with all ones and all zeros");
    write_mem(2, 8'hFF);
    write_mem(4, 8'h00);
    check_read(2, 8'hFF);
    check_read(4, 8'h00);
    
    // Test 11: Multiple writes in consecutive clock cycles
    $display("Test 11: Multiple writes in consecutive clock cycles");
    @(negedge clk);
    we = 1;
    for (int i = 0; i < 5; i++) begin
        a = i;
        di = i + 8'h10;
        expected_mem[i] = i + 8'h10;
        @(posedge clk);
        #1;
    end
    we = 0;
    
    // Verify consecutive writes
    for (int i = 0; i < 5; i++) begin
        check_read(i, i + 8'h10);
    end
    
    // Test 12: Read address changes without write
    $display("Test 12: Read address changes without write");
    write_mem(7, 8'h77);
    write_mem(8, 8'h88);
    dpra = 7;
    #1;
    if (dpo !== 8'h77) begin
        $fatal(1, "FAIL: Read address 7 mismatch");
    end
    dpra = 8;
    #1;
    if (dpo !== 8'h88) begin
        $fatal(1, "FAIL: Read address 8 mismatch");
    end
    
    // Test 13: Write while reading same address (write-first behavior)
    $display("Test 13: Write while reading same address");
    @(negedge clk);
    we = 1;
    a = 10;
    di = 8'hAB;
    dpra = 10;
    @(posedge clk);
    #1;
    we = 0;
    expected_mem[10] = 8'hAB;
    // After write, read should show new data
    if (dpo !== 8'hAB) begin
        $fatal(1, "FAIL: Write-read same address mismatch: expected %0d, got %0d", 8'hAB, dpo);
    end
    
    // Test 14: Verify final memory state
    $display("Test 14: Final memory verification");
    for (int i = 0; i < DEPTH; i++) begin
        check_read(i, expected_mem[i]);
    end
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #10000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
