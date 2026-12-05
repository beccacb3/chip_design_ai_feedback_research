`timescale 1ns/1ps

module tb_i2c_slave_model;

// DUT interface
logic scl = 1;
wire sda;
logic sda_drive = 1'bz;
logic sda_master;

// Instantiate DUT
i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
    .scl(scl),
    .sda(sda)
);

// Testbench signals
logic [7:0] mem_expected [0:3];
logic [7:0] read_data;

// I2C bus control
task i2c_start();
    sda_drive = 1;
    sda_master = 1;
    #1;
    scl = 1;
    #1;
    sda_master = 0;
    #30;  // Increased wait for debounce and detection
    scl = 0;
    #1;
endtask

task i2c_stop();
    sda_drive = 1;
    sda_master = 0;
    #1;
    scl = 1;
    #1;
    sda_master = 1;
    #30;  // Increased wait for debounce and detection
    scl = 0;
    #1;
endtask

task i2c_write_byte(input [7:0] data);
    for (int i = 7; i >= 0; i--) begin
        sda_master = data[i];
        #1;
        scl = 1;
        #1;
        scl = 0;
        #1;
    end
    // Release SDA for ACK
    sda_drive = 0;
    #1;
    scl = 1;
    #1;
    // Sample ACK
    if (sda !== 0) begin
        $fatal(1, "FAIL: Expected ACK not received");
    end
    scl = 0;
    #1;
    sda_drive = 1;
endtask

task i2c_read_byte(output [7:0] data);
    logic [7:0] read_data;
    read_data = 0;
    sda_drive = 0; // Release SDA for slave to drive
    for (int i = 7; i >= 0; i--) begin
        #1;
        scl = 1;
        #1;
        read_data[i] = sda;
        scl = 0;
        #1;
    end
    // Send ACK
    sda_drive = 1;
    sda_master = 0;
    #1;
    scl = 1;
    #1;
    scl = 0;
    #1;
    sda_drive = 1;
    data = read_data;
endtask

task i2c_read_byte_nack(output [7:0] data);
    logic [7:0] read_data;
    read_data = 0;
    sda_drive = 0; // Release SDA for slave to drive
    for (int i = 7; i >= 0; i--) begin
        #1;
        scl = 1;
        #1;
        read_data[i] = sda;
        scl = 0;
        #1;
    end
    // Send NACK
    sda_drive = 1;
    sda_master = 1;
    #1;
    scl = 1;
    #1;
    scl = 0;
    #1;
    sda_drive = 1;
    data = read_data;
endtask

// Test 1: Write operation
task test_write();
    $display("Starting write test...");
    
    // Write to address 0x02
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b0}); // Address + Write
    i2c_write_byte(8'h02); // Memory address
    i2c_write_byte(8'hA5); // Data
    i2c_stop();
    
    // Check memory
    if (dut.mem[2] !== 8'hA5) $fatal(1, "FAIL: Write data mismatch");
    mem_expected[2] = 8'hA5;
    
    // Write to address 0x00
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b0});
    i2c_write_byte(8'h00);
    i2c_write_byte(8'h3C);
    i2c_stop();
    
    if (dut.mem[0] !== 8'h3C) $fatal(1, "FAIL: Write data mismatch");
    mem_expected[0] = 8'h3C;
    
    $display("Write test passed");
endtask

// Test 2: Read operation
task test_read();
    $display("Starting read test...");
    
    // Read from address 0x02
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b1}); // Address + Read
    i2c_write_byte(8'h02); // Memory address
    i2c_read_byte(read_data);
    i2c_stop();
    
    if (read_data !== 8'hA5) $fatal(1, "FAIL: Read data mismatch, expected A5 got %02h", read_data);
    
    // Read from address 0x00
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b1});
    i2c_write_byte(8'h00);
    i2c_read_byte(read_data);
    i2c_stop();
    
    if (read_data !== 8'h3C) $fatal(1, "FAIL: Read data mismatch, expected 3C got %02h", read_data);
    
    $display("Read test passed");
endtask

// Test 3: Address mismatch
task test_address_mismatch();
    $display("Starting address mismatch test...");
    
    // Write to wrong address
    i2c_start();
    i2c_write_byte({7'b001_0001, 1'b0}); // Wrong address
    // Should not ACK, but we still need to complete the byte
    sda_drive = 0;
    #1;
    scl = 1;
    #1;
    if (sda !== 1) $fatal(1, "FAIL: Should not ACK wrong address");
    scl = 0;
    #1;
    sda_drive = 1;
    i2c_stop();
    
    // Read from wrong address
    i2c_start();
    i2c_write_byte({7'b001_0001, 1'b1}); // Wrong address
    sda_drive = 0;
    #1;
    scl = 1;
    #1;
    if (sda !== 1) $fatal(1, "FAIL: Should not ACK wrong address");
    scl = 0;
    #1;
    sda_drive = 1;
    i2c_stop();
    
    $display("Address mismatch test passed");
endtask

// Test 4: Start/Stop detection
task test_start_stop();
    $display("Starting start/stop detection test...");
    
    // Test start condition
    sda_drive = 1;
    sda_master = 1;
    #1;
    scl = 1;
    #1;
    sda_master = 0;
    #30;  // Increased wait for debounce and detection
    if (dut.sta !== 1) $fatal(1, "FAIL: Start condition not detected");
    scl = 0;
    #1;
    
    // Test stop condition
    sda_master = 0;
    #1;
    scl = 1;
    #1;
    sda_master = 1;
    #30;  // Increased wait for debounce and detection
    if (dut.sto !== 1) $fatal(1, "FAIL: Stop condition not detected");
    scl = 0;
    #1;
    
    $display("Start/stop detection test passed");
endtask

// Test 5: Multiple writes to same address
task test_multiple_writes();
    $display("Starting multiple writes test...");
    
    // Write twice to same address
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b0});
    i2c_write_byte(8'h01);
    i2c_write_byte(8'h11);
    i2c_stop();
    
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b0});
    i2c_write_byte(8'h01);
    i2c_write_byte(8'h22);
    i2c_stop();
    
    if (dut.mem[1] !== 8'h22) $fatal(1, "FAIL: Multiple write mismatch");
    mem_expected[1] = 8'h22;
    
    $display("Multiple writes test passed");
endtask

// Test 6: Sequential read after write
task test_read_after_write();
    $display("Starting read after write test...");
    
    // Write then read same address
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b0});
    i2c_write_byte(8'h03);
    i2c_write_byte(8'h5A);
    i2c_stop();
    
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b1});
    i2c_write_byte(8'h03);
    i2c_read_byte(read_data);
    i2c_stop();
    
    if (read_data !== 8'h5A) $fatal(1, "FAIL: Read after write mismatch, expected 5A got %02h", read_data);
    mem_expected[3] = 8'h5A;
    
    $display("Read after write test passed");
endtask

// Test 7: Boundary address
task test_boundary_address();
    $display("Starting boundary address test...");
    
    // Write to address 0xFF (should wrap to 0x03)
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b0});
    i2c_write_byte(8'hFF);
    i2c_write_byte(8'h77);
    i2c_stop();
    
    // Read back from 0xFF
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b1});
    i2c_write_byte(8'hFF);
    i2c_read_byte(read_data);
    i2c_stop();
    
    // Since memory is 4 bytes, address 0xFF should map to 0x03
    if (read_data !== 8'h77) $fatal(1, "FAIL: Boundary address mismatch, expected 77 got %02h", read_data);
    mem_expected[3] = 8'h77;
    
    $display("Boundary address test passed");
endtask

// Test 8: NACK on read
task test_nack_read();
    $display("Starting NACK read test...");
    
    // Read with NACK (master doesn't ACK)
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b1});
    i2c_write_byte(8'h00);
    i2c_read_byte_nack(read_data);
    i2c_stop();
    
    if (read_data !== 8'h3C) $fatal(1, "FAIL: NACK read data mismatch, expected 3C got %02h", read_data);
    
    $display("NACK read test passed");
endtask

// Test 9: Consecutive operations
task test_consecutive_ops();
    $display("Starting consecutive operations test...");
    
    // Write multiple bytes in one transaction
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b0});
    i2c_write_byte(8'h00);
    i2c_write_byte(8'h10);
    i2c_write_byte(8'h20);
    i2c_write_byte(8'h30);
    i2c_stop();
    
    if (dut.mem[0] !== 8'h10) $fatal(1, "FAIL: Consecutive write 0 mismatch");
    if (dut.mem[1] !== 8'h20) $fatal(1, "FAIL: Consecutive write 1 mismatch");
    if (dut.mem[2] !== 8'h30) $fatal(1, "FAIL: Consecutive write 2 mismatch");
    mem_expected[0] = 8'h10;
    mem_expected[1] = 8'h20;
    mem_expected[2] = 8'h30;
    
    // Read multiple bytes
    i2c_start();
    i2c_write_byte({7'b001_0000, 1'b1});
    i2c_write_byte(8'h00);
    i2c_read_byte(read_data);
    if (read_data !== 8'h10) $fatal(1, "FAIL: Consecutive read 0 mismatch");
    i2c_read_byte(read_data);
    if (read_data !== 8'h20) $fatal(1, "FAIL: Consecutive read 1 mismatch");
    i2c_read_byte(read_data);
    if (read_data !== 8'h30) $fatal(1, "FAIL: Consecutive read 2 mismatch");
    i2c_stop();
    
    $display("Consecutive operations test passed");
endtask

// Test 10: Reset behavior via start/stop
task test_reset();
    $display("Starting reset test...");
    
    // Start condition should reset state
    i2c_start();
    #30;  // Increased wait for state update
    if (dut.state !== 3'b000) $fatal(1, "FAIL: State not reset after start");
    i2c_stop();
    
    // Verify state returns to idle after stop
    #30;  // Increased wait for state update
    if (dut.state !== 3'b000) $fatal(1, "FAIL: State not idle after stop");
    
    $display("Reset test passed");
endtask

initial begin
    // Initialize expected memory
    for (int i = 0; i < 4; i++) mem_expected[i] = 8'h00;
    
    // Run tests
    test_reset();
    test_start_stop();
    test_write();
    test_read();
    test_address_mismatch();
    test_multiple_writes();
    test_read_after_write();
    test_boundary_address();
    test_nack_read();
    test_consecutive_ops();
    
    // Final memory verification
    for (int i = 0; i < 4; i++) begin
        if (dut.mem[i] !== mem_expected[i]) begin
            $fatal(1, "FAIL: Final memory check at address %0d, expected %02h got %02h", i, mem_expected[i], dut.mem[i]);
        end
    end
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
