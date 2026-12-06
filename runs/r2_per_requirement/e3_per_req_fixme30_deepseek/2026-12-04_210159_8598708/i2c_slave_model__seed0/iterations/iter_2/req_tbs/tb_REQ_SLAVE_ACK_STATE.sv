`timescale 1ns/1ps

module tb_REQ_SLAVE_ACK_STATE;
  // DUT interface
  logic scl = 1'b1;
  wire sda;
  logic sda_drive = 1'bz;
  
  // DUT instantiation
  i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
    .scl(scl),
    .sda(sda)
  );
  
  // SDA line control
  assign sda = sda_drive;
  
  // Testbench local variables
  logic [7:0] read_data;
  logic [7:0] write_data;
  logic [7:0] mem_addr;
  logic [7:0] expected_mem [0:3];
  logic [7:0] mem_do_expected;
  logic [7:0] sr_expected;
  logic [2:0] bit_cnt_expected;
  logic [2:0] state_expected;
  logic sda_expected;
  logic sda_sample;
  int error_count = 0;
  
  // I2C timing parameters
  localparam T_HALF = 5;
  localparam T_SETUP = 2;
  localparam T_DELAY = 3; // DUT internal delay
  
  // Task: Generate start condition
  task start_condition();
    begin
      sda_drive = 1'b1;
      #T_SETUP;
      scl = 1'b1;
      #T_HALF;
      sda_drive = 1'b0;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
    end
  endtask
  
  // Task: Generate stop condition
  task stop_condition();
    begin
      sda_drive = 1'b0;
      #T_SETUP;
      scl = 1'b1;
      #T_HALF;
      sda_drive = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
    end
  endtask
  
  // Task: Send a byte from master
  task send_byte(input [7:0] data);
    integer i;
    begin
      for (i = 7; i >= 0; i--) begin
        sda_drive = data[i];
        #T_SETUP;
        scl = 1'b1;
        #T_HALF;
        scl = 1'b0;
        #T_HALF;
      end
    end
  endtask
  
  // Task: Read a byte from slave (master releases SDA)
  task read_byte(output [7:0] data);
    integer i;
    begin
      sda_drive = 1'bz;
      for (i = 7; i >= 0; i--) begin
        #T_SETUP;
        scl = 1'b1;
        #T_DELAY; // Sample after DUT settles
        data[i] = sda;
        #(T_HALF-T_DELAY);
        scl = 1'b0;
        #T_HALF;
      end
    end
  endtask
  
  // Task: Send ACK from master
  task send_ack();
    begin
      sda_drive = 1'b0;
      #T_SETUP;
      scl = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
    end
  endtask
  
  // Task: Send NACK from master
  task send_nack();
    begin
      sda_drive = 1'bz;
      #T_SETUP;
      scl = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
    end
  endtask
  
  // Task: Check SDA level with proper settling
  task check_sda(input logic expected, input string msg);
    begin
      #T_DELAY; // Wait for DUT to settle
      if (sda !== expected) begin
        $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] %s - SDA expected %b, got %b", msg, expected, sda);
      end
    end
  endtask
  
  // Task: Complete ACK cycle and wait for state transition
  task complete_ack_cycle();
    begin
      scl = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #(T_HALF + T_DELAY); // Extra delay for state transition
    end
  endtask
  
  // Task: Check state after ACK
  task check_state_after_ack(input logic is_read, input logic [7:0] mem_addr_val);
    logic [7:0] temp_data;
    begin
      if (is_read) begin
        // In data state, slave should drive MSB of mem_do on SDA
        // First check ACK was sent (SDA low during ACK cycle)
        check_sda(1'b0, "Slave ACK after address");
        
        // Complete ACK cycle
        complete_ack_cycle();
        
        // Now check data state - slave drives MSB of mem_do
        #T_SETUP;
        scl = 1'b1;
        #T_DELAY;
        sda_sample = sda;
        scl = 1'b0;
        #T_HALF;
        
        // Expected MSB of mem_do
        mem_do_expected = expected_mem[mem_addr_val[1:0]];
        if (sda_sample !== mem_do_expected[7]) begin
          $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read after ACK - MSB mismatch: expected %b, got %b", 
                 mem_do_expected[7], sda_sample);
        end
      end else begin
        // In get_mem_adr state, slave should be ready to receive memory address
        // Check ACK was sent
        check_sda(1'b0, "Slave ACK after address");
        
        // Complete ACK cycle
        complete_ack_cycle();
        
        // Slave should release SDA for master to send memory address
        // Wait for next rising edge to check SDA is released
        #T_SETUP;
        scl = 1'b1;
        #T_DELAY;
        sda_sample = sda;
        scl = 1'b0;
        #T_HALF;
        
        // SDA should be high (released) or driven by master
        // The DUT should have released SDA by now
        if (sda_sample !== 1'b1) begin
          $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write after ACK - SDA not released for memory address");
        end
      end
    end
  endtask
  
  // Task: Perform write operation and verify state transitions
  task test_write_after_ack();
    logic [7:0] temp;
    begin
      $display("Testing write_after_ack scenario...");
      
      // Initialize expected memory
      expected_mem[0] = 8'h00;
      expected_mem[1] = 8'h00;
      expected_mem[2] = 8'h00;
      expected_mem[3] = 8'h00;
      
      // Start condition
      start_condition();
      
      // Send address with write bit (0)
      send_byte({7'b001_0000, 1'b0});
      
      // Verify transition to get_mem_adr state
      check_state_after_ack(0, 8'h00);
      
      // Send memory address
      mem_addr = 8'h02;
      send_byte(mem_addr);
      
      // Check ACK for memory address
      check_sda(1'b0, "Slave ACK for memory address");
      
      // Complete ACK cycle
      complete_ack_cycle();
      
      // Send data to write
      write_data = 8'hA5;
      send_byte(write_data);
      
      // Check ACK for data
      check_sda(1'b0, "Slave ACK for data");
      
      // Complete ACK cycle
      complete_ack_cycle();
      
      // Update expected memory
      expected_mem[mem_addr[1:0]] = write_data;
      
      // Stop condition
      stop_condition();
      
      $display("Write after ACK test completed");
    end
  endtask
  
  // Task: Perform read operation and verify state transitions
  task test_read_after_ack();
    logic [7:0] temp;
    begin
      $display("Testing read_after_ack scenario...");
      
      // Setup memory with known data
      expected_mem[0] = 8'h12;
      expected_mem[1] = 8'h34;
      expected_mem[2] = 8'h56;
      expected_mem[3] = 8'h78;
      
      // Write to memory first
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // Write address
      send_ack();
      send_byte(8'h00); // Memory address
      send_ack();
      send_byte(expected_mem[0]); // Data
      send_ack();
      stop_condition();
      
      // Now do read operation
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // Read address
      
      // Verify transition to data state
      check_state_after_ack(1, 8'h00);
      
      // Read data byte
      read_byte(read_data);
      
      // Check data matches expected
      if (read_data !== expected_mem[0]) begin
        $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch: expected %h, got %h", 
               expected_mem[0], read_data);
      end
      
      // Send NACK to end read
      send_nack();
      
      // Stop condition
      stop_condition();
      
      $display("Read after ACK test completed");
    end
  endtask
  
  // Task: Test bit counter reload after ACK
  task test_bit_counter_reload();
    logic [7:0] temp;
    begin
      $display("Testing bit counter reload after ACK...");
      
      // Write operation to verify bit counter reload
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // Write address
      send_ack();
      
      // After ACK, slave should be in get_mem_adr state with bit counter reset
      // Send memory address and verify it's received correctly
      send_byte(8'h01);
      send_ack();
      
      // Send data and verify it's received correctly
      send_byte(8'h5A);
      send_ack();
      
      // Verify memory was written correctly
      // Read back to verify
      stop_condition();
      
      // Read operation to verify
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // Read address
      send_ack();
      
      // Read data from address 0x01
      read_byte(temp);
      if (temp !== 8'h5A) begin
        $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter reload failed - data mismatch: expected 5A, got %h", temp);
      end
      
      send_nack();
      stop_condition();
      
      $display("Bit counter reload test completed");
    end
  endtask
  
  // Initial block to run tests
  initial begin
    // Initialize
    sda_drive = 1'bz;
    scl = 1'b1;
    #100;
    
    // Test 1: Write after ACK
    test_write_after_ack();
    #50;
    
    // Test 2: Read after ACK
    test_read_after_ack();
    #50;
    
    // Test 3: Bit counter reload
    test_bit_counter_reload();
    #50;
    
    // All tests passed
    $display("PASS: [REQ_SLAVE_ACK_STATE]");
    $finish;
  end
  
  // Timeout watchdog
  initial begin
    #100000;
    $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Testbench timeout");
  end

endmodule
