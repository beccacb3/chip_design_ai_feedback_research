// Testbench for REQ_MEMORY_ADDRESS_RECEPTION
// Verifies memory address reception behavior in write operations
module tb_REQ_MEMORY_ADDRESS_RECEPTION;

  // DUT parameters
  localparam I2C_ADR = 7'b001_0000;
  
  // Testbench signals
  reg scl;
  wire sda;
  
  // Pull-up control for sda
  reg sda_drive_en;
  reg sda_drive_val;
  assign sda = sda_drive_en ? sda_drive_val : 1'bz;
  
  // DUT instantiation
  i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
    .scl(scl),
    .sda(sda)
  );
  
  // Clock generation
  localparam CLK_PERIOD = 100;
  localparam CLK_HALF = CLK_PERIOD / 2;
  
  // Test control
  integer test_num;
  integer i;
  reg [7:0] expected_mem [0:15];
  reg [7:0] mem_addr_sent;
  reg [7:0] data_sent;
  reg ack_received;
  
  // Initialize
  initial begin
    scl = 1;
    sda_drive_en = 1;
    sda_drive_val = 1;
    test_num = 0;
    
    for (i = 0; i < 16; i = i + 1) begin
      expected_mem[i] = 8'h00;
    end
    
    #(CLK_PERIOD * 2);
    
    test_implemented_memory_address();
    test_out_of_range_address();
    test_rejected_address();
    
    $display("ALL TESTS PASSED");
    $finish;
  end
  
  // Task: Generate start condition
  task automatic gen_start;
    begin
      scl = 1;
      sda_drive_val = 1;
      #(CLK_HALF);
      sda_drive_val = 0;
      #(CLK_HALF);
      scl = 0;
      #(CLK_HALF);
    end
  endtask
  
  // Task: Generate stop condition
  task automatic gen_stop;
    begin
      scl = 0;
      sda_drive_val = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      sda_drive_val = 1;
      #(CLK_HALF);
    end
  endtask
  
  // Task: Send a byte on SDA (MSB first) and sample ACK
  task automatic send_byte(input [7:0] data, output reg ack_val);
    integer bit_idx;
    begin
      ack_val = 0;
      for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
        sda_drive_val = data[bit_idx];
        #(CLK_HALF);
        scl = 1;
        #(CLK_HALF);
        scl = 0;
        #(CLK_HALF);
      end
      
      sda_drive_en = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF / 2);
      ack_val = (sda === 1'b0) ? 1'b0 : 1'b1;
      #(CLK_HALF / 2);
      scl = 0;
      #(CLK_HALF);
      sda_drive_en = 1;
      sda_drive_val = 0;
    end
  endtask
  
  // Task: Send I2C address + R/W bit
  task automatic send_address(input [6:0] addr, input rw, output reg ack_val);
    reg [7:0] addr_byte;
    begin
      addr_byte = {addr, rw};
      send_byte(addr_byte, ack_val);
    end
  endtask
  
  // Task: Send memory address byte
  task automatic send_mem_address(input [7:0] mem_addr, output reg ack_val);
    begin
      send_byte(mem_addr, ack_val);
    end
  endtask
  
  // Task: Send data byte
  task automatic send_data_byte(input [7:0] data, output reg ack_val);
    begin
      send_byte(data, ack_val);
    end
  endtask
  
  // Test 1: Implemented memory address (0-15)
  task automatic test_implemented_memory_address;
    reg [7:0] mem_addr;
    reg [7:0] write_data;
    reg addr_ack;
    reg mem_ack;
    reg data_ack;
    integer addr_idx;
    
    begin
      test_num = test_num + 1;
      $display("TEST %0d: Implemented memory addresses (0-15)", test_num);
      
      for (addr_idx = 0; addr_idx < 16; addr_idx = addr_idx + 1) begin
        mem_addr = addr_idx[7:0];
        write_data = 8'hA0 + addr_idx[7:0];
        
        gen_start();
        
        send_address(I2C_ADR, 1'b0, addr_ack);
        if (addr_ack !== 1'b0) begin
          $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Device did not ACK its own address in test_implemented_memory_address");
        end
        
        send_mem_address(mem_addr, mem_ack);
        if (mem_ack !== 1'b0) begin
          $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 0x%02h (decimal %0d) was not acknowledged but is within valid range 0-15", mem_addr, mem_addr);
        end
        
        send_data_byte(write_data, data_ack);
        if (data_ack !== 1'b0) begin
          $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Data byte not acknowledged for address 0x%02h", mem_addr);
        end
        
        gen_stop();
        
        expected_mem[addr_idx] = write_data;
        
        $display("  Address 0x%02h acknowledged and data 0x%02h written successfully", mem_addr, write_data);
      end
      
      $display("TEST %0d PASSED: All implemented memory addresses (0-15) acknowledged", test_num);
    end
  endtask
  
  // Test 2: Out-of-range address (16-255) - should NOT be acknowledged
  task automatic test_out_of_range_address;
    reg [7:0] mem_addr;
    reg addr_ack;
    reg mem_ack;
    integer addr_idx;
    
    begin
      test_num = test_num + 1;
      $display("TEST %0d: Out-of-range memory addresses (16-255) should not be acknowledged", test_num);
      
      for (addr_idx = 16; addr_idx < 256; addr_idx = addr_idx + 1) begin
        mem_addr = addr_idx[7:0];
        
        gen_start();
        
        send_address(I2C_ADR, 1'b0, addr_ack);
        if (addr_ack !== 1'b0) begin
          $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Device did not ACK its own address in test_out_of_range_address");
        end
        
        send_mem_address(mem_addr, mem_ack);
        if (mem_ack !== 1'b1) begin
          $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Out-of-range memory address 0x%02h (decimal %0d) was acknowledged but should have been rejected", mem_addr, mem_addr);
        end
        
        gen_stop();
      end
      
      $display("TEST %0d PASSED: All out-of-range memory addresses (16-255) correctly rejected", test_num);
    end
  endtask
  
  // Test 3: Rejected address - verify state machine returns to idle
  task automatic test_rejected_address;
    reg [7:0] mem_addr;
    reg addr_ack;
    reg mem_ack;
    reg addr_ack2;
    reg mem_ack2;
    reg data_ack;
    reg [7:0] write_data;
    
    begin
      test_num = test_num + 1;
      $display("TEST %0d: Rejected address - verify recovery and subsequent transaction", test_num);
      
      mem_addr = 8'hFF;
      
      gen_start();
      send_address(I2C_ADR, 1'b0, addr_ack);
      if (addr_ack !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Device did not ACK its own address in test_rejected_address (first transaction)");
      end
      
      send_mem_address(mem_addr, mem_ack);
      if (mem_ack !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Out-of-range address 0x%02h was acknowledged but should have been rejected", mem_addr);
      end
      
      gen_stop();
      
      #(CLK_PERIOD * 2);
      
      mem_addr = 8'h05;
      write_data = 8'h5A;
      
      gen_start();
      send_address(I2C_ADR, 1'b0, addr_ack2);
      if (addr_ack2 !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Device did not ACK its own address in test_rejected_address (second transaction)");
      end
      
      send_mem_address(mem_addr, mem_ack2);
      if (mem_ack2 !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Valid memory address 0x%02h was not acknowledged after a rejected address - state machine may not have recovered", mem_addr);
      end
      
      send_data_byte(write_data, data_ack);
      if (data_ack !== 1'b0) begin
        $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Data byte not acknowledged in recovery transaction");
      end
      
      gen_stop();
      
      expected_mem[5] = write_data;
      
      $display("TEST %0d PASSED: State machine correctly recovered after rejected address", test_num);
    end
  endtask
  
endmodule
