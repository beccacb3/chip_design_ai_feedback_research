module tb_REQ_DATA_SHIFT_IN;

  // DUT signals
  reg Rst, Clk, LSB, DAV, MISO;
  reg [1:0] Mode;
  reg [2:0] Rate;
  reg [8:0] TD;
  wire FRE, FWE, SS, SCK, MOSI;
  wire [7:0] RD;

  // Testbench control
  integer test_count = 0;
  reg [7:0] expected_rd;
  reg [8:0] test_td;
  reg test_lsb;
  reg [1:0] test_mode;
  reg [2:0] test_rate;
  reg [7:0] miso_pattern;
  integer bit_idx;
  reg [7:0] actual_rd;
  integer timeout_count;

  // DUT instantiation
  SPIxIF dut (
    .Rst(Rst),
    .Clk(Clk),
    .LSB(LSB),
    .Mode(Mode),
    .Rate(Rate),
    .DAV(DAV),
    .FRE(FRE),
    .TD(TD),
    .FWE(FWE),
    .RD(RD),
    .SS(SS),
    .SCK(SCK),
    .MOSI(MOSI),
    .MISO(MISO)
  );

  // Clock generation
  initial Clk = 0;
  always #5 Clk = ~Clk;

  // Task to reset DUT
  task reset_dut;
    begin
      Rst = 1;
      DAV = 0;
      LSB = 0;
      Mode = 2'b00;
      Rate = 3'b000;
      TD = 9'b0;
      MISO = 0;
      @(posedge Clk);
      #1;
      Rst = 0;
      @(posedge Clk);
      #1;
    end
  endtask

  // Task to run one SPI transaction and capture RD
  task run_transaction;
    input [8:0] td_value;
    input [7:0] miso_value;
    input lsb_first;
    input [1:0] spi_mode;
    input [2:0] spi_rate;
    output [7:0] rd_out;
    begin
      // Configure
      LSB = lsb_first;
      Mode = spi_mode;
      Rate = spi_rate;
      TD = td_value;
      miso_pattern = miso_value;
      
      // Assert DAV to start transaction
      @(posedge Clk);
      #1;
      DAV = 1;
      @(posedge Clk);
      #1;
      DAV = 0;
      
      // Wait for SS to go low (transaction start)
      timeout_count = 0;
      while (SS !== 0) begin
        @(posedge Clk);
        timeout_count++;
        if (timeout_count > 100) begin
          $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for SS low");
        end
      end
      
      // Drive MISO bits synchronized with SCK edges
      // For each bit position, drive MISO and wait for SCK edge
      for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
        // Determine which bit to drive based on LSB/MSB first
        if (lsb_first) begin
          MISO = miso_pattern[bit_idx];
        end else begin
          MISO = miso_pattern[7 - bit_idx];
        end
        
        // Wait for SCK edge (either posedge or negedge depending on mode)
        // For mode 0 and 2, data is sampled on posedge SCK
        // For mode 1 and 3, data is sampled on negedge SCK
        if (spi_mode[0] == 0) begin
          // Sample on posedge SCK
          @(posedge SCK);
        end else begin
          // Sample on negedge SCK
          @(negedge SCK);
        end
        #1; // Small delay to ensure setup time
      end
      
      // Wait for FWE to indicate completion
      timeout_count = 0;
      while (FWE !== 1) begin
        @(posedge Clk);
        timeout_count++;
        if (timeout_count > 200) begin
          $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE");
        end
      end
      #1;
      rd_out = RD;
      
      // Wait for FWE to deassert
      timeout_count = 0;
      while (FWE === 1) begin
        @(posedge Clk);
        timeout_count++;
        if (timeout_count > 100) begin
          $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] Timeout waiting for FWE deassert");
        end
      end
      #1;
    end
  endtask

  // Task to check RD value
  task check_rd;
    input [7:0] expected;
    input [7:0] actual;
    input [255:0] test_name;
    begin
      if (expected !== actual) begin
        $fatal(1, "FAIL: [REQ_DATA_SHIFT_IN] %0s: Expected RD=0x%02h, got 0x%02h", test_name, expected, actual);
      end
    end
  endtask

  // Main test sequence
  initial begin
    // Test 1: LSB-first capture with alternating pattern
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hA5, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hA5, actual_rd, "lsb_first_capture");
    test_count++;
    
    // Test 2: MSB-first capture with alternating pattern
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h5A, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h5A, actual_rd, "msb_first_capture");
    test_count++;
    
    // Test 3: LSB-first capture all high bits
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hFF, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hFF, actual_rd, "miso_captured_high");
    test_count++;
    
    // Test 4: MSB-first capture all low bits
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h00, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h00, actual_rd, "miso_captured_low");
    test_count++;
    
    // Test 5: LSB-first with specific bit pattern 0x01
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h01, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h01, actual_rd, "lsb_first_capture_01");
    test_count++;
    
    // Test 6: MSB-first with specific bit pattern 0x80
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h80, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h80, actual_rd, "msb_first_capture_80");
    test_count++;
    
    // Test 7: LSB-first with all zeros
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h00, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h00, actual_rd, "lsb_first_capture_zero");
    test_count++;
    
    // Test 8: MSB-first with all ones
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hFF, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hFF, actual_rd, "msb_first_capture_ones");
    test_count++;
    
    // Test 9: LSB-first with different SPI mode (mode 1)
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b01;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h3C, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h3C, actual_rd, "lsb_first_capture_mode1");
    test_count++;
    
    // Test 10: MSB-first with different SPI mode (mode 2)
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b10;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hC3, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hC3, actual_rd, "msb_first_capture_mode2");
    test_count++;
    
    // Test 11: LSB-first with different rate
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b111;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h55, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h55, actual_rd, "lsb_first_capture_rate7");
    test_count++;
    
    // Test 12: MSB-first with different rate
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b010;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hAA, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hAA, actual_rd, "msb_first_capture_rate2");
    test_count++;
    
    // Test 13: LSB-first with random pattern
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h6B, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h6B, actual_rd, "lsb_first_capture_random");
    test_count++;
    
    // Test 14: MSB-first with random pattern
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b00;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hD7, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hD7, actual_rd, "msb_first_capture_random");
    test_count++;
    
    // Test 15: LSB-first with mode 3
    reset_dut();
    test_lsb = 1;
    test_mode = 2'b11;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'h1E, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'h1E, actual_rd, "lsb_first_capture_mode3");
    test_count++;
    
    // Test 16: MSB-first with mode 3
    reset_dut();
    test_lsb = 0;
    test_mode = 2'b11;
    test_rate = 3'b001;
    test_td = 9'h0AA;
    run_transaction(test_td, 8'hE1, test_lsb, test_mode, test_rate, actual_rd);
    check_rd(8'hE1, actual_rd, "msb_first_capture_mode3");
    test_count++;
    
    $display("PASS: [REQ_DATA_SHIFT_IN]");
    $finish;
  end

endmodule
