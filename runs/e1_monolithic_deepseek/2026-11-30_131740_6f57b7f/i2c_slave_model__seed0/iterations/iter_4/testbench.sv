`timescale 1ns/1ps

module tb_i2c_slave_model;

  // DUT interface
  logic scl = 1'b1;
  wire sda;
  logic sda_drive = 1'bz;
  assign sda = sda_drive;

  // DUT instantiation
  i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
    .scl(scl),
    .sda(sda)
  );

  // Testbench constants
  localparam I2C_ADDR = 7'b001_0000;
  localparam WRITE = 1'b0;
  localparam READ  = 1'b1;

  // Testbench variables
  logic [7:0] mem_expected [0:3];
  logic [7:0] read_data;
  logic [7:0] mem_adr;
  logic [7:0] data_byte;
  int errors = 0;

  // I2C timing
  localparam SCL_HALF_PERIOD = 10;
  localparam SCL_PERIOD = 20;

  // Tasks
  task i2c_start();
    sda_drive = 1'b1;
    #(SCL_HALF_PERIOD);
    scl = 1'b1;
    #(SCL_HALF_PERIOD);
    sda_drive = 1'b0;
    #(SCL_HALF_PERIOD);
    scl = 1'b0;
    #(SCL_HALF_PERIOD);
  endtask

  task i2c_stop();
    sda_drive = 1'b0;
    #(SCL_HALF_PERIOD);
    scl = 1'b1;
    #(SCL_HALF_PERIOD);
    sda_drive = 1'b1;
    #(SCL_HALF_PERIOD);
    scl = 1'b0;
    #(SCL_HALF_PERIOD);
  endtask

  task i2c_write_byte(input [7:0] data);
    for (int i = 7; i >= 0; i--) begin
      sda_drive = data[i];
      #(SCL_HALF_PERIOD);
      scl = 1'b1;
      #(SCL_HALF_PERIOD);
      scl = 1'b0;
      #(SCL_HALF_PERIOD);
    end
    // Release SDA for ACK (do not generate clock here)
    sda_drive = 1'bz;
  endtask

  task i2c_read_byte(output [7:0] data);
    logic [7:0] temp;
    temp = 8'h00;
    sda_drive = 1'bz;
    for (int i = 7; i >= 0; i--) begin
      #(SCL_HALF_PERIOD);
      scl = 1'b1;
      #(SCL_HALF_PERIOD);
      temp[i] = sda;
      scl = 1'b0;
      #(SCL_HALF_PERIOD);
    end
    data = temp;
    // Release SDA for ACK/NACK (do not generate clock here)
    sda_drive = 1'bz;
  endtask

  task check_ack();
    // Generate 9th clock pulse and sample ACK
    #(SCL_HALF_PERIOD);
    scl = 1'b1;
    #(SCL_HALF_PERIOD);
    #1; // Allow DUT to settle
    if (sda !== 1'b0) begin
      $fatal(1, "FAIL: Expected ACK but got NACK");
    end
    scl = 1'b0;
    #(SCL_HALF_PERIOD);
  endtask

  task check_nack();
    // Generate 9th clock pulse and sample NACK
    #(SCL_HALF_PERIOD);
    scl = 1'b1;
    #(SCL_HALF_PERIOD);
    #1; // Allow DUT to settle
    if (sda !== 1'b1) begin
      $fatal(1, "FAIL: Expected NACK but got ACK");
    end
    scl = 1'b0;
    #(SCL_HALF_PERIOD);
  endtask

  task send_nack();
    // Master sends NACK by keeping SDA high during 9th clock
    sda_drive = 1'b1;
    #(SCL_HALF_PERIOD);
    scl = 1'b1;
    #(SCL_HALF_PERIOD);
    scl = 1'b0;
    #(SCL_HALF_PERIOD);
    sda_drive = 1'bz;
  endtask

  task write_memory(input [7:0] addr, input [7:0] data);
    i2c_start();
    i2c_write_byte({I2C_ADDR, WRITE});
    check_ack();
    i2c_write_byte(addr);
    check_ack();
    i2c_write_byte(data);
    check_ack();
    i2c_stop();
    mem_expected[addr[1:0]] = data;
  endtask

  task read_memory(input [7:0] addr, output [7:0] data);
    i2c_start();
    i2c_write_byte({I2C_ADDR, WRITE});
    check_ack();
    i2c_write_byte(addr);
    check_ack();
    i2c_start(); // Repeated start
    i2c_write_byte({I2C_ADDR, READ});
    check_ack();
    i2c_read_byte(data);
    check_ack(); // Slave ACKs data transmission
    send_nack(); // Master sends NACK to terminate read
    i2c_stop();
  endtask

  // Test cases
  initial begin
    // Initialize expected memory
    for (int i = 0; i < 4; i++) begin
      mem_expected[i] = 8'h00;
    end

    // Test 1: Write to all memory locations
    $display("Test 1: Write to all memory locations");
    for (int i = 0; i < 4; i++) begin
      write_memory(i[7:0], 8'hA0 + i);
    end

    // Test 2: Read back all memory locations
    $display("Test 2: Read back all memory locations");
    for (int i = 0; i < 4; i++) begin
      read_memory(i[7:0], read_data);
      if (read_data !== mem_expected[i]) begin
        $fatal(1, "FAIL: Read data mismatch at addr %0d: expected %h, got %h", i, mem_expected[i], read_data);
      end
    end

    // Test 3: Write and read back with different data
    $display("Test 3: Write and read back with different data");
    write_memory(8'h00, 8'h5A);
    write_memory(8'h01, 8'hA5);
    write_memory(8'h02, 8'hFF);
    write_memory(8'h03, 8'h00);
    for (int i = 0; i < 4; i++) begin
      read_memory(i[7:0], read_data);
      if (read_data !== mem_expected[i]) begin
        $fatal(1, "FAIL: Read data mismatch at addr %0d: expected %h, got %h", i, mem_expected[i], read_data);
      end
    end

    // Test 4: Write to non-existent address (should still work, memory wraps)
    $display("Test 4: Write to address 4 (wraps to 0)");
    write_memory(8'h04, 8'h12);
    if (mem_expected[0] !== 8'h12) begin
      $fatal(1, "FAIL: Memory wrap not working correctly");
    end

    // Test 5: Read from non-existent address (should wrap)
    $display("Test 5: Read from address 4 (wraps to 0)");
    read_memory(8'h04, read_data);
    if (read_data !== 8'h12) begin
      $fatal(1, "FAIL: Read wrap not working correctly");
    end

    // Test 6: Test with different address (should not ACK)
    $display("Test 6: Test with different address");
    i2c_start();
    i2c_write_byte({7'b010_0000, WRITE});
    check_nack();
    i2c_stop();

    // Test 7: Test repeated start with read
    $display("Test 7: Test repeated start with read");
    write_memory(8'h02, 8'h3C);
    read_memory(8'h02, read_data);
    if (read_data !== 8'h3C) begin
      $fatal(1, "FAIL: Repeated start read mismatch");
    end

    // Test 8: Test write with valid address
    $display("Test 8: Test write with valid address");
    write_memory(8'h01, 8'h77);
    read_memory(8'h01, read_data);
    if (read_data !== 8'h77) begin
      $fatal(1, "FAIL: Write/read mismatch");
    end

    // Test 9: Test stop condition without start
    $display("Test 9: Test stop condition without start");
    sda_drive = 1'b0;
    #(SCL_HALF_PERIOD);
    scl = 1'b1;
    #(SCL_HALF_PERIOD);
    sda_drive = 1'b1;
    #(SCL_HALF_PERIOD);
    scl = 1'b0;
    #(SCL_HALF_PERIOD);

    // Test 10: Test start condition without stop
    $display("Test 10: Test start condition without stop");
    i2c_start();
    i2c_write_byte({I2C_ADDR, WRITE});
    check_ack();
    i2c_write_byte(8'h00);
    check_ack();
    i2c_write_byte(8'h55);
    check_ack();
    // No stop, just release
    sda_drive = 1'bz;
    #(SCL_PERIOD);

    // Test 11: Verify memory after all tests
    $display("Test 11: Final memory verification");
    for (int i = 0; i < 4; i++) begin
      read_memory(i[7:0], read_data);
      if (read_data !== mem_expected[i]) begin
        $fatal(1, "FAIL: Final memory check failed at addr %0d: expected %h, got %h", i, mem_expected[i], read_data);
      end
    end

    $display("ALL TESTS PASSED");
    $finish;
  end

  // Timeout watchdog
  initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
  end

endmodule
