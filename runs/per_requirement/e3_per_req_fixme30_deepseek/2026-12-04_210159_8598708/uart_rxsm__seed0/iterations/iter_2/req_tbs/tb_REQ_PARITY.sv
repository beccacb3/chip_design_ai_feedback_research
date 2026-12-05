module tb_REQ_PARITY;
  // DUT signals
  logic Rst, Clk, CE_16x, Len, NumStop, ParEn;
  logic [1:0] Par;
  logic RxD;
  logic [8:0] RD;
  logic WE_RHR, RxWait, RxIdle, RxStart, RxShift, RxParity, RxStop, RxError;
  
  // Testbench control
  int error_count = 0;
  logic [7:0] tx_data;
  logic tx_parity;
  
  // DUT instantiation
  UART_RXSM dut (
    .Rst(Rst),
    .Clk(Clk),
    .CE_16x(CE_16x),
    .Len(Len),
    .NumStop(NumStop),
    .ParEn(ParEn),
    .Par(Par),
    .RxD(RxD),
    .RD(RD),
    .WE_RHR(WE_RHR),
    .RxWait(RxWait),
    .RxIdle(RxIdle),
    .RxStart(RxStart),
    .RxParity(RxParity),
    .RxStop(RxStop),
    .RxError(RxError)
  );
  
  // Clock generation
  initial begin
    Clk = 0;
    forever #5 Clk = ~Clk;
  end
  
  // Task to reset DUT
  task reset_dut();
    begin
      Rst = 1;
      CE_16x = 0;
      RxD = 1;
      Len = 1; // 8 bits default
      NumStop = 0; // 1 stop bit
      ParEn = 0;
      Par = 2'b00;
      @(posedge Clk);
      #1;
      Rst = 0;
      @(posedge Clk);
      #1;
      // Ensure CE_16x is active for start bit detection
      CE_16x = 1;
      @(posedge Clk);
      #1;
    end
  endtask
  
  // Task to send a UART frame
  task send_frame(
    input [7:0] data,
    input parity_en,
    input [1:0] parity_type,
    input stop_bits,
    input data_len,
    input corrupt_parity,
    input corrupt_stop
  );
    int i;
    logic parity_bit;
    logic [7:0] actual_data;
    int num_data_bits;
    int num_stops;
    begin
      // Configure DUT
      ParEn = parity_en;
      Par = parity_type;
      NumStop = stop_bits;
      Len = data_len;
      
      // Calculate number of data bits
      num_data_bits = data_len ? 8 : 7;
      actual_data = data & (data_len ? 8'hFF : 8'h7F);
      
      // Calculate expected parity
      if (parity_en) begin
        case (parity_type)
          2'b00: parity_bit = ^actual_data; // odd
          2'b01: parity_bit = ~^actual_data; // even
          2'b10: parity_bit = 0; // stick 0
          2'b11: parity_bit = 1; // stick 1
        endcase
        if (corrupt_parity) parity_bit = ~parity_bit;
      end
      
      // Ensure CE_16x is active before start bit
      CE_16x = 1;
      @(posedge Clk);
      #1;
      
      // Start bit
      RxD = 0;
      
      // Wait for start bit detection (16 cycles)
      repeat (16) @(posedge Clk);
      #1;
      
      // Send data bits (LSB first)
      for (i = 0; i < num_data_bits; i++) begin
        RxD = actual_data[i];
        repeat (16) @(posedge Clk);
        #1;
      end
      
      // Send parity bit if enabled
      if (parity_en) begin
        RxD = parity_bit;
        repeat (16) @(posedge Clk);
        #1;
      end
      
      // Send stop bits
      num_stops = stop_bits ? 2 : 1;
      for (i = 0; i < num_stops; i++) begin
        if (corrupt_stop && i == 0)
          RxD = 0; // Corrupt first stop bit
        else
          RxD = 1;
        repeat (16) @(posedge Clk);
        #1;
      end
      
      // End of frame
      CE_16x = 0;
      RxD = 1;
    end
  endtask
  
  // Task to wait for WE_RHR assertion and check data
  task check_data(
    input [7:0] expected_data,
    input expected_error,
    input [1:0] test_id
  );
    int wait_count;
    begin
      wait_count = 0;
      // Wait for WE_RHR to assert (up to 50 cycles)
      while (WE_RHR !== 1 && wait_count < 50) begin
        @(posedge Clk);
        #1;
        wait_count++;
      end
      
      if (WE_RHR !== 1) begin
        $fatal(1, "FAIL: [REQ_PARITY] Test %0d: WE_RHR not asserted", test_id);
      end
      if (RD[7:0] !== expected_data) begin
        $fatal(1, "FAIL: [REQ_PARITY] Test %0d: Data mismatch. Expected %02h, got %02h", 
               test_id, expected_data, RD[7:0]);
      end
      if (RD[8] !== expected_error) begin
        $fatal(1, "FAIL: [REQ_PARITY] Test %0d: Error bit mismatch. Expected %0b, got %0b",
               test_id, expected_error, RD[8]);
      end
    end
  endtask
  
  // Task to wait for RxError assertion and check error state
  task check_error(
    input [1:0] test_id
  );
    int wait_count;
    begin
      wait_count = 0;
      // Wait for RxError to assert (up to 50 cycles)
      while (RxError !== 1 && wait_count < 50) begin
        @(posedge Clk);
        #1;
        wait_count++;
      end
      
      if (RxError !== 1) begin
        $fatal(1, "FAIL: [REQ_PARITY] Test %0d: RxError not asserted", test_id);
      end
      if (WE_RHR !== 0) begin
        $fatal(1, "FAIL: [REQ_PARITY] Test %0d: WE_RHR should be 0 on error", test_id);
      end
    end
  endtask
  
  // Main test sequence
  initial begin
    // Initialize
    reset_dut();
    
    // Test 1: Parity disabled
    begin
      send_frame(8'hA5, 0, 2'b00, 0, 1, 0, 0);
      check_data(8'hA5, 0, 1);
      reset_dut();
    end
    
    // Test 2: Odd parity, no error
    begin
      send_frame(8'hA5, 1, 2'b00, 0, 1, 0, 0);
      check_data(8'hA5, 0, 2);
      reset_dut();
    end
    
    // Test 3: Even parity, no error
    begin
      send_frame(8'hA5, 1, 2'b01, 0, 1, 0, 0);
      check_data(8'hA5, 0, 3);
      reset_dut();
    end
    
    // Test 4: Stick parity 0, no error
    begin
      send_frame(8'hA5, 1, 2'b10, 0, 1, 0, 0);
      check_data(8'hA5, 0, 4);
      reset_dut();
    end
    
    // Test 5: Stick parity 1, no error
    begin
      send_frame(8'hA5, 1, 2'b11, 0, 1, 0, 0);
      check_data(8'hA5, 0, 5);
      reset_dut();
    end
    
    // Test 6: Odd parity error
    begin
      send_frame(8'hA5, 1, 2'b00, 0, 1, 1, 0);
      check_error(6);
      reset_dut();
    end
    
    // Test 7: Even parity error
    begin
      send_frame(8'hA5, 1, 2'b01, 0, 1, 1, 0);
      check_error(7);
      reset_dut();
    end
    
    // Test 8: Stick parity 0 error
    begin
      send_frame(8'hA5, 1, 2'b10, 0, 1, 1, 0);
      check_error(8);
      reset_dut();
    end
    
    // Test 9: Stick parity 1 error
    begin
      send_frame(8'hA5, 1, 2'b11, 0, 1, 1, 0);
      check_error(9);
      reset_dut();
    end
    
    // Test 10: 7-bit data with parity
    begin
      send_frame(8'h25, 1, 2'b00, 0, 0, 0, 0);
      check_data(8'h25, 0, 10);
      reset_dut();
    end
    
    // Test 11: 7-bit data with parity error
    begin
      send_frame(8'h25, 1, 2'b01, 0, 0, 1, 0);
      check_error(11);
      reset_dut();
    end
    
    // Test 12: Two stop bits with parity
    begin
      send_frame(8'hA5, 1, 2'b00, 1, 1, 0, 0);
      check_data(8'hA5, 0, 12);
      reset_dut();
    end
    
    // Test 13: Parity disabled with framing error
    begin
      send_frame(8'hA5, 0, 2'b00, 0, 1, 0, 1);
      check_error(13);
      reset_dut();
    end
    
    // Test 14: Parity error with framing error
    begin
      send_frame(8'hA5, 1, 2'b00, 0, 1, 1, 1);
      check_error(14);
      reset_dut();
    end
    
    // Test 15: All zeros with even parity
    begin
      send_frame(8'h00, 1, 2'b01, 0, 1, 0, 0);
      check_data(8'h00, 0, 15);
      reset_dut();
    end
    
    // Test 16: All ones with odd parity
    begin
      send_frame(8'hFF, 1, 2'b00, 0, 1, 0, 0);
      check_data(8'hFF, 0, 16);
      reset_dut();
    end
    
    // Test 17: 7-bit all ones with stick parity 0
    begin
      send_frame(8'h7F, 1, 2'b10, 0, 0, 0, 0);
      check_data(8'h7F, 0, 17);
      reset_dut();
    end
    
    // Test 18: 7-bit all zeros with stick parity 1
    begin
      send_frame(8'h00, 1, 2'b11, 0, 0, 0, 0);
      check_data(8'h00, 0, 18);
      reset_dut();
    end
    
    // Test 19: Two stop bits with parity error
    begin
      send_frame(8'hA5, 1, 2'b00, 1, 1, 1, 0);
      check_error(19);
      reset_dut();
    end
    
    // Test 20: Two stop bits with framing error
    begin
      send_frame(8'hA5, 1, 2'b00, 1, 1, 0, 1);
      check_error(20);
      reset_dut();
    end
    
    $display("PASS: [REQ_PARITY]");
    $finish;
  end
  
endmodule
