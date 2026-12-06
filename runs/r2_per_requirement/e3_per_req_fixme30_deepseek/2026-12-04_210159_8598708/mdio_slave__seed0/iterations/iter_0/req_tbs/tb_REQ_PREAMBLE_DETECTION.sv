`timescale 1ns/1ps

module tb_REQ_PREAMBLE_DETECTION;
  // DUT signals
  logic reset;
  logic mdc;
  wire mdio;
  logic [4:0] dev_addr;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  logic [15:0] reg_din;
  
  // Testbench control
  logic mdio_drive;
  logic mdio_value;
  assign mdio = mdio_drive ? mdio_value : 1'bz;
  
  // DUT instantiation
  mdio_slave dut (
    .reset(reset),
    .mdc(mdc),
    .mdio(mdio),
    .dev_addr(dev_addr),
    .reg_addr(reg_addr),
    .reg_read(reg_read),
    .reg_write(reg_write),
    .reg_dout(reg_dout),
    .reg_din(reg_din)
  );
  
  // Clock generation
  initial begin
    mdc = 0;
    forever #5 mdc = ~mdc;
  end
  
  // Task to initialize
  task init();
    reset = 1;
    mdio_drive = 1;
    mdio_value = 1;
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    @(negedge mdc);
    reset = 0;
    @(negedge mdc);
  endtask
  
  // Task to send one bit
  task send_bit(input bit val);
    @(negedge mdc);
    mdio_value = val;
    @(posedge mdc);
  endtask
  
  // Task to send preamble (32 ones)
  task send_preamble();
    repeat(32) send_bit(1);
  endtask
  
  // Task to send start of frame (01)
  task send_start();
    send_bit(0);
    send_bit(1);
  endtask
  
  // Task to send opcode
  task send_opcode(input [1:0] op);
    send_bit(op[1]);
    send_bit(op[0]);
  endtask
  
  // Task to send address
  task send_address(input [4:0] phy, input [4:0] reg);
    for (int i = 4; i >= 0; i--) send_bit(phy[i]);
    for (int i = 4; i >= 0; i--) send_bit(reg[i]);
  endtask
  
  // Task to send turnaround (2 bits)
  task send_turnaround(input bit first, second);
    send_bit(first);
    send_bit(second);
  endtask
  
  // Task to send data
  task send_data(input [15:0] data);
    for (int i = 15; i >= 0; i--) send_bit(data[i]);
  endtask
  
  // Task to check no response (mdio stays high)
  task check_no_response();
    for (int i = 0; i < 4; i++) begin
      @(negedge mdc);
      if (mdio !== 1'b1) begin
        $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] MDIO should be high (no response) at bit %0d", i);
      end
    end
  endtask
  
  // Test 1: Preamble start - valid preamble and start
  initial begin
    init();
    $display("Test: preamble_start - valid preamble and start");
    send_preamble();
    send_start();
    send_opcode(2'b10); // Read opcode
    send_address(dev_addr, 5'b00000);
    send_turnaround(1'b1, 1'b1); // Read turnaround
    // Check that module is in data phase (reg_read should be high)
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] reg_read not asserted after valid preamble/start");
    end
    // Complete the frame
    send_data(16'h0000);
    send_bit(1); // Extra bit to finish
  end
  
  // Test 2: Preamble ones - all 32 ones
  initial begin
    #10;
    init();
    $display("Test: preamble_ones - all 32 ones");
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_address(dev_addr, 5'b00001);
    send_turnaround(1'b1, 1'b1);
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module did not respond to valid preamble");
    end
    send_data(16'h0000);
    send_bit(1);
  end
  
  // Test 3: Start bit zero - first bit of start is 0
  initial begin
    #20;
    init();
    $display("Test: start_bit_zero - first start bit is 0");
    send_preamble();
    send_bit(0); // First start bit
    send_bit(1); // Second start bit
    send_opcode(2'b10);
    send_address(dev_addr, 5'b00010);
    send_turnaround(1'b1, 1'b1);
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module did not accept start bit 0");
    end
    send_data(16'h0000);
    send_bit(1);
  end
  
  // Test 4: Start bit one - second start bit is 1
  initial begin
    #30;
    init();
    $display("Test: start_bit_one - second start bit is 1");
    send_preamble();
    send_bit(0);
    send_bit(1);
    send_opcode(2'b10);
    send_address(dev_addr, 5'b00011);
    send_turnaround(1'b1, 1'b1);
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module did not accept start bit 1");
    end
    send_data(16'h0000);
    send_bit(1);
  end
  
  // Test 5: Opcode first bit - read opcode first bit
  initial begin
    #40;
    init();
    $display("Test: opcode_first_bit - read opcode first bit");
    send_preamble();
    send_start();
    send_bit(1); // First opcode bit (read)
    send_bit(0); // Second opcode bit
    send_address(dev_addr, 5'b00100);
    send_turnaround(1'b1, 1'b1);
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Read opcode not recognized");
    end
    send_data(16'h0000);
    send_bit(1);
  end
  
  // Test 6: Opcode second bit - read opcode second bit
  initial begin
    #50;
    init();
    $display("Test: opcode_second_bit - read opcode second bit");
    send_preamble();
    send_start();
    send_bit(1);
    send_bit(0);
    send_address(dev_addr, 5'b00101);
    send_turnaround(1'b1, 1'b1);
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Read opcode second bit not recognized");
    end
    send_data(16'h0000);
    send_bit(1);
  end
  
  // Test 7: Preamble complete - full 32 ones
  initial begin
    #60;
    init();
    $display("Test: preamble_complete - full 32 ones");
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_address(dev_addr, 5'b00110);
    send_turnaround(1'b1, 1'b1);
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module did not complete preamble");
    end
    send_data(16'h0000);
    send_bit(1);
  end
  
  // Test 8: Interrupted preamble - 31 ones then 0
  initial begin
    #70;
    init();
    $display("Test: interrupted_preamble - 31 ones then 0");
    repeat(31) send_bit(1);
    send_bit(0); // Interrupt preamble
    send_bit(1); // Try to start
    send_opcode(2'b10);
    send_address(dev_addr, 5'b00111);
    send_turnaround(1'b1, 1'b1);
    // Module should not respond
    check_no_response();
    // Reset and try valid frame
    init();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_address(dev_addr, 5'b00111);
    send_turnaround(1'b1, 1'b1);
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module did not recover after interrupted preamble");
    end
    send_data(16'h0000);
    send_bit(1);
  end
  
  // Test 9: Invalid second start bit - 00 instead of 01
  initial begin
    #80;
    init();
    $display("Test: invalid_second_start_bit - 00 instead of 01");
    send_preamble();
    send_bit(0);
    send_bit(0); // Invalid second start bit
    send_opcode(2'b10);
    send_address(dev_addr, 5'b01000);
    send_turnaround(1'b1, 1'b1);
    // Module should not respond
    check_no_response();
    // Reset and try valid frame
    init();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_address(dev_addr, 5'b01000);
    send_turnaround(1'b1, 1'b1);
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module did not recover after invalid start");
    end
    send_data(16'h0000);
    send_bit(1);
  end
  
  // Test 10: Write opcode first bit
  initial begin
    #90;
    init();
    $display("Test: write_opcode_first_bit");
    send_preamble();
    send_start();
    send_bit(0); // First opcode bit (write)
    send_bit(1); // Second opcode bit
    send_address(dev_addr, 5'b01001);
    send_turnaround(1'b0, 1'b0); // Write turnaround
    send_data(16'h1234);
    @(negedge mdc);
    if (reg_write !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write opcode not recognized");
    end
    send_bit(1);
  end
  
  // Test 11: Write opcode second bit
  initial begin
    #100;
    init();
    $display("Test: write_opcode_second_bit");
    send_preamble();
    send_start();
    send_bit(0);
    send_bit(1);
    send_address(dev_addr, 5'b01010);
    send_turnaround(1'b0, 1'b0);
    send_data(16'h5678);
    @(negedge mdc);
    if (reg_write !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Write opcode second bit not recognized");
    end
    send_bit(1);
  end
  
  // Test 12: Invalid read opcode (00)
  initial begin
    #110;
    init();
    $display("Test: invalid_read_opcode - 00");
    send_preamble();
    send_start();
    send_opcode(2'b00);
    send_address(dev_addr, 5'b01011);
    send_turnaround(1'b1, 1'b1);
    // Module should not respond
    check_no_response();
    // Reset and try valid frame
    init();
    send_preamble();
    send_start();
    send_opcode(2'b10);
    send_address(dev_addr, 5'b01011);
    send_turnaround(1'b1, 1'b1);
    @(negedge mdc);
    if (reg_read !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module did not recover after invalid read opcode");
    end
    send_data(16'h0000);
    send_bit(1);
  end
  
  // Test 13: Invalid write opcode (11)
  initial begin
    #120;
    init();
    $display("Test: invalid_write_opcode - 11");
    send_preamble();
    send_start();
    send_opcode(2'b11);
    send_address(dev_addr, 5'b01100);
    send_turnaround(1'b0, 1'b0);
    // Module should not respond
    check_no_response();
    // Reset and try valid frame
    init();
    send_preamble();
    send_start();
    send_opcode(2'b01);
    send_address(dev_addr, 5'b01100);
    send_turnaround(1'b0, 1'b0);
    send_data(16'h0000);
    @(negedge mdc);
    if (reg_write !== 1'b1) begin
      $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] Module did not recover after invalid write opcode");
    end
    send_bit(1);
  end
  
  // Final check
  initial begin
    #200;
    $display("PASS: [REQ_PREAMBLE_DETECTION]");
    $finish;
  end
  
endmodule
